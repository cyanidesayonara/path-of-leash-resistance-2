class_name PauseMenu
extends CanvasLayer
## In-game Pause Menu for standalone play (Esc in live play, Tab anywhere).
## Freezes the walk while open and gives one-click access to Restart, Walks,
## Metro Map, Photo Mode, Controls, Audio/Sun/Rain toggles, and Quit. Pure ui/.

signal key_picked(code: Key)
## Switch Walk has no key: M is the playtest's flag key (backlog T12).
signal walks_picked

const NAVY := Color(0.08, 0.13, 0.24, 0.94)
const SAFFRON := Color("#ffb020")
const CREAM := Color("#fff1d6")
const ITEMS: Array[Dictionary] = [
	{"id": "resume", "label": "Resume Walk", "key": KEY_ESCAPE},
	{"id": "restart", "label": "Restart Walk (R)", "key": KEY_R},
	{"id": "walks", "label": "Switch Walk", "key": KEY_NONE},
	{"id": "map", "label": "Barcelona Metro Map (T)", "key": KEY_T},
	{"id": "photo", "label": "Diorama Photo Mode (P)", "key": KEY_P},
	{"id": "controls", "label": "Controls Legend (H)", "key": KEY_H},
	{"id": "sun", "label": "Swing Sun: Day / Golden Hour (K)", "key": KEY_K},
	{"id": "rain", "label": "Toggle Rain Shower (J)", "key": KEY_J},
	{"id": "mute", "label": "Mute / Unmute Audio (N)", "key": KEY_N},
	{"id": "quit", "label": "Quit", "key": KEY_NONE},
]

var showing := false
var _buttons: Dictionary[String, Button] = {}


func _init() -> void:
	visible = false


func _ready() -> void:
	layer = 24
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = NAVY
	sb.border_color = SAFFRON
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var head := Label.new()
	head.text = "PAUSED  (Tab or Esc to resume)"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 18)
	head.add_theme_color_override("font_color", CREAM)
	box.add_child(head)
	box.add_child(HSeparator.new())
	for it in ITEMS:
		var aid: String = it["id"]
		var kcode: Key = it["key"]
		var btn := Button.new()
		btn.text = it["label"]
		btn.custom_minimum_size = Vector2(0, 34)
		btn.pressed.connect(func() -> void: _pick(aid, kcode))
		box.add_child(btn)
		_buttons[aid] = btn


func open(can_restart := true) -> void:
	showing = true
	visible = true
	if _buttons.has("restart"):
		_buttons["restart"].visible = can_restart
	if _buttons.has("resume"):
		_buttons["resume"].grab_focus()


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


func _pick(action_id: String, kcode: Key) -> void:
	close()
	if action_id == "walks":
		walks_picked.emit()
	elif action_id != "resume":
		key_picked.emit(kcode)
