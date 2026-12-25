class_name DogPicker
extends CanvasLayer
## Choose your dog (docs/specs/dog-picker.md): the nine by name down the
## left, the one under the cursor standing on the right. Shows the dogs it
## is given and emits what is looked at and what is picked; the app keeps
## the choice and puts a 3D stage behind. Pure ui/.

## The dog to show on the stage.
signal looked(id: String)
## The dog dog `who` (0, or 1 in co-op) now is.
signal picked(id: String, who: int)
signal closed

const CHOSEN := "on the leash"
const STRANGER := "Somebody"
const UNMET := "not met yet"
const SCRIM_SHARE := 0.66
const WHO: Array[String] = ["First dog", "Second dog"]

var showing := false
## Whose dog is being chosen: 0, or 1 for the second player's.
var who := 0
var _dogs: Array[Dictionary] = []  # {id, name, breed, line}
var _chosen: Array[String] = ["", ""]
var _looking := ""
var _root: Control
var _list: VBoxContainer
var _rows: Dictionary[String, Button] = {}
var _notes: Dictionary[String, Label] = {}
var _tabs: HBoxContainer
var _tab: Array[Button] = []
var _name: Label
var _breed: Label
var _line: Label
var _does: Label
var _done: Button


func _init() -> void:
	visible = false


func _ready() -> void:
	build()


## Makes the controls; _ready calls it, tests may call it first.
func build() -> void:
	if _root != null:
		return
	layer = 26
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiFit.wrap(self, _root)
	_root.add_child(UiShapes.left_scrim(SCRIM_SHARE))
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	margin.add_theme_constant_override("margin_left", 88)
	margin.add_theme_constant_override("margin_top", 56)
	margin.add_theme_constant_override("margin_bottom", 56)
	_root.add_child(margin)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(470, 0)
	col.add_theme_constant_override("separation", 8)
	margin.add_child(col)
	col.add_child(_label("WHO WALKS THE HUMAN TODAY", "Kicker"))
	col.add_child(_label("Choose your dog", "Heading"))
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 8)
	_tabs.visible = false
	col.add_child(_tabs)
	for i in WHO.size():
		var t := Button.new()
		t.text = WHO[i]
		t.theme_type_variation = "GhostButton"
		t.toggle_mode = true
		t.pressed.connect(func() -> void: choose_for(i))
		_tabs.add_child(t)
		_tab.append(t)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	col.add_child(_list)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	col.add_child(gap)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 18)
	col.add_child(foot)
	_done = Button.new()
	_done.text = "Done"
	_done.custom_minimum_size = Vector2(140, 0)
	_done.pressed.connect(close)
	_done.focus_entered.connect(func() -> void: look_at_dog(_chosen[who]))
	foot.add_child(_done)
	var hint := _label("Enter to pick  ·  Esc to go back", "Small")
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(hint)
	_build_plate()


## The name plate under the dog.
func _build_plate() -> void:
	var plate := VBoxContainer.new()
	plate.anchor_left = 0.5
	plate.anchor_right = 0.94
	plate.anchor_top = 1.0
	plate.anchor_bottom = 1.0
	plate.offset_bottom = -48
	plate.grow_vertical = Control.GROW_DIRECTION_BEGIN
	plate.add_theme_constant_override("separation", 0)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.custom_minimum_size = Vector2(560, 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	box.add_child(col)
	_breed = _label("", "Kicker")
	_name = _label("", "Heading")
	_line = _label("", "Muted")
	_does = _label("", "Accent")
	for l: Label in [_breed, _name, _line, _does]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(l)
	_root.add_child(plate)


## The dogs to choose from, top to bottom: {id, name, breed, line}.
func set_dogs(dogs: Array[Dictionary]) -> void:
	build()
	_dogs = dogs
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_rows.clear()
	_notes.clear()
	for d in dogs:
		var id: String = d["id"]
		var b := Button.new()
		b.text = d["name"]
		b.theme_type_variation = "MenuRow"
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 48)
		b.focus_entered.connect(func() -> void: look_at_dog(id))
		b.mouse_entered.connect(func() -> void: look_at_dog(id))
		b.pressed.connect(func() -> void: pick(id))
		var note := _label("", "Small")
		note.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		note.offset_left = -200
		note.offset_right = -18
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(note)
		_list.add_child(b)
		_rows[id] = b
		_notes[id] = note
	UiMotion.lean_buttons(_root)


## Opens on the dog that is walking. `chosen` holds one dog, or two in
## co-op, where a tab says whose is being picked.
func open(chosen: Array[String]) -> void:
	build()
	showing = true
	visible = true
	for i in mini(chosen.size(), _chosen.size()):
		_chosen[i] = chosen[i]
	_tabs.visible = chosen.size() > 1
	choose_for(0)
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


## Turns to the first or the second player's dog.
func choose_for(p_who: int) -> void:
	who = clampi(p_who, 0, WHO.size() - 1)
	for i in _tab.size():
		_tab[i].button_pressed = i == who
	_mark()
	_looking = ""
	look_at_dog(_chosen[who])
	if _rows.has(_chosen[who]) and is_inside_tree():
		_rows[_chosen[who]].grab_focus()


## Whether the player choosing can take dog `id`: met, or already walking.
func knows(id: String) -> bool:
	if _chosen[who] == id:
		return true
	for d in _dogs:
		if d["id"] == id and d.has("known"):
			var known: Array = d["known"]
			return known[who]
	return true


## Picks a dog; picking the one already on the leash is being done. A
## stranger cannot be picked.
func pick(id: String) -> void:
	if not knows(id):
		look_at_dog(id)
		return
	if _chosen[who] == id:
		close()
		return
	_chosen[who] = id
	_mark()
	look_at_dog(id)
	picked.emit(id, who)


func look_at_dog(id: String) -> void:
	if id == _looking:
		return
	for d in _dogs:
		if d["id"] == id:
			_looking = id
			var known := knows(id)
			_name.text = d["name"] if known else STRANGER
			_breed.text = Words.t(str(d["breed"]) if known else UNMET).to_upper()
			_line.text = d["line"] if known else str(d.get("hint", ""))
			_does.text = d.get("does", "") if known else "Go and say hello."
			looked.emit(id)


## The rows, for tests and tools.
func row(id: String) -> Button:
	return _rows.get(id)


func looking_at() -> String:
	return _looking


func _mark() -> void:
	for d in _dogs:
		var id: String = d["id"]
		var on := _chosen[who] == id
		var known := knows(id)
		_rows[id].text = d["name"] if known else STRANGER
		_rows[id].modulate.a = 1.0 if known else 0.6
		_notes[id].text = CHOSEN if on else (str(d["breed"]) if known else UNMET)
		_notes[id].add_theme_color_override("font_color", UiTheme.SAFFRON if on else UiTheme.MUTED)


static func _label(text: String, role: String) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = role
	return l
