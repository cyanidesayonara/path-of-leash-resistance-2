class_name Drive
extends RefCounted
## The test API: a JSON list of steps that drives a session in place of
## devices, so an agent or a tool can play the game, look at it and measure
## it without hands (`--drive=<file> --out=<dir>`). The sim steps exactly
## TICKS_PER_FRAME per rendered frame, so a drive is deterministic, and its
## shots line up with its states. Steps (`do`):
##   hold      move [x, z], bits, ticks, player (default every player)
##   teleport  player, anchor or at [x, y, z]; human [x, y, z] moves their
##             human too (without it, a human farther than the reel follows
##             to within reach, so the stretch cap never snaps the pair
##             together); human_stop: true leaves the human standing there;
##             route_next: n has them walk on from route point n.
##             The pair's rope is re-clipped straight between them.
##   camera    anchor or at [x, y, z] to look at, offset [x, y, z]; or follow: true
##   camera_mode  mode: follow | shoulder | street | side (switches CameraRig mode)
##   overlay   on: true / false (debug overlay of solids, anchors, route)
##   look      light: day | golden | dawn | night, lens: off | subtle | full,
##             gi: none | ssao | ssil | sdfgi, outline: true / false; each
##             optional (Look, backlog 20 and 22)
##   camera_hand  zoom (wheel notches, + out), turn (deg, + right), tilt
##             (deg, + higher): the player's hand on the follow camera
##             (CameraHand), as a wheel and a drag: the turn lands at
##             once, the zoom and tilt ease in
##   sight     on: true / false: turns to what is worth a look, or back, at once
##             (SightLook, docs/specs/look-at.md); the camera follows again
##   overview  on: true / false: zooms out to the whole layout, or back to
##             play, at once; the camera follows again (Overview)
##             bare: true leaves out the street names (tools/postcards.py)
##   surprise  kind: ball | bubbles | plane | sheet | swifts, now, or as it is
##             `after` so many ticks (Surprises)
##   wait      frames to render without stepping the sim
##   shot      name, note: saves <out>/<name>.png; its report entry has the
##             camera pose the image was drawn from
##   state     name: records tick, hash, every body's position and each
##             rope's stretch, contacts and winding; where each loose prop is
##   budget    name, frames: samples frame time, GPU and CPU render time, draw calls
##   expect    path, is / not / min / max, note: checks the state a `state`
##             step would record now (DriveExpect); a failure is kept in
##             the report and the drive exits with code 1 at its end
##   readable  kinds, ids, need, name, note: what is marked to be read or
##             seen, measured at 1080p from the camera (DriveReadable); a
##             failure counts as a failed expect
##   quit
## A top-level "layout" names the layout to play (default: the session's),
## and "players" how many pairs (default 1; the command line's wins).
## Writes <out>/report.json when it ends. tools/capture.sh turns that into a
## contact sheet and a budget report.
##
## Proof mode (`--proof=1`, tools/proof.sh) is for slow software rendering
## in CI: more ticks a frame and no budget samples. The sim and every state
## stay the same; a shot first settles the view (Session.settle_view), in
## both modes, so shots line up however many frames a drive took. Under a
## drive the camera and fades step by FRAME_DT, not the frame's real time,
## so the same drive on the same code gives the same image every run.
## Loose props are engine physics, which steps by the frame's time: run a
## drive with Godot's --fixed-fps N and the session option --fps=N (Godot
## keeps its own options from scripts; tools/capture.sh and tools/proof.sh
## pass both). pace_physics() then has each frame run that frame's sim
## time as physics steps of PHYSICS_DT: one in play-speed drives, twelve
## in proof. In proof the dog's stand-in still jumps a frame's ticks at
## once, so props there are pushed more coarsely than in play. A budget's
## frame time is the wall clock's, since --fixed-fps fixes the engine's.

const TICKS_PER_FRAME := 2  # 120 Hz sim, 60 rendered frames per second
const FRAME_DT := TICKS_PER_FRAME * SimClock.DT  # s, view time a drive frame stands for
const SETTLE_FRAMES := 20  # frames a budget step waits before sampling
const PROOF_TICKS_PER_FRAME := 24
## A teleport leaves a far human this share of the reel from the dog.
const FOLLOW_REACH := 0.8
const SHOT_SETTLE_FRAMES := 10  # frames a shot waits: camera snap, occlusion fades
const PACED_FPS := 60.0  # assumed without --fps
const PHYSICS_DT := 1.0 / 60.0  # s, each physics step a drive runs

var steps: Array[Dictionary] = []
var out_dir := ""
var report: Dictionary = {}
var done := false
var proof := false

## Shots that could not be saved: the drive then exits 1.
var _unsaved := 0
var _index := 0
var _left := -1  # ticks or frames left in the current step
var _samples: Array[Dictionary] = []
var _shots: Array = []
var _states: Array = []
var _budgets: Array = []
var _expects: Array = []
var _frame_usec := 0
var _frame_ms := 0.0
var _cutscene := DriveCutscene.new()


## The layout a drive file names, or `fallback`; a bad file is reported
## later, by open().
## The drive's top-level "players", or `fallback`.
static func players_of(path: String, fallback: int) -> int:
	if not FileAccess.file_exists(path):
		return fallback
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(doc) != TYPE_DICTIONARY:
		return fallback
	var d: Dictionary = doc
	var named: Variant = d.get("players")
	if typeof(named) != TYPE_FLOAT and typeof(named) != TYPE_INT:
		return fallback
	var n: float = named
	return int(n)


## The mission a drive plays (a top-level "mission"), or "" for none.
static func mission_of(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(doc) != TYPE_DICTIONARY:
		return ""
	var d: Dictionary = doc
	var named: Variant = d.get("mission")
	if typeof(named) != TYPE_STRING:
		return ""
	var text: String = named
	return text


static func layout_of(path: String, fallback: String) -> String:
	return string_of(path, "layout", fallback)


## The leash kind a session walks with (LeashKind): --leash= first, then a
## drive's top-level "leash", else standard.
static func leash_of(opts: Dictionary[String, String]) -> String:
	if opts.has("leash"):
		return opts["leash"]
	if opts.has("drive"):
		return string_of(opts["drive"], "leash", LeashKind.STANDARD)
	return LeashKind.STANDARD


## The world's seed: --seed= first. Somebody who plays gets a day of their own each time
## (StreetDay); a drive, a shot and whatever runs without a screen always the same one.
static func seed_of(opts: Dictionary[String, String]) -> int:
	if opts.has("seed"):
		return opts["seed"].to_int()
	if opts.has("drive") or opts.has("shot") or DisplayServer.get_name() == "headless":
		return 1
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return rng.randi_range(1, 0x7FFFFFFF)


## A drive's top-level string `key`, or `fallback`.
static func string_of(path: String, key: String, fallback: String) -> String:
	if not FileAccess.file_exists(path):
		return fallback
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(doc) != TYPE_DICTIONARY:
		return fallback
	var d: Dictionary = doc
	var named: Variant = d.get(key)
	if typeof(named) != TYPE_STRING:
		return fallback
	var text: String = named
	return text


## Engine physics (loose props) runs as much time a frame as the sim does,
## in steps of PHYSICS_DT, at `fps` frames a second (Godot's --fixed-fps).
## Godot picks the step count from unscaled time and scales each step's
## delta, so the tick rate rises with the scale: steps a frame are the
## frame's ticks over two, each one PHYSICS_DT long.
func pace_physics(fps: float) -> void:
	var ticks := PROOF_TICKS_PER_FRAME if proof else TICKS_PER_FRAME
	var scale := ticks * SimClock.DT * fps
	Engine.time_scale = scale
	Engine.physics_ticks_per_second = roundi(scale / PHYSICS_DT)
	var most := ceili(ticks * SimClock.DT / PHYSICS_DT) + 1
	Engine.max_physics_steps_per_frame = maxi(Engine.max_physics_steps_per_frame, most)


## The session option --fps, or PACED_FPS when it is missing or not a rate.
static func paced_fps(text: String) -> float:
	return text.to_float() if text.is_valid_float() and text.to_float() > 0.0 else PACED_FPS


## Null when the file is missing or malformed; errors are printed.
static func open(path: String, out: String, p_proof := false) -> Drive:
	var r := DataReader.new()
	var doc := LayoutFiles.read_json(path, r)
	var d := Drive.new()
	d.steps = r.dicts(doc, "steps", path, true)
	d.out_dir = out
	d.proof = p_proof
	for e in r.errors:
		printerr("drive: ", e)
	if not r.errors.is_empty():
		return null
	var made := DirAccess.make_dir_recursive_absolute(out)
	if made != OK:
		printerr("drive: cannot make %s (%s)" % [out, error_string(made)])
		return null
	d.report = {
		"drive": path,
		"layout": "",
		"version": str(ProjectSettings.get_setting("application/config/version")),
		"adapter": RenderingServer.get_video_adapter_name(),
		"window": "%dx%d" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y],
		"headless": DisplayServer.get_name() == "headless",
		"proof": p_proof,
	}
	return d


## Runs this frame's share of the drive against the session.
func frame(s: Session) -> void:
	var now := Time.get_ticks_usec()
	_frame_ms = (now - _frame_usec) / 1000.0 if _frame_usec > 0 else 0.0
	_frame_usec = now
	while not done and _index < steps.size():
		var st := steps[_index]
		var kind := str(st.get("do", ""))
		if kind == "hold":
			if _left < 0:
				_left = _int(st, "ticks", 0)
			var n := mini(_left, PROOF_TICKS_PER_FRAME if proof else TICKS_PER_FRAME)
			for _t in n:
				s.step_sim(_inputs(st, s.world.dogs.size()))
			_left -= n
			if _left > 0:
				return
		elif kind == "budget" and proof:
			pass
		elif kind == "wait" or kind == "budget":
			if _left < 0:
				_left = _int(st, "frames", 60) + (SETTLE_FRAMES if kind == "budget" else 0)
				_samples.clear()
				var rid := s.get_viewport().get_viewport_rid()
				RenderingServer.viewport_set_measure_render_time(rid, true)
			if kind == "budget" and _left <= _int(st, "frames", 60):
				_samples.append(_sample(s))
			_left -= 1
			if _left > 0:
				return
			if kind == "budget":
				_budgets.append(_summarize(str(st.get("name", "budget")), _samples))
		elif kind == "shot" or kind == "readable":
			# the image is the last frame drawn: snap, let fades settle, then save
			if _left < 0:
				_left = SHOT_SETTLE_FRAMES
			s.settle_view()
			_left -= 1
			if _left > 0:
				return
			if kind == "shot":
				_shot(s, st)
			else:
				_readable(s, st)
		elif kind == "cutscene":
			if not _cutscene.frame(s, st, self):
				return
		else:
			_instant(s, st, kind)
		_index += 1
		_left = -1
	if not done:
		finish(s)


func finish(s: Session) -> void:
	done = true
	report["layout"] = s.layout_id
	report["shots"] = _shots
	report["states"] = _states
	report["budgets"] = _budgets
	report["expects"] = _expects
	var failed := failed_expects()
	report["failed"] = failed
	report["unsaved_shots"] = _unsaved
	var f := FileAccess.open(out_dir.path_join("report.json"), FileAccess.WRITE)
	if f == null:
		printerr("drive: cannot write the report in %s" % out_dir)
		s.get_tree().quit(1)
		return
	f.store_string(JSON.stringify(report, "  "))
	f.close()
	print("drive finished: %s" % out_dir.path_join("report.json"))
	s.get_tree().quit(1 if failed > 0 or _unsaved > 0 else 0)


func _readable(s: Session, st: Dictionary) -> void:
	var e := DriveReadable.check(s.camera, s.get_tree(), s.layout.ground_y, st)
	e["tick"] = s.world.tick
	e["camera"] = _pose(s.camera)
	if not e["ok"]:
		printerr("drive: readable failed at tick %d: %s %s" % [e["tick"], e["path"], e["why"]])
	_expects.append(e)


func failed_expects() -> int:
	var n := 0
	for e: Dictionary in _expects:
		if not e.get("ok", false):
			n += 1
	return n


func _instant(s: Session, st: Dictionary, kind: String) -> void:
	match kind:
		"teleport":
			var p := _int(st, "player", 0)
			s.world.dogs[p].position = _stood(s, _point(s, st))
			s.world.dogs[p].velocity = Vector3.ZERO
			if p < s.world.humans.size():
				var h := s.world.humans[p]
				var dog := s.world.dogs[p].position
				if st.has("human"):
					h.position = _stood(s, _vec(st.get("human"), h.position))
				elif Vector2(h.position.x - dog.x, h.position.z - dog.z).length() > RopeSim.REST:
					var away := Vector3(h.position.x - dog.x, 0.0, h.position.z - dog.z)
					h.position = dog + away.normalized() * RopeSim.REST * FOLLOW_REACH
					h.collide(s.world.solid_grid)
					h.position = _stood(s, h.position)
				h.velocity = Vector3.ZERO
				h.paused = false
				if st.get("human_stop", false):
					h.start(h.position, [] as Array[Vector3])
				elif st.has("route_next"):
					h.next = clampi(_int(st, "route_next", 0), 0, h.route.size() - 1)
					h.arrived = false
				s.world.reset_leash(p)
			s.view.before_step()
			s.rope_view.before_step()
			s.pushers.snap()
		"camera":
			if st.get("follow", false):
				s.follow_camera = true
			else:
				s.follow_camera = false
				var offset := _vec(st.get("offset"), FollowCamera.OFFSET)
				s.camera.place(_point(s, st), offset)
		"camera_mode":
			s.follow_camera = true
			s.camera.set_mode(CameraRig.parse_mode(str(st.get("mode", "follow"))))
			s.camera.snap_world(s.world)
		"overlay":
			s.set_overlay(_flag(st, "on", true))
		"camera_hand":
			s.follow_camera = true
			s.camera.zoom_by(_int(st, "zoom", 0))
			s.camera.drag(Vector2(_int(st, "turn", 0), _int(st, "tilt", 0)) / CameraHand.MOUSE_DEG)
		"sight":
			s.follow_camera = true
			s.camera.follow_world(s.world, 1.0)
			s.camera.sight.snap(_flag(st, "on", true))
			SessionLook.clear_view(s, s.camera.sight.on)
			s.camera.snap_world(s.world)
		"overview":
			s.follow_camera = true
			s.camera.set_overview(_flag(st, "on", true), true)
			s.camera.snap_world(s.world)
			if s.place_labels != null and _flag(st, "bare", false):  # a postcard
				s.place_labels.visible = false
		"look":
			if st.has("light"):
				s.look.set_light(LightPreset.parse(str(st.get("light"))))
			if st.has("lens"):
				s.look.set_lens(TiltShiftLens.parse(str(st.get("lens"))))
			if st.has("gi"):
				s.look.set_gi(Look.parse_gi(str(st.get("gi"))))
			if st.has("outline"):
				s.look.set_outline(_flag(st, "outline", false))
		"human_event":
			var p := _int(st, "player", 0)
			if p < s.world.autopilots.size():
				var ev_name := str(st.get("event", ""))
				if ev_name == "fall":
					s.world.autopilots[p].trigger_fall(s.world.humans[p])
				else:
					var ev := _human_event(ev_name)
					if ev != HumanAutopilot.State.WALK:
						s.world.autopilots[p].trigger_event(
							ev, s.world.humans[p], s.world.rope_obstacles
						)
		"surprise":
			var life := s.ambient_life
			var act := life.surprises.named(str(st.get("kind", "")))
			if act == null:
				push_error("drive: no surprise %s" % str(st.get("kind", "")))
			elif not life.surprises.begin(act, s.world.dogs[0].position, life.neighbors.balconies):
				push_error("drive: no room for %s here" % act.name)
			else:
				life.surprises.skip(_int(st, "after", 0) * SimClock.DT, s.world.dogs)
		"state":
			_states.append(DriveState.of(s, str(st.get("name", "state")), _cutscene.last))
		"expect":
			var e := DriveExpect.check(DriveState.of(s, "expect", _cutscene.last), st)
			if not e["ok"]:
				printerr(
					(
						"drive: expect failed at tick %d: %s %s (%s)"
						% [e["tick"], e["path"], e["why"], e["note"]]
					)
				)
			_expects.append(e)
		"ui":
			var why := DriveUi.show(s, st)
			if why != "":
				printerr("drive: ui step: %s" % why)
		"quit":
			finish(s)
		_:
			printerr("drive: unknown step %s" % kind)


func _shot(s: Session, st: Dictionary) -> void:
	var name := str(st.get("name", "shot_%d" % _shots.size()))
	var entry := {
		"name": name,
		"note": str(st.get("note", "")),
		"tick": s.world.tick,
		"file": "",
		"camera": _pose(s.camera),
	}
	var name_at := _name_at(s)
	if not name_at.is_empty():
		entry["name_at"] = name_at
	if not report["headless"]:
		var img := s.get_viewport().get_texture().get_image()
		if img != null:
			var file := name + ".png"
			entry["file"] = file
			var saved := img.save_png(out_dir.path_join(file))
			if saved != OK:
				printerr("drive: cannot save %s (%s)" % [file, error_string(saved)])
				_unsaved += 1
	_shots.append(entry)


## The barri's raised name on the picture, as shares of it: left, top, right,
## bottom. Empty where it does not show.
static func _name_at(s: Session) -> Array[float]:
	var out: Array[float] = []
	if s.skyline == null:
		return out
	var size := s.camera.get_viewport().get_visible_rect().size
	var box := Rect2()
	for corner in s.skyline.sign_view.corners():
		var at := s.camera.unproject_position(corner) / size
		box = (
			Rect2(at, Vector2.ZERO)
			if not box.has_area() and box.position == Vector2.ZERO
			else box.expand(at)
		)
	if box.has_area():
		for f: float in [box.position.x, box.position.y, box.end.x, box.end.y]:
			out.append(snappedf(f, 0.001))
	return out


## Where the camera is drawn from and what it faces, rounded for the report:
## the interpolated transform, so engine-side smoothing shows here too.
static func _pose(cam: Camera3D) -> Array[float]:
	var out: Array[float] = []
	var drawn := cam.get_global_transform_interpolated()
	var at := drawn.origin
	var ahead := -drawn.basis.z
	for f: float in [at.x, at.y, at.z, ahead.x, ahead.y, ahead.z, cam.fov]:
		out.append(snappedf(f, 0.0001))
	return out


func _sample(s: Session) -> Dictionary:
	var rid := s.get_viewport().get_viewport_rid()
	return {
		"frame_ms": _frame_ms,  # the wall clock's: --fixed-fps fixes the engine's delta
		"cpu_ms": RenderingServer.viewport_get_measured_render_time_cpu(rid),
		"gpu_ms": RenderingServer.viewport_get_measured_render_time_gpu(rid),
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"lens_ms": maxf(0.0, s.look.effect.gpu_ms()),  # the lens's own passes (Look)
	}


static func _summarize(name: String, samples: Array[Dictionary]) -> Dictionary:
	var out := {"name": name, "frames": samples.size()}
	for key: String in ["frame_ms", "cpu_ms", "gpu_ms", "draw_calls", "primitives", "lens_ms"]:
		var values: Array[float] = []
		for smp in samples:
			var x: float = smp[key]
			values.append(x)
		values.sort()
		var total := 0.0
		for v in values:
			total += v
		out[key] = {
			"mean": total / maxf(values.size(), 1.0),
			"p95": values[int(values.size() * 0.95)] if not values.is_empty() else 0.0,
			"max": values[-1] if not values.is_empty() else 0.0,
		}
	return out


static func _human_event(text: String) -> HumanAutopilot.State:
	match text:
		"stop":
			return HumanAutopilot.State.STOP
		"turn":
			return HumanAutopilot.State.TURN
		"selfie":
			return HumanAutopilot.State.SELFIE
		"dash":
			return HumanAutopilot.State.DASH
		"signal":
			return HumanAutopilot.State.SIGNAL
		"call":
			return HumanAutopilot.State.CALL
	return HumanAutopilot.State.WALK


static func _inputs(st: Dictionary, players: int) -> Array[InputFrame]:
	var move := DataReader.pair(st.get("move", [0, 0]))
	if not move.is_finite():
		move = Vector2.ZERO
	var only := _int(st, "player", -1)
	var out: Array[InputFrame] = []
	for p in players:
		var active := only < 0 or only == p
		out.append(
			InputFrame.make(move if active else Vector2.ZERO, _int(st, "bits", 0) if active else 0)
		)
	return out


static func _point(s: Session, st: Dictionary) -> Vector3:
	if st.has("anchor"):
		return s.layout.anchor(str(st["anchor"]))
	return _vec(st.get("at"), Vector3.ZERO)


## On the ground at `p`, never in it: a spot halfway up a stair is easily
## given the wrong height.
static func _stood(s: Session, p: Vector3) -> Vector3:
	return p + Vector3.UP * Collide.buried(s.layout.solids, p)


static func _vec(v: Variant, fallback: Vector3) -> Vector3:
	var r := DataReader.new()
	var got := r.vec3({"v": v}, "v", "drive")
	return fallback if not r.errors.is_empty() else got


static func _int(st: Dictionary, key: String, fallback: int) -> int:
	var v: Variant = st.get(key, fallback)
	if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
		var f: float = v
		return roundi(f)
	return fallback


static func _flag(st: Dictionary, key: String, fallback: bool) -> bool:
	var v: Variant = st.get(key, fallback)
	if typeof(v) == TYPE_BOOL:
		var b: bool = v
		return b
	return fallback
