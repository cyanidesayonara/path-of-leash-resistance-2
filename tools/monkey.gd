extends SceneTree
## The overlay and key monkey: seeded key presses through every overlay.
## Backlog T12, docs/specs/overlays.md. It plays through the real input path
## against three invariants:
##   1. Esc closes the top overlay and nothing else.
##   2. A walk ends only from its own prompt.
##   3. The camera does not jump when an overlay opens or closes.
## Run it through tools/monkey.sh, which keeps user:// out of the real save:
##   bash tools/monkey.sh --monkey-seed=3 --presses=300 [--monkey-mode=playtest|standalone]
##     [--mission=res://data/missions/first_walk.json] [--keys=V,M,M,Escape]
## Standalone play reads the command line as the game does, so it needs
## --mission (with none, the title screen would open).
## --keys plays those keys in order instead of seeded ones (a failure's trail,
## to reproduce it; "click" clicks the first button of the top overlay).
## Prints one line per broken invariant with the presses that led there, and
## exits 1 when any broke.

const PLAYTEST := "playtest"
const STANDALONE := "standalone"
const DEFAULT_MISSION := "res://data/missions/first_walk.json"
const DEFAULT_PRESSES := 300
## Frames from one action to the next: the press lands, settles and is checked.
const ACTION_FRAMES := 8
## The camera is measured over WINDOW frames before the press, WINDOW frames
## after it (the transition) and the WINDOW frames after those.
const WINDOW := 4
## Frames a key stays down: orbit and walk keys are read while held.
const HOLD_FRAMES := 2
## Frames for a new session to build before the next action.
const BOOT_FRAMES := 3
## A jump: one frame over an overlay opening or closing moves the camera
## JUMP_RATIO times as far as the frames either side of it, and this much
## more. An eased move that a pause held and let go is motion, not a jump.
const JUMP_METERS := 0.3
const JUMP_DEGREES := 2.0
const JUMP_RATIO := 1.5
## Broken invariants reported before the run stops.
const MAX_FAILURES := 5
## Presses kept for a failure's trail.
const TRAIL := 10
## Keys and how often each is pressed, out of the sum.
const KEYS := {
	KEY_ESCAPE: 8,
	KEY_T: 3,
	KEY_M: 1,
	KEY_P: 3,
	KEY_TAB: 3,
	KEY_H: 2,
	KEY_B: 2,
	KEY_C: 1,
	KEY_V: 1,
	KEY_K: 1,
	KEY_R: 1,
	KEY_SPACE: 1,
	KEY_ENTER: 1,
	KEY_F: 1,
	KEY_1: 1,
	KEY_2: 1,
	KEY_W: 2,
	KEY_A: 2,
	KEY_S: 1,
	KEY_D: 2,
	KEY_Q: 1,
	KEY_E: 1,
}
## Pseudo-keys: a click on a button of the open overlay, and the walk ending
## by its own rules (the results card).
const CLICK := -1
const END_WALK := -2
const PSEUDO := {CLICK: 6, END_WALK: 1}
## Pause menu items that leave the program: never clicked.
const NEVER_CLICK := ["Quit Game", "Quit", "Quit to desktop"]

var mode := PLAYTEST
var mission := DEFAULT_MISSION
var presses := DEFAULT_PRESSES
var rng := RandomNumberGenerator.new()
var runner: PlaytestRunner
var session: Session
var failures: Array[String] = []
var trail: Array[String] = []
## Open modal overlays, oldest first: the last is the top.
var stack: Array[String] = []

var _pressed := 0
var _frame := 0
var _wait := BOOT_FRAMES
var _held: Key = KEY_NONE
var _hold_left := 0
var _pending: Dictionary = {}
var _poses: Array[Transform3D] = []
var _photo_pose := Transform3D()
var _photo_was := false
var _save := ""
var _script: Array[String] = []


func _initialize() -> void:
	var opts := Session.command_line_options()
	mode = opts.get("monkey-mode", PLAYTEST)
	mission = opts.get("mission", DEFAULT_MISSION)
	var seed_text: String = opts.get("monkey-seed", "1")
	rng.seed = seed_text.to_int()
	var presses_text: String = opts.get("presses", str(DEFAULT_PRESSES))
	presses = presses_text.to_int()
	_save = opts.get("save", "user://monkey_save.json")
	var keys_text: String = opts.get("keys", "")
	if keys_text != "":
		for k in keys_text.split(","):
			_script.append(k.strip_edges())
		presses = _script.size()
	if mode not in [PLAYTEST, STANDALONE]:
		printerr("monkey: --monkey-mode is playtest or standalone")
		quit(2)
		return
	if mode == STANDALONE and not opts.has("mission"):
		printerr("monkey: standalone play needs --mission")
		quit(2)
		return
	InputSetup.install()
	if mode == PLAYTEST:
		var card := PlaytestCard.parse(
			JSON.stringify({"title": "monkey", "items": [{"do": "monkey", "expect": "x"}]})
		)
		runner = PlaytestRunner.new(card, "")
		runner.make_session = _new_session
		runner.quit = func() -> void: _fail("the playtest quit")
		root.add_child(runner)
		runner.start_item(0)
		session = runner.session
	else:
		# standalone play reads the command line, as the game does
		session = Session.new()
		root.add_child(session)
	_follow(session)
	print("monkey: %s, seed %d, %d presses, %s" % [mode, rng.seed, presses, mission])


func _new_session(opts: Dictionary[String, String]) -> Node:
	var s := Session.new()
	var o: Dictionary[String, String] = opts.duplicate()
	o["mission"] = mission
	o["save"] = _save
	o.erase("save-replay")
	s.options = o
	s.own_options = true
	return s


func _follow(s: Session) -> void:
	session = s
	if s != null and not s.restarted.is_connected(_on_restarted):
		s.restarted.connect(_on_restarted)


func _on_restarted(fresh: Node) -> void:
	var s: Session = fresh
	_follow(s)


func _process(_delta: float) -> bool:
	_frame += 1
	_release_held()
	if mode == PLAYTEST and runner.hub.mode == PlaytestHub.Mode.FLAG:
		# M flags in a playtest and pauses for a note: not a walk ending, and
		# a pause held over an action would freeze the camera across it
		runner.keep_flag("")
	if _live():
		# this runs before the nodes' _process: the camera still shows the
		# frame before photo mode took the view over
		if session.photo_mode.active and not _photo_was:
			_photo_pose = session.camera.global_transform
		_photo_was = session.photo_mode.active
		_poses.append(session.camera.global_transform)
		if _poses.size() > WINDOW * 3 + 1:
			_poses.pop_front()
	_wait -= 1
	if _wait > 0:
		return false
	if not _pending.is_empty():
		_check(_pending)
		_pending = {}
	if failures.size() >= MAX_FAILURES or _pressed >= presses:
		_finish()
		return true
	if not _live() or _state()["ended"]:
		_recover()
		_wait = BOOT_FRAMES
		return false
	_act()
	_wait = ACTION_FRAMES
	return false


## The session is in the tree, built and taking input.
func _live() -> bool:
	return (
		session != null
		and is_instance_valid(session)
		and session.is_inside_tree()
		and session.camera != null
		and session.world != null
	)


## Back to a walk after one ended (the hub's verdict line, or a fresh session).
func _recover() -> void:
	stack.clear()
	_poses.clear()
	_photo_was = false
	if mode == PLAYTEST:
		if runner.hub.mode == PlaytestHub.Mode.VERDICT:
			runner.submit_pad("skip")
		if runner.session == null:
			runner.start_item(0)
		var s: Session = runner.session
		_follow(s)
	elif session == null or not is_instance_valid(session):
		for child in root.get_children():
			if child is Session:
				var s: Session = child
				_follow(s)


func _act() -> void:
	var before := _state()
	before["top"] = _top(before)
	var key := _pick_key(before)
	var label := _label(key)
	_pressed += 1
	trail.append(label)
	if trail.size() > TRAIL:
		trail.pop_front()
	_pending = {"key": key, "label": label, "before": before, "session": session}
	if key == CLICK:
		_click(before)
	elif key == END_WALK:
		if session.world.mission != null:
			session.world.mission.state = MissionSim.State.FAILED
	else:
		_press(key)


func _label(key: int) -> String:
	match key:
		CLICK:
			return "click"
		END_WALK:
			return "the walk ends by its rules"
	return OS.get_keycode_string(key as Key)


func _pick_key(before: Dictionary) -> int:
	if not _script.is_empty():
		return _scripted(_script[_pressed])
	var weights: Dictionary = KEYS.duplicate()
	weights.merge(PSEUDO)
	var modal: Array = before["modal"]
	if modal.has("photo"):
		# Space and Enter snap a PNG, which a headless run cannot render
		weights.erase(KEY_SPACE)
		weights.erase(KEY_ENTER)
	var total := 0
	for k: int in weights:
		var w: int = weights[k]
		total += w
	var roll := rng.randi_range(1, total)
	for k: int in weights:
		var w: int = weights[k]
		roll -= w
		if roll <= 0:
			return k
	return KEY_ESCAPE


static func _scripted(text: String) -> int:
	if text == "click":
		return CLICK
	if text == "end":
		return END_WALK
	return OS.find_keycode_from_string(text)


func _press(key: int) -> void:
	var code: Key = key as Key
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	_held = code
	_hold_left = HOLD_FRAMES


func _release_held() -> void:
	if _held == KEY_NONE:
		return
	_hold_left -= 1
	if _hold_left > 0:
		return
	var ev := InputEventKey.new()
	ev.keycode = _held
	ev.physical_keycode = _held
	ev.pressed = false
	Input.parse_input_event(ev)
	_held = KEY_NONE


## A click on a random button of the top overlay, as its pressed signal.
func _click(before: Dictionary) -> void:
	var buttons := _buttons(_overlay_node(_top(before)))
	if buttons.is_empty():
		_pending["label"] = "click (nothing to click)"
		return
	var b := buttons[0 if not _script.is_empty() else rng.randi_range(0, buttons.size() - 1)]
	before["clicked"] = _top(before)
	_pending["label"] = "click '%s'" % b.text
	trail[-1] = _pending["label"]
	b.pressed.emit()


func _buttons(node: Node) -> Array[Button]:
	var out: Array[Button] = []
	if node == null:
		return out
	for child in node.find_children("*", "Button", true, false):
		var b: Button = child
		if b.is_visible_in_tree() and not b.disabled and b.text not in NEVER_CLICK:
			out.append(b)
	return out


func _overlay_node(name: String) -> Node:
	var nodes := {
		"walks": session.mission_menu,
		"map": session.transit_map,
		"pause": session.pause_menu,
		"dogs": session.dog_picker,
		"results": session.results_card,
		"llista": session.llista_run.panel if session.llista_run != null else null,
	}
	return nodes.get(name)


func _top(before: Dictionary) -> String:
	var modal: Array = before["modal"]
	for i in range(stack.size() - 1, -1, -1):
		if modal.has(stack[i]):
			return stack[i]
	if before["results"]:
		return "results"
	return ""


## What is open, and whether the walk is still the one being played.
func _state() -> Dictionary:
	var modal: Array[String] = []
	var s := session
	var dogs_back := ""
	var results := false
	var riding := false
	var legend := false
	if _live():
		if s.mission_menu != null and s.mission_menu.visible:
			modal.append("walks")
		if s.transit_map != null and s.transit_map.visible:
			modal.append("map")
		if s.photo_mode.active:
			modal.append("photo")
		if s.pause_menu != null and s.pause_menu.showing:
			modal.append("pause")
		if s.dog_picker != null and s.dog_picker.showing:
			modal.append("dogs")
			dogs_back = s.dog_picker.get_meta("back", "")
		if s.llista_run != null and s.llista_run.panel.showing:
			modal.append("llista")
		results = s.results_card != null and s.results_card.shown
		legend = s.controls_legend != null and s.controls_legend.visible
		for child in s.get_children():
			if child is MetroRide:
				var ride: MetroRide = child
				riding = riding or ride.riding
	var ended := not _live()
	if mode == PLAYTEST and runner.hub.mode != PlaytestHub.Mode.PLAYING:
		ended = runner.hub.mode != PlaytestHub.Mode.FLAG
	return {
		"modal": modal,
		"dogs_back": dogs_back,
		"results": results,
		"riding": riding,
		"film": _live() and s.film != null and is_instance_valid(s.film),
		"legend": legend,
		"ended": ended,
		"verdict": mode == PLAYTEST and runner.hub.mode == PlaytestHub.Mode.VERDICT,
	}


func _check(p: Dictionary) -> void:
	var key: int = p["key"]
	var before: Dictionary = p["before"]
	var after := _state()
	var label: String = p["label"]
	var was: Array = before["modal"]
	var now: Array = after["modal"]
	var replaced: bool = p["session"] != session
	var ended: bool = after["ended"] or replaced
	if ended:
		if not _may_end(key, label, before, after):
			var how := "the playtest asked for a verdict" if after["verdict"] else "a new session"
			if not replaced and not after["verdict"]:
				how = "the session left the tree"
			_fail("%s ended the walk with %s open (%s)" % [label, _open_list(before), how])
		return
	_update_stack(now)
	if before["film"]:
		return  # a film playing takes the press, which only skips it
	if key == KEY_ESCAPE:
		_check_esc(before, now)
	if was != now and _live():
		_check_camera(label, was, now)


## A walk may end from Esc with nothing over it (the playtest's own
## prompt), R, a pick in a menu that was open, the metro ride a pick
## started, or its own rules.
func _may_end(key: int, label: String, before: Dictionary, after: Dictionary) -> bool:
	var modal: Array = before["modal"]
	if before["riding"]:
		return true  # Esc, Space, Enter or the clock end the ride a pick started
	if key == KEY_ESCAPE and modal.is_empty() and mode == PLAYTEST:
		return after["verdict"]  # the results card included: the walk is over
	# a click on a walk (the walks menu, the map), on the results card's
	# Walk again or on the pause menu's Restart; nothing else ends it
	var clicked: String = before.get("clicked", "")
	var picked := (
		key == CLICK
		and (
			clicked in ["walks", "map"]
			or label.begins_with("click 'Restart")
			or label.contains("Walk again")
		)
	)
	var menu_pick: bool = modal.has("walks") and key in [KEY_F, KEY_1, KEY_2]
	# Space and Enter press the focused button of an open walks menu, map or
	# results card (which focuses Walk again)
	var shown: bool = before["results"]
	var menu_open := modal.has("walks") or modal.has("map") or shown
	menu_pick = menu_pick or (menu_open and key in [KEY_SPACE, KEY_ENTER])
	return key == KEY_R or picked or menu_pick


func _check_esc(before: Dictionary, now: Array) -> void:
	var was: Array = before["modal"]
	if was.is_empty():
		# a walk that ended returned before this: in a playtest, the hub's
		# verdict is Esc's only answer with nothing open
		if mode == PLAYTEST:
			_fail("Esc with nothing open did not end the playtest's try")
		elif not now.has("pause"):
			_fail("Esc with nothing open did not open the pause menu")
		return
	var top: String = before["top"]
	var expected := was.duplicate()
	expected.erase(top)
	if top == "dogs" and before["dogs_back"] == "pause":
		expected.append("pause")  # the picker goes back to the menu that opened it
	if now != expected:
		_fail(
			(
				"Esc with %s open (top: %s) left %s open, expected %s"
				% [_open_list(before), top, _list(now), _list(expected)]
			)
		)


func _check_camera(label: String, was: Array, now: Array) -> void:
	if _poses.size() < WINDOW * 3 + 1:
		return  # the walk started inside the window
	var moves: Array[float] = []
	var turns: Array[float] = []
	for i in range(1, _poses.size()):
		moves.append(_poses[i].origin.distance_to(_poses[i - 1].origin))
		turns.append(rad_to_deg(_poses[i].basis.z.angle_to(_poses[i - 1].basis.z)))
	var at := maxi(_jump_frame(moves, JUMP_METERS), _jump_frame(turns, JUMP_DEGREES))
	var jumped := at >= 0
	var moved := moves[maxi(at, WINDOW)]
	var turned := turns[maxi(at, WINDOW)]
	if was.has("photo") and not now.has("photo"):
		# photo mode hands the view back where it took it: the first frame
		# that moves is the hand-back (moves[i] is the move into _poses[i + 1]),
		# and from there the view goes on as play's camera
		var back := _poses[WINDOW * 2]
		for i in range(WINDOW, WINDOW * 2):
			if moves[i] > 0.0 or turns[i] > 0.0:
				back = _poses[i + 1]
				break
		moved = back.origin.distance_to(_photo_pose.origin)
		turned = rad_to_deg(back.basis.z.angle_to(_photo_pose.basis.z))
		# the frames after the hand-back say how far play's camera goes in a
		# frame by itself; the hand-back frame's own move is what is measured
		var after_back := WINDOW * 2
		for i in range(WINDOW, WINDOW * 2):
			if moves[i] > 0.0 or turns[i] > 0.0:
				after_back = i + 1
				break
		jumped = (
			moved > _most(moves, after_back, WINDOW * 3) + JUMP_METERS
			or turned > _most(turns, after_back, WINDOW * 3) + JUMP_DEGREES
		)
	if jumped:
		_fail(
			(
				"the camera jumped %.2f m and %.1f degrees when %s turned %s into %s (m a frame: %s)"
				% [moved, turned, label, _list(was), _list(now), _frames_text(moves)]
			)
		)


## The first frame of the transition window that moves JUMP_RATIO times as
## far as both frames beside it, and `slack` more; -1 when none does.
static func _jump_frame(values: Array[float], slack: float) -> int:
	for i in range(WINDOW, WINDOW * 2):
		var beside := maxf(values[i - 1], values[i + 1])
		if values[i] > beside * JUMP_RATIO + slack:
			return i
	return -1


static func _frames_text(values: Array[float]) -> String:
	var parts: Array[String] = []
	for v in values:
		parts.append("%.2f" % v)
	return " ".join(parts)


static func _most(values: Array[float], from: int, to: int) -> float:
	var most := 0.0
	for i in range(from, to):
		most = maxf(most, values[i])
	return most


func _update_stack(now: Array) -> void:
	for name: String in stack.duplicate():
		if not now.has(name):
			stack.erase(name)
	for name: String in now:
		if not stack.has(name):
			stack.append(name)


func _open_list(before: Dictionary) -> String:
	var modal: Array = before["modal"]
	var names := modal.duplicate()
	if before["results"]:
		names.append("results")
	return _list(names)


func _list(names: Array) -> String:
	return "nothing" if names.is_empty() else "[%s]" % ", ".join(names)


func _fail(why: String) -> void:
	var line := (
		"monkey FAIL press %d (seed %d): %s; presses: %s"
		% [_pressed, rng.seed, why, " > ".join(trail)]
	)
	failures.append(line)
	printerr(line)


func _finish() -> void:
	if failures.is_empty():
		print("monkey OK: %d presses, every invariant held" % _pressed)
	else:
		print("monkey: %d broken invariants in %d presses" % [failures.size(), _pressed])
	quit(0 if failures.is_empty() else 1)
