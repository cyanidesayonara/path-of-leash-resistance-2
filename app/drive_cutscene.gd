class_name DriveCutscene
extends RefCounted
## A drive's cutscene step (docs/specs/cutscenes.md):
##   {"do": "cutscene", "path": "res://data/cutscenes/walkies.json",
##    "skip_at": 2.0, "shots": [1.0, 5.0], "budget": "walkies"}
## `fill` fills the captions' {keys}: {"barri": "Gràcia"} for the arrival.
## Plays the film over the session, one CutscenePlayer.STEP a drive frame,
## so a drive's report is the same on every run. At `skip_at` it presses
## and releases a real key through Input, as a player would; the film hears
## no other key. At each time in `shots` it takes a shot, a frame later so
## the picture is that moment's. With `budget` it samples every frame of the
## film as a budget step does. The film's last state goes into the drive's
## states as "cutscene".

## Frames a pressed key may take to reach the film before the step gives up.
const SKIP_WAIT := 10
## Film steps a proof takes at most for a frame it draws between shots, and how
## many before a shot it draws one by one, for whatever settles over frames.
const HASTE := 120
const LEAD := 4

var player: CutscenePlayer
## The last film's state(), or {"error": ...}.
var last: Dictionary = {}
var _shot := 0
var _waited := 0
var _due := ""


## Runs this frame of the step; true when it is over. Shots and budget
## samples go through the drive's own (`d`), as its shot and budget steps.
func frame(s: Session, st: Dictionary, d: Drive) -> bool:
	var budget := str(st.get("budget", ""))
	if player == null:
		var over := _start(s, st)
		if not over and budget != "":
			d._samples.clear()
			var rid := s.get_viewport().get_viewport_rid()
			RenderingServer.viewport_set_measure_render_time(rid, true)
		return over
	if budget != "":
		d._samples.append(d._sample(s))
	if _due != "":
		d._shot(s, {"name": _due, "note": "film t %.2f" % player.t})
		d._shots.back()["camera"] = player.camera_pose()
		_due = ""
	var skip_at := _num(st.get("skip_at", -1.0))
	if skip_at >= 0.0 and player.t >= skip_at:
		if _waited == 0:
			_press()
		_waited += 1
		if not player.done and _waited <= SKIP_WAIT:
			return false
	else:
		player.advance(CutscenePlayer.STEP)
		# a proof wants the shots: the frames between need stepping, not drawing
		if d.proof and skip_at < 0.0:
			for _i in HASTE - 1:
				if player.done or _shot_due(st, LEAD):
					break
				player.advance(CutscenePlayer.STEP)
	var shots: Array = st.get("shots", [])
	while _shot < shots.size() and typeof(shots[_shot]) not in [TYPE_FLOAT, TYPE_INT]:
		printerr("drive: cutscene shot %s is not a time; skipped" % str(shots[_shot]))
		_shot += 1
	if _shot < shots.size() and player.t >= _num(shots[_shot]):
		_due = "%s_%04.1f" % [player.cutscene.id, _num(shots[_shot])]
		_shot += 1
	if not player.done and _waited <= SKIP_WAIT:
		return false
	if budget != "":
		d._budgets.append(Drive._summarize(budget, d._samples))
	last = player.state()
	player.queue_free()
	player = null
	return true


## Whether the film has come to within `lead` steps of its next shot.
func _shot_due(st: Dictionary, lead: int) -> bool:
	var shots: Array = st.get("shots", [])
	return _shot < shots.size() and player.t + lead * CutscenePlayer.STEP >= _num(shots[_shot])


func _start(s: Session, st: Dictionary) -> bool:
	var path := str(st.get("path", ""))
	var fill: Dictionary[String, String] = {}
	var fill_v: Variant = st.get("fill", {})
	if typeof(fill_v) == TYPE_DICTIONARY:
		var fd: Dictionary = fill_v
		for k: Variant in fd:
			fill[str(k)] = str(fd[k])
	player = CutscenePlayer.of(path, fill)
	if player == null:
		last = {"error": "cannot read %s" % path}
		printerr("drive: cutscene: cannot read %s" % path)
		return true
	player.stage = SessionFilms.stage_of(s, player.cutscene)
	if player.stage == null and player.cutscene.stage != "":
		player.free()
		player = null
		last = {"error": "%s has nowhere to play" % path}
		return true
	player.manual = true
	s.add_child(player)
	_shot = 0
	_waited = 0
	_due = ""
	var skip_at := _num(st.get("skip_at", -1.0))
	var shots: Array = st.get("shots", [])
	for at: Variant in shots:
		if skip_at >= 0.0 and _num(at) > skip_at:
			printerr("drive: cutscene shot at %s comes after skip_at; it is not taken" % at)
	return false


## A press and its release, heard by the film alone.
func _press() -> void:
	player.listen = true
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_SPACE
		ev.physical_keycode = KEY_SPACE
		ev.pressed = down
		Input.parse_input_event(ev)


static func _num(v: Variant) -> float:
	return Cutscene.num(v) if typeof(v) in [TYPE_FLOAT, TYPE_INT] else -1.0
