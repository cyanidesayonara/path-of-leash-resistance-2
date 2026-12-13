class_name Session
extends Node3D
## One play session: loads a layout, builds it, runs the sim on its fixed
## clock, draws it, and records every input. Command-line options, after
## `--` on the Godot command line:
##   --layout=res://data/layouts/test_street.json
##   --players=2
##   --seed=7
##   --replay=user://replays/last.plr2   play a recording instead of devices
##   --shot=user://shot.png              save one frame after SHOT_FRAMES, then quit
##   --drive=res://tools/drives/test_street.json --out=<dir>   the test API (Drive)
##   --proof=1                           with --drive: fast shots for CI (Drive)
##   --fps=60                            with --drive: Godot's --fixed-fps, to pace physics
##   --overlay=1                         debug overlay of solids, anchors and route
##   --camera=follow|street|shoulder|side  camera mode (C cycles in play)
##   --card=<file>                       show a feel card item (tools/play.py)
##   --save-replay=<path>                also save this session's replay here
##   --lens=off|subtle|full --gi=none|ssao|ssil|sdfgi --outline=1   the look (Look)
##   --light=day|golden                  the light (LightPreset; K cycles in play)
##   --view=overview                     start zoomed out (Overview; V zooms in and out)
##   --mission=res://data/missions/plaza_lap.json  play a mission (its layout;
##                                       R restarts it; docs/specs/missions.md)
## A playtest (PlaytestRunner) sets `options` instead of the command line.

## A session that cannot start: a bad layout or replay. With `own_options`
## (a playtest) the session reports it here; otherwise the game quits.
signal failed(reason: String)
## R in a mission: a fresh session with the same options took this one's
## place in the tree (a PlaytestRunner follows it).
signal restarted(fresh: Node)

const DEFAULT_LAYOUT := "res://data/layouts/test_street.json"
const SHOT_FRAMES := 30
const SETTLE_DT := 2.0  # s, long enough for any eased value to arrive
const DOG_TOP := 0.6  # m, over her position: the lens keeps her sharp to here

var world: SimWorld
var view: CapsuleView
var rope_view: RopeView
var pigeons: PigeonView
var hazard_view: HazardView
var crowd_view: CrowdView
var petanca_view: PetancaView
var gegant_view: GegantView
var castellers_view: CastellersView
var ambient_life: AmbientLife
var skyline: SkylineLandmarks
var dog_vfx: DogVfx
var weather: WeatherView
var leash_sound: LeashSound
var barri_audio: BarriAudio
var pushers: PropPushers
var greybox: Node3D
var camera: FollowCamera
## The co-op split screen; null with one pair.
var split: SplitScreen
var fader: OcclusionFader
var look: Look
var clock := SimClock.new()
var recording: Replay
var playback: Replay
var layout: Layout
var layout_id := ""
var driver: Drive
var overlay: DebugOverlay
var hud: MissionHud
var mission_menu: MissionMenu
var place_labels: PlaceLabels
var place_banner: PlaceBanner
var controls_legend: ControlsLegend
var results_card: ResultsCard
var transit_map: TransitMap
var mission_path := ""
var follow_camera := true
var options: Dictionary[String, String] = {}
var own_options := false
var _playback_done := false
var _shot_path := ""
var _save_replay := ""
var _frames := 0
var _control_frames: Array[ControlFrame] = []
var _view_dt := 0.0


func _ready() -> void:
	var opts := options if own_options else command_line_options()
	_shot_path = opts.get("shot", "")
	_save_replay = opts.get("save-replay", "")
	get_window().title = "Path of Leash Resistance 2 (%s)" % BuildInfo.label()
	if opts.has("card"):
		_show_card(opts["card"])
	if opts.has("replay"):
		playback = ReplayFiles.read(opts["replay"])
		if playback == null:
			printerr("not a replay: ", opts["replay"])
			_fail("not a replay: %s" % opts["replay"])
			return
	mission_path = _mission_path(opts)
	var r := DataReader.new()
	var layout_path: String = opts.get("layout", DEFAULT_LAYOUT)
	if mission_path == "free":
		mission_path = ""
		layout_path = "res://data/layouts/gracia_loop.json"
	if opts.has("drive") and not opts.has("layout"):
		layout_path = Drive.layout_of(opts["drive"], DEFAULT_LAYOUT)
	var mission: Mission = null
	if mission_path != "":
		var got := MissionFiles.load_mission(mission_path, r)
		mission = got[0]
		layout = got[1]
		layout_path = mission.layout_path if mission != null else mission_path
	else:
		layout = LayoutFiles.load_layout(layout_path, r)
	layout_id = layout_path.get_file().get_basename()
	if not r.errors.is_empty():
		for e in r.errors:
			printerr("layout: ", e)
		_fail("layout %s: %s" % [layout_path, r.errors[0]])
		return
	greybox = GreyboxBuilder.build(layout)
	add_child(greybox)
	fader = OcclusionFader.new()
	add_child(fader)
	fader.bind(greybox, layout)
	if playback != null:
		world = SimWorld.new(playback.world_seed, playback.players, layout)
		print("replay: %d ticks, %d players" % [playback.tick_count(), playback.players])
	else:
		var players_arg: String = opts.get("players", "1")
		if opts.has("drive") and not opts.has("players"):
			players_arg = str(Drive.players_of(opts["drive"], 1))
		var seed_arg: String = opts.get("seed", "1")
		var players := clampi(players_arg.to_int(), 1, InputSetup.PLAYERS)
		world = SimWorld.new(seed_arg.to_int(), players, layout)
		recording = Replay.new()
		recording.world_seed = world.world_seed
		recording.players = players
		recording.layout_id = layout_id
		recording.mission_id = mission_path
		recording.game_version = str(ProjectSettings.get_setting("application/config/version"))
	if world.business != null:
		var prompt := BusinessPrompt.new()
		add_child(prompt)
		prompt.bind(world, _business_keys())
	if mission != null:
		world.start_mission(mission)
		hud = MissionHud.new()
		add_child(hud)
		hud.bind(world)
	view = CapsuleView.new()
	rope_view = RopeView.new()
	pigeons = PigeonView.new()
	hazard_view = HazardView.new()
	crowd_view = CrowdView.new()
	petanca_view = PetancaView.new()
	gegant_view = GegantView.new()
	castellers_view = CastellersView.new()
	ambient_life = AmbientLife.new()
	skyline = SkylineLandmarks.new()
	dog_vfx = DogVfx.new()
	weather = WeatherView.new()
	leash_sound = LeashSound.new()
	barri_audio = BarriAudio.new()
	var views: Array[Node] = [view, rope_view, pigeons, hazard_view, crowd_view, petanca_view]
	views.append_array([gegant_view, castellers_view, ambient_life, skyline, dog_vfx, weather])
	views.append_array([leash_sound, barri_audio])
	for child: Node in views:
		add_child(child)
	view.bind(world)
	if opts.has("dog"):
		view.set_breed(opts["dog"])
	rope_view.bind(world)
	pigeons.bind(world)
	hazard_view.bind(world)
	crowd_view.bind(world)
	petanca_view.bind(world)
	gegant_view.bind(world)
	castellers_view.bind(world)
	ambient_life.bind(layout)
	skyline.bind(layout)
	dog_vfx.bind(world)
	var rain_arg: String = opts.get("weather", "")
	weather.bind(
		layout.ground_y, rain_arg == "rain", not opts.has("drive") and not opts.has("shot")
	)
	leash_sound.bind(world)
	barri_audio.bind(world, not opts.has("drive") and not opts.has("shot"))
	look = Look.new()
	add_child(look)
	look.light_blended.connect(func(t: float) -> void: BarcelonaDressing.set_evening(greybox, t))
	look.setup(opts, rope_view)
	look.changed.connect(func(text: String) -> void: print("look: ", text))
	if not opts.has("drive") and not opts.has("shot"):
		# Never in a drive's shots or a --shot frame: they stay comparable.
		var line := LookLine.new()
		add_child(line)
		look.changed.connect(line.show_line)
		place_labels = PlaceLabels.new()
		add_child(place_labels)
		place_labels.bind(layout, true)
		place_banner = PlaceBanner.new()
		add_child(place_banner)
		if playback == null:
			mission_menu = MissionMenu.new()
			add_child(mission_menu)
			mission_menu.selected.connect(switch_walk)
			controls_legend = ControlsLegend.new()
			add_child(controls_legend)
			results_card = ResultsCard.new()
			add_child(results_card)
			results_card.replay_requested.connect(restart)
			results_card.menu_requested.connect(func() -> void: mission_menu.toggle())
			transit_map = TransitMap.new()
			add_child(transit_map)
			transit_map.walk_selected.connect(switch_walk)
	pushers = PropPushers.new()
	add_child(pushers)
	pushers.bind(world, layout)
	camera = FollowCamera.new()
	add_child(camera)
	camera.make_current()
	camera.frame_overview(layout.world_bounds, layout.ground_y)
	camera.set_mounts(SurveillanceRig.spots_of(layout))
	if opts.get("view", "") == "overview":
		camera.set_overview(true, true)
	if opts.has("camera"):
		camera.set_mode(CameraRig.parse_mode(opts["camera"]))
	elif world.dogs.size() > 1:
		camera.set_mode(CameraRig.Mode.STREET)
	if world.dogs.size() > 1:
		split = SplitScreen.new()
		add_child(split)
		split.bind(get_viewport())
	for _i in world.dogs.size():
		_control_frames.append(ControlFrame.new())
	_map_input()
	if not Input.joy_connection_changed.is_connected(_on_joy_changed):
		Input.joy_connection_changed.connect(_on_joy_changed)
	_draw(1.0)
	camera.snap_world(world)
	overlay = DebugOverlay.new()
	add_child(overlay)
	overlay.build(layout)
	var overlay_arg: String = opts.get("overlay", "")
	set_overlay(overlay_arg == "1")
	if opts.has("drive"):
		var out: String = opts.get("out", "user://capture/" + layout_id)
		var proof_arg: String = opts.get("proof", "")
		driver = Drive.open(opts["drive"], out, proof_arg == "1")
		if driver == null:
			get_tree().quit(1)
			return
		recording = null
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		var fps_arg: String = opts.get("fps", "")
		driver.pace_physics(Drive.paced_fps(fps_arg))


## The mission to play: --mission, else a drive's, else a replay's.
func _mission_path(opts: Dictionary[String, String]) -> String:
	if opts.has("mission"):
		return opts["mission"]
	if opts.has("drive"):
		return Drive.mission_of(opts["drive"])
	if playback != null:
		return playback.mission_id
	return ""


## Starts the mission again at once (docs/specs/missions.md, item 5): a
## fresh session with the same options takes this one's place.
func restart() -> void:
	var fresh := Session.new()
	fresh.options = options
	fresh.own_options = own_options
	get_parent().add_child(fresh)
	restarted.emit(fresh)
	queue_free()


## Switches live play to another mission (or "" for Free Walk on Gracia).
func switch_walk(next_mission: String) -> void:
	var base := options if own_options else command_line_options()
	var next_opts: Dictionary[String, String] = base.duplicate()
	if next_mission == "":
		next_opts.erase("mission")
		next_opts["layout"] = "res://data/layouts/gracia_loop.json"
	else:
		next_opts["mission"] = next_mission
		next_opts.erase("layout")
	var fresh := Session.new()
	fresh.options = next_opts
	fresh.own_options = true
	get_parent().add_child(fresh)
	restarted.emit(fresh)
	queue_free()


func _fail(reason: String) -> void:
	if own_options:
		failed.emit(reason)
	else:
		get_tree().quit(1)


## The session so far as a replay, for a flagged moment (PlaytestRunner);
## null when it records nothing (a replay played back, a drive) or has not
## ticked yet.
func flag() -> Replay:
	if recording == null or recording.tick_count() == 0:
		return null
	return recording.cut(recording.tick_count())


func set_overlay(on: bool) -> void:
	overlay.visible = on


## One sim tick with these inputs: the only way the session advances the sim.
func step_sim(inputs: Array[InputFrame]) -> void:
	view.before_step()
	rope_view.before_step()
	pigeons.before_step()
	hazard_view.before_step()
	crowd_view.before_step()
	petanca_view.before_step()
	gegant_view.before_step()
	world.step(inputs)
	if recording != null:
		recording.record(inputs)
		recording.maybe_checkpoint(world)
	elif playback != null:
		_check_playback()


func _process(delta: float) -> void:
	if world == null:
		return
	# a drive's frame is a fixed slice of sim time, never the wall clock, so
	# a shot of the same drive is the same image however fast frames came
	_view_dt = Drive.FRAME_DT if driver != null else delta
	if driver != null:
		if not driver.done:
			driver.frame(self)
		_draw(1.0)
	else:
		for _i in clock.advance(delta):
			var inputs := _next_inputs()
			if inputs.is_empty():
				break
			step_sim(inputs)
		_draw(clock.alpha())
	var view_dt := _view_dt
	leash_sound.update(view_dt)
	barri_audio.update(view_dt)
	ambient_life.update(view_dt)
	dog_vfx.update(view_dt)
	if weather != null and not world.dogs.is_empty():
		weather.update(world.dogs[0].position, view_dt)
	if follow_camera:
		camera.follow_world(world, view_dt)
	if split != null:
		split.update(world, camera, view_dt, follow_camera)
	fader.update(camera, _sample_points(), view_dt, _second_camera())
	look.update(camera, _sharp_points(), _lens_share())
	_frames += 1
	if _shot_path != "" and _frames == SHOT_FRAMES:
		await RenderingServer.frame_post_draw
		var err := get_viewport().get_texture().get_image().save_png(_shot_path)
		print("shot saved to %s (%s)" % [_shot_path, error_string(err)])
		get_tree().quit()


func _exit_tree() -> void:
	if recording != null and recording.tick_count() > 0:
		var err := ReplayFiles.save(recording)
		print("session saved to %s (%s)" % [ReplayFiles.LAST, error_string(err)])
		if _save_replay != "":
			err = ReplayFiles.save(recording, _save_replay)
			print("session saved to %s (%s)" % [_save_replay, error_string(err)])


func _next_inputs() -> Array[InputFrame]:
	if playback == null:
		return _read_devices()
	if world.tick >= playback.tick_count():
		if not _playback_done:
			_playback_done = true
			print("replay finished at tick %d, hash %s" % [world.tick, world.state_hash()])
		return []
	return playback.inputs_at(world.tick)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k: InputEventKey = event
		if handle_unhandled_key(k) and get_viewport() != null:
			get_viewport().set_input_as_handled()


## Returns true when an overlay consumed the key so outer listeners (like
## PlaytestHub on Esc) do not also act on it.
func handle_unhandled_key(k: InputEventKey) -> bool:
	if not k.pressed or k.echo:
		return false
	if mission_menu != null and k.keycode == KEY_M:
		mission_menu.toggle()
	elif mission_menu != null and mission_menu.handle_key(k.keycode):
		return true
	elif transit_map != null and k.keycode == KEY_T:
		transit_map.toggle()
		return true
	elif transit_map != null and transit_map.handle_key(k.keycode):
		return true
	elif controls_legend != null and k.keycode == KEY_H:
		controls_legend.toggle()
	elif k.keycode == KEY_C and camera != null:
		print("camera: %s" % camera.cycle_mode())
	elif k.keycode == KEY_B and view != null:
		print("dog: %s" % view.cycle_breed())
	elif k.keycode == KEY_R and _can_restart():
		restart()
	elif k.keycode == KEY_N and barri_audio != null:
		print("audio: %s" % ("muted" if barri_audio.toggle_mute() else "on"))
	elif k.keycode == KEY_J and weather != null:
		print("weather: %s" % ("rain" if weather.toggle() else "clear"))
	elif k.keycode == KEY_V and camera != null:
		camera.toggle_overview()
		print("view: %s" % ("overview" if camera.overview.on else "play"))
	elif look != null:
		look.handle_key(k.keycode)
	return false


## Each dog's business keys as this keyboard labels them, for the prompt.
func _business_keys() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var players := world.dogs.size()
	for p in players:
		var keys: Dictionary[int, String] = {}
		for act: String in InputSetup.BUSINESS:
			keys[DogBusiness.ACTS[act]] = InputSetup.key_label(p, players, act)
		out.append(keys)
	return out


## R restarts a mission played live: never a drive or a replay.
func _can_restart() -> bool:
	return world != null and world.mission != null and driver == null and playback == null


## Converts device input through each player's held ControlFrame.
func _read_devices() -> Array[InputFrame]:
	var out: Array[InputFrame] = []
	for p in world.dogs.size():
		var raw := Input.get_vector(
			InputSetup.action_name(p, "move_left"),
			InputSetup.action_name(p, "move_right"),
			InputSetup.action_name(p, "move_up"),
			InputSetup.action_name(p, "move_down")
		)
		var move := raw
		if camera != null and p < _control_frames.size():
			var cam := split.camera_for(p, camera) if split != null else camera
			move = cam.steer(_control_frames[p], raw, SimClock.DT)
		var bits := 0
		if Input.is_action_pressed(InputSetup.action_name(p, "sprint")):
			bits |= InputFrame.Act.SPRINT
		if Input.is_action_pressed(InputSetup.action_name(p, "plant")):
			bits |= InputFrame.Act.PLANT
		for act: String in InputSetup.BUSINESS:
			if Input.is_action_pressed(InputSetup.action_name(p, act)):
				bits |= InputSetup.BUSINESS[act]
		out.append(InputFrame.make(move, bits))
	return out


## Maps the keys and pads for this session's players (InputSetup).
func _map_input() -> void:
	InputSetup.install(world.dogs.size(), Input.get_connected_joypads())


func _on_joy_changed(_device: int, _connected: bool) -> void:
	if world != null:
		_map_input()


## Pair 1's camera while the screen is split, else null.
func _second_camera() -> Camera3D:
	return split.second if split != null and split.active else null


func _check_playback() -> void:
	var expected: String = playback.checkpoints.get(world.tick, "")
	if expected != "" and expected != world.state_hash():
		printerr("replay drifted at tick %d" % world.tick)


func _draw(alpha: float) -> void:
	view.draw(alpha)
	rope_view.draw(alpha)
	pigeons.draw(alpha, _view_dt)
	hazard_view.draw(alpha)
	crowd_view.draw(alpha)
	petanca_view.draw(alpha)
	gegant_view.draw(alpha)
	castellers_view.draw(_view_dt)
	pushers.update()
	if overlay != null and overlay.visible:
		overlay.draw_ropes(world)
	if place_labels != null and place_banner != null and not world.dogs.is_empty():
		place_banner.set_place(place_labels.nearest_label(world.dogs[0].position))
	if place_labels != null and camera != null:
		place_labels.update(camera.overview.share())
	if results_card != null and not results_card.shown and world.mission != null:
		if world.mission.state != MissionSim.State.PLAYING:
			var m := world.mission
			var c := m.cracks[0] if not m.cracks.is_empty() else 0
			results_card.show_result(
				m.state == MissionSim.State.FINISHED,
				m.mission.title,
				m.stars(),
				m.goals_done(),
				m.mission.goals.size(),
				c,
				m.mission.cracks
			)


func _sample_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in world.dogs.size():
		if i < world.humans.size() and i < world.ropes.size():
			out.append_array(
				CameraRig.sample_points(world.dogs[i], world.humans[i], world.ropes[i])
			)
		else:
			out.append(view.dog_position(i) + Vector3(0.0, 0.35, 0.0))
	return out


## How much of the lens this frame gets: the overview's share, and none for
## a drive's fixed camera, whatever the overview was left at.
func _lens_share() -> float:
	return camera.overview.share() if follow_camera else 0.0


## What the lens never blurs (docs/specs/tilt-shift.md): each dog and each
## human from feet to head, and every point of every leash.
func _sharp_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in world.dogs.size():
		var d := view.dog_position(i)
		out.append_array([d, d + Vector3(0.0, DOG_TOP, 0.0)])
	for h in world.humans:
		out.append_array([h.position, h.position + Vector3(0.0, HumanSim.HEIGHT, 0.0)])
	for r in world.ropes:
		out.append_array(Array(r.points))
	return out


## Snaps everything that eases by real time (a following camera, occlusion
## fades) to where it is heading, so a drive's shot does not depend on how
## fast frames were drawn.
func settle_view() -> void:
	if follow_camera:
		camera.snap_world(world)
	if split != null:
		split.update(world, camera, 0.0, follow_camera)
		split.snap(world, camera)
	fader.update(camera, _sample_points(), SETTLE_DT, _second_camera())
	look.update(camera, _sharp_points(), _lens_share())


## The point the follow camera looks at: the middle of every dog.
func focus() -> Vector3:
	var sum := Vector3.ZERO
	for i in world.dogs.size():
		sum += view.dog_position(i)
	return sum / world.dogs.size()


func _show_card(path: String) -> void:
	if not FileAccess.file_exists(path):
		printerr("no feel card at ", path)
		return
	var panel := FeelCardPanel.new()
	add_child(panel)
	panel.show_card(FileAccess.get_file_as_string(path).strip_edges())


static func command_line_options() -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var kv := arg.trim_prefix("--").split("=", true, 1)
			out[kv[0]] = kv[1]
	return out
