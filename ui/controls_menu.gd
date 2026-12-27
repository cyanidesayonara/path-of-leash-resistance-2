class_name ControlsMenu
extends CanvasLayer
## Keys and buttons (docs/specs/controls.md), opened from the settings: a row
## for each thing the dog does, with its key and its pad button. Press one,
## then the new one. Pure ui/: it says what was pressed, the app decides.

signal key_chosen(action: String, physical: Key, code: Key)
signal pad_chosen(action: String, button: JoyButton)
signal reset_picked
signal closed

const LABELS: Dictionary[String, String] = {
	"move_up": "Walk away from you",
	"move_down": "Walk toward you",
	"move_left": "Walk left",
	"move_right": "Walk right",
	"sprint": "Run",
	"plant": "Plant your paws",
	"sniff": "Sniff",
	"mark": "Mark",
	"dig": "Dig",
	"look": "Look at something",
}
const ASK := "Press one"
const HOW := "Pick one, then press what you want there."
const HAS_A_JOB := "That one has a job already."
const CELL := Vector2(150, 36)

var showing := false
var _root: Control
## The key and the pad button of each action, "" for what has none.
var _cells: Dictionary[String, Button] = {}
var _said: Label
var _done: Button
var _waiting := ""


func _init() -> void:
	visible = false


func _ready() -> void:
	build()


func build() -> void:
	if _root != null:
		return
	layer = 27
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiFit.wrap(self, _root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(UiTheme.NAVY_DEEP, 0.55)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	box.add_child(_label("CONTROLS", "Kicker"))
	box.add_child(_label("Keys and buttons", "Heading"))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 4)
	box.add_child(grid)
	for head: String in ["", "Keyboard", "Pad"]:
		var h := _label(head, "Small")
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		grid.add_child(h)
	for action in LABELS:
		var name_label := _label(LABELS[action], "Body")
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(name_label)
		grid.add_child(_cell("key/" + action))
		if action.begins_with("move"):
			var stick := _label("Left stick", "Muted")
			stick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			grid.add_child(stick)
		else:
			grid.add_child(_cell("pad/" + action))
	box.add_child(HSeparator.new())
	_said = _label(HOW, "Small")
	box.add_child(_said)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_theme_constant_override("separation", 10)
	box.add_child(foot)
	var back_to := Button.new()
	back_to.text = "Back to defaults"
	back_to.pressed.connect(func() -> void: reset_picked.emit())
	foot.add_child(back_to)
	_done = Button.new()
	_done.text = "Done"
	_done.custom_minimum_size = Vector2(140, 0)
	_done.pressed.connect(close)
	foot.add_child(_done)
	UiMotion.lean_buttons(_root)


## What is on each: {"key/sprint": "Shift", "pad/sprint": "RB", ...}.
func set_names(names: Dictionary[String, String]) -> void:
	_waiting = ""
	for id in _cells:
		_cells[id].text = names.get(id, "")
	_said.text = HOW


## The one just pressed was refused.
func refuse() -> void:
	_said.text = HAS_A_JOB


func open() -> void:
	showing = true
	visible = true
	_waiting = ""
	_said.text = HOW
	if is_inside_tree():
		_cells["key/move_up"].grab_focus()
	UiMotion.enter(_root)


func close() -> void:
	if not showing:
		return
	showing = false
	visible = false
	closed.emit()


## Esc closes it; while it shows it takes every key.
func handle_key(code: Key) -> bool:
	if not showing:
		return false
	if code == KEY_ESCAPE:
		close()
	return true


## The button for "key/sprint" or "pad/sprint", for tests and tools.
func cell(id: String) -> Button:
	return _cells.get(id)


## The next press is the answer, before any button or menu sees it. One from
## the other device, or Esc or Start, leaves things as they were.
func _input(event: InputEvent) -> void:
	if not showing or _waiting == "":
		return
	var k := event as InputEventKey
	var b := event as InputEventJoypadButton
	if (k == null or not k.pressed or k.echo) and (b == null or not b.pressed):
		return
	if get_viewport() != null:
		get_viewport().set_input_as_handled()
	var id := _waiting
	var action := id.get_slice("/", 1)
	_waiting = ""
	_cells[id].text = str(_cells[id].get_meta("was"))
	if k != null and id.begins_with("key/") and k.keycode != KEY_ESCAPE:
		key_chosen.emit(action, k.physical_keycode, k.keycode)
	elif b != null and id.begins_with("pad/") and b.button_index != JOY_BUTTON_START:
		pad_chosen.emit(action, b.button_index)


func _ask(id: String) -> void:
	if _waiting != "":
		_cells[_waiting].text = str(_cells[_waiting].get_meta("was"))
	_waiting = id
	_cells[id].set_meta("was", _cells[id].text)
	_cells[id].text = ASK
	_said.text = HOW


func _cell(id: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = CELL
	b.pressed.connect(func() -> void: _ask(id))
	_cells[id] = b
	return b


static func _label(text: String, role: String) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = role
	return l
