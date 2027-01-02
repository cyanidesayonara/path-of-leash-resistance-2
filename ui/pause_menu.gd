class_name PauseMenu
extends CanvasLayer
## The pause menu for standalone play (Esc in live play, Tab anywhere).
## Freezes the walk while open and gives one click to Restart, Walks, the
## metro map, photo mode, Settings, the controls, the light, rain, sound
## and Quit, each with its key named beside it. Pure ui/.

signal key_picked(code: Key)
## Switch Walk has no key: M is the playtest's flag key (backlog T12).
signal walks_picked

## Settings has no key either: it opens the settings menu over the walk.
signal settings_picked
## Choose your dog, B in the walk.
signal dogs_picked
signal human_picked
signal coop_toggled

const ROW_TEXT := 17
const COOP_OFF := "Two dogs (couch co-op)"
const COOP_ON := "One dog (solo)"
const ITEMS: Array[Dictionary] = [
	{"id": "resume", "label": "Resume walk", "key": KEY_ESCAPE, "hint": "Esc"},
	{"id": "restart", "label": "Restart walk", "key": KEY_R, "hint": "R"},
	{"id": "walks", "label": "Switch walk", "key": KEY_NONE, "hint": ""},
	{"id": "coop", "label": COOP_OFF, "key": KEY_NONE, "hint": ""},
	{"id": "map", "label": "Metro map", "key": KEY_T, "hint": "T"},
	{"id": "photo", "label": "Photo mode", "key": KEY_P, "hint": "P"},
	{"id": "llista", "label": "Goals", "key": KEY_L, "hint": "L"},
	{"id": "dogs", "label": "Choose your dog", "key": KEY_B, "hint": "B"},
	{"id": "human", "label": "Choose your human", "key": KEY_NONE, "hint": ""},
	{"id": "settings", "label": "Settings", "key": KEY_NONE, "hint": ""},
	{"id": "controls", "label": "Controls legend", "key": KEY_H, "hint": "H"},
	{"id": "sun", "label": "Day or golden hour", "key": KEY_K, "hint": "K"},
	{"id": "rain", "label": "Rain shower", "key": KEY_J, "hint": "J"},
	{"id": "mute", "label": "Sound on or off", "key": KEY_N, "hint": "N"},
	{"id": "quit", "label": "Quit to desktop", "key": KEY_NONE, "hint": ""},
]

var showing := false
var _buttons: Dictionary[String, Button] = {}
var _root: Control
var _list: VBoxContainer


func _init() -> void:
	visible = false


func _ready() -> void:
	layer = 24
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiFit.wrap(self, _root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(UiTheme.NAVY_DEEP, 0.5)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(440, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)
	var kick := Label.new()
	kick.text = "THE WALK IS ON HOLD"
	kick.theme_type_variation = "Kicker"
	box.add_child(kick)
	var head := Label.new()
	head.text = "Paused"
	head.theme_type_variation = "Heading"
	box.add_child(head)
	var sub := Label.new()
	sub.text = "Your human has not noticed. They are on their phone."
	sub.theme_type_variation = "Muted"
	box.add_child(sub)
	box.add_child(HSeparator.new())
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 0)
	box.add_child(_list)
	for it in ITEMS:
		var aid: String = it["id"]
		var kcode: Key = it["key"]
		if aid == "quit" and OS.has_feature("web"):
			continue  # a browser tab has no desktop to quit to
		var btn := Button.new()
		btn.theme_type_variation = "MenuRow"
		btn.text = str(it["label"])
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", ROW_TEXT)  # fifteen of them
		btn.custom_minimum_size = Vector2(0, 38)
		var hint := str(it["hint"])
		if hint != "":
			var key_lbl := Label.new()
			key_lbl.text = hint
			key_lbl.theme_type_variation = "Small"
			key_lbl.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
			key_lbl.offset_left = -64
			key_lbl.offset_right = -18
			key_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			key_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(key_lbl)
		btn.pressed.connect(func() -> void: _pick(aid, kcode))
		_list.add_child(btn)
		_buttons[aid] = btn
	var foot := Label.new()
	foot.text = "Tab or Esc to resume"
	foot.theme_type_variation = "Small"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(HSeparator.new())
	box.add_child(foot)
	UiMotion.lean_buttons(_root)


## Tab belongs to the menu, not to focus: a focused button would take it
## as "next button" before the session saw it, and the next Enter would
## press whatever it landed on (Restart, found by the monkey).
func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if showing and k != null and k.pressed and not k.echo and k.keycode == KEY_TAB:
		close()
		if get_viewport() != null:
			get_viewport().set_input_as_handled()


func open(can_restart := true) -> void:
	showing = true
	visible = true
	if _buttons.has("restart"):
		_buttons["restart"].visible = can_restart
	if _buttons.has("resume"):
		_buttons["resume"].grab_focus()
	UiMotion.enter(_root)


func close() -> void:
	showing = false
	visible = false


func toggle(can_restart := true) -> bool:
	if showing:
		close()
	else:
		open(can_restart)
	return showing


## Tab opens and closes it; Esc closes it, and opens it when `esc_opens`.
## While it shows it takes every key: an item's key picks that item.
func handle_key(code: Key, esc_opens := false, can_restart := true) -> bool:
	if code == KEY_TAB:
		toggle(can_restart)
		return true
	if showing and code == KEY_ESCAPE:
		close()
		return true
	if not showing and esc_opens and code == KEY_ESCAPE:
		open(can_restart)
		return true
	if not showing:
		return false
	for it in ITEMS:
		var kcode: Key = it["key"]
		var aid: String = it["id"]
		if kcode == code and code != KEY_NONE and (aid != "restart" or can_restart):
			_pick(aid, kcode)
			break
	return true


## Moves to the two dogs row: a second player's pad opened the menu.
func offer_coop() -> void:
	if _buttons.has("coop"):
		_buttons["coop"].grab_focus()


func set_coop(active: bool) -> void:
	if _buttons.has("coop"):
		_buttons["coop"].text = COOP_ON if active else COOP_OFF


func _pick(action_id: String, kcode: Key) -> void:
	close()
	if action_id == "walks":
		walks_picked.emit()
	elif action_id == "coop":
		coop_toggled.emit()
	elif action_id == "dogs":
		dogs_picked.emit()
	elif action_id == "human":
		human_picked.emit()
	elif action_id == "settings":
		settings_picked.emit()
	elif action_id != "resume":
		key_picked.emit(kcode)
