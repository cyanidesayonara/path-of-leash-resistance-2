extends SceneTree
## Can the whole game be played with nothing but a pad? (docs/specs/controls.md)
## Opens every screen the way a pad does, in a running tree. On each it walks
## the focus with the D-pad from where it starts, and says what it cannot
## reach, what it reaches outside the screen, and whether B goes back.
## Prints each failure, then "pad walk: N screens, M failures", and exits 1 on
## any. tests/tools/test_pad_walk.py runs it, in a throwaway user://.
## Usage: godot --headless --path . -s tools/pad_walk.gd -- [--save=... --settings=...]

const WALK := "res://data/missions/first_walk.json"
const WAYS: Array[JoyButton] = [
	JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT
]
const SETTLE := 3  # frames for a screen to lay itself out

var sess: Session
var _screens := 0
var _failures := 0


func _initialize() -> void:
	InputSetup.install()
	await process_frame
	sess = Session.new()
	root.add_child(sess)
	await _title()
	sess.free()
	sess = Session.new()
	sess.own_options = true
	sess.options = {"mission": WALK}
	root.add_child(sess)
	await _play()
	print("pad walk: %d screens, %d failures" % [_screens, _failures])
	quit(1 if _failures > 0 or _screens == 0 else 0)


func _title() -> void:
	var t := sess.title_screen
	if t == null:
		_fail("title", "it did not open")
		return
	await _look("title", t)
	await _there_and_back("dogs", t, "Choose your dog", func() -> Node: return sess.dog_picker)
	await _there_and_back("human", t, "Choose your human", func() -> Node: return sess.human_picker)
	t.open_walks.emit()
	await _look("walks", sess.mission_menu)
	await _back("walks", sess.mission_menu, t)
	# with no walk played yet, Play goes straight to the first one
	SessionUi.toggle_overlay(sess, "map")
	await _look("map", sess.transit_map)
	await _back("map", sess.transit_map, t)
	await _settings(t)


## The settings from `under`, and the two screens behind them.
func _settings(under: Node) -> void:
	await _press_button(under, "Settings")
	var s := sess.settings_menu
	await _look("settings", s)
	await _there_and_back(
		"controls", s, "Keys and buttons", func() -> Node: return sess.controls_menu
	)
	await _there_and_back("credits", s, "Credits", func() -> Node: return sess.credits_screen)
	await _back("settings", s, under)


func _play() -> void:
	var pause := sess.pause_menu
	await _tap(JOY_BUTTON_START)
	await _look("pause", pause)
	await _settings(pause)
	await _there_and_back(
		"dogs from pause", pause, "Choose your dog", func() -> Node: return sess.dog_picker
	)
	await _there_and_back(
		"human from pause", pause, "Choose your human", func() -> Node: return sess.human_picker
	)
	await _back("pause", pause, null)
	await _join(pause)
	await _tap(JOY_BUTTON_BACK)
	await _look("map in play", sess.transit_map)
	await _back("map in play", sess.transit_map, null)
	await _tap(JOY_BUTTON_DPAD_DOWN)
	if sess.llista_run != null:
		_open("list", sess.llista_run.panel)
		await _back("list", sess.llista_run.panel, null)
	SessionUi.toggle_overlay(sess, "photo")
	await _tap(JOY_BUTTON_B)
	if sess.photo_mode.active:
		_fail("photo", "B does not leave it")
	sess.world.mission.state = MissionSim.State.FAILED
	await _settle()
	await _look("results", sess.results_card)


## A second pad's Start, then its A: the same walk with two dogs, and there
## the first pad's Start pauses on Resume again.
func _join(pause: PauseMenu) -> void:
	SessionKeys.pads = func() -> Array[int]: return [0, 1]
	await _tap(JOY_BUTTON_START, 0)
	if not _on(pause, "Resume"):
		_fail("join", "the first pad's Start is not on Resume")
	await _tap(JOY_BUTTON_B, 0)
	await _tap(JOY_BUTTON_START, 1)
	if not _on(pause, "Two dogs"):
		_fail("join", "the second pad's Start is not on Two dogs")
	var was := sess
	sess.restarted.connect(func(fresh: Session) -> void: sess = fresh)
	await _tap(JOY_BUTTON_A, 1)
	if sess == was or sess.world.dogs.size() != 2:
		_fail("join", "A did not bring a second dog")
	elif sess.mission_path != WALK:
		_fail("join", "it is another walk")
	SessionKeys.pads = Callable(Input, "get_connected_joypads")


## Whether `screen`'s button that says `text` has the focus.
func _on(screen: Node, text: String) -> bool:
	var at := root.gui_get_focus_owner() as Button
	return at != null and screen.is_ancestor_of(at) and _says(at, text)


func _there_and_back(what: String, from: Node, button: String, to: Callable) -> void:
	await _press_button(from, button)
	var screen: Node = to.call()
	await _look(what, screen)
	await _back(what, screen, from)


## B closes `screen`, and the one under it can be walked again.
func _back(what: String, screen: Node, under: Node) -> void:
	await _tap(JOY_BUTTON_B)
	if _shows(screen):
		_fail(what, "B does not go back")
		sess._on_pause_key(KEY_ESCAPE)
		await _settle()
	if under == null:
		return
	var at := root.gui_get_focus_owner()
	if not _shows(under):
		_fail(what, "B does not go back to the screen before it")
	elif at == null or not under.is_ancestor_of(at):
		_fail(what, "nothing has the focus after B")


## Walks `screen` with the D-pad.
func _look(what: String, screen: Node) -> void:
	await _settle()
	if not _open(what, screen):
		return
	var first := root.gui_get_focus_owner()
	if first == null or not screen.is_ancestor_of(first):
		_fail(what, "nothing on it has the focus")
		return
	var met: Array[Control] = [first]
	var i := 0
	while i < met.size():
		for way in WAYS:
			met[i].grab_focus()
			_send(way)
			var at := root.gui_get_focus_owner()
			if at != null and not at in met:
				met.append(at)
				if not screen.is_ancestor_of(at):
					_fail(what, "the D-pad leaves it, to %s" % _name_of(at))
					return
		i += 1
	for c in _wanted(screen):
		if not c in met:
			_fail(what, "the D-pad does not reach %s" % _name_of(c))
	first.grab_focus()


func _open(what: String, screen: Node) -> bool:
	_screens += 1
	if not _shows(screen):
		_fail(what, "it did not open")
		return false
	return true


## What a player can use on `screen`.
func _wanted(screen: Node) -> Array[Control]:
	var out: Array[Control] = []
	for node in screen.find_children("*", "Control", true, false):
		var c: Control = node
		var off := c is BaseButton and (c as BaseButton).disabled
		if c.focus_mode == Control.FOCUS_ALL and c.is_visible_in_tree() and not off:
			out.append(c)
	return out


## Moves to the button that says `text` and presses A.
func _press_button(on: Node, text: String) -> void:
	for node in on.find_children("*", "Button", true, false):
		var b: Button = node
		if b.is_visible_in_tree() and _says(b, text):
			b.grab_focus()
			await _tap(JOY_BUTTON_A)
			return
	_fail(text, "no such button on %s" % on.get_class())


static func _says(b: Button, text: String) -> bool:
	if b.text.contains(text):
		return true
	for l in b.find_children("*", "Label", true, false):
		if (l as Label).text.contains(text):
			return true
	return false


static func _shows(screen: Node) -> bool:
	if screen is CanvasLayer:
		return (screen as CanvasLayer).visible
	return screen is CanvasItem and (screen as CanvasItem).is_visible_in_tree()


static func _name_of(c: Control) -> String:
	var b := c as Button
	return "'%s'" % b.text if b != null and b.text != "" else str(c.get_path())


func _tap(button: JoyButton, device := 0) -> void:
	_send(button, device)
	await _settle()


func _send(button: JoyButton, device := 0) -> void:
	for down: bool in [true, false]:
		var ev := InputEventJoypadButton.new()
		ev.device = device
		ev.button_index = button
		ev.pressed = down
		ev.pressure = 1.0 if down else 0.0
		root.push_input(ev)


func _settle() -> void:
	for _i in SETTLE:
		await process_frame


func _fail(what: String, why: String) -> void:
	_failures += 1
	print("%s: %s" % [what, why])
