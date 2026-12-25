class_name HumanPicker
extends CanvasLayer
## Choose what your human looks like (docs/specs/your-human.md): the parts
## down the left, the human on the right. It is given the parts and the
## looks, and emits every change; the app keeps the look and puts the stage
## behind. Pure ui/.

## Player `who`'s human now looks like this.
signal changed(look: Dictionary, who: int)
## A part is being chosen: `face` when it is best seen from near.
signal attended(face: bool)
## A new person was asked for, or the usual one.
signal rolled(who: int)
signal reset(who: int)
signal closed

const SCRIM_SHARE := 0.66
const WHO: Array[String] = ["First human", "Second human"]

var showing := false
## Whose human is being chosen: 0, or 1 for the second player's.
var who := 0
var _parts: Array[Dictionary] = []
var _looks: Array[Dictionary] = []
var _root: Control
var _list: VBoxContainer
var _rows: Dictionary[String, LookRow] = {}
var _tabs: HBoxContainer
var _tab: Array[Button] = []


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
	margin.add_theme_constant_override("margin_top", 48)
	margin.add_theme_constant_override("margin_bottom", 40)
	_root.add_child(margin)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(500, 0)
	col.add_theme_constant_override("separation", 6)
	margin.add_child(col)
	col.add_child(_label("SOMEBODY HAS TO HOLD THE PHONE", "Kicker"))
	col.add_child(_label("Choose your human", "Heading"))
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 8)
	_tabs.visible = false
	col.add_child(_tabs)
	for i in WHO.size():
		var t := _button(WHO[i], func() -> void: choose_for(i))
		t.toggle_mode = true
		_tabs.add_child(t)
		_tab.append(t)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 2)
	col.add_child(_list)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	col.add_child(gap)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	col.add_child(foot)
	var done := Button.new()
	done.text = "Done"
	done.custom_minimum_size = Vector2(120, 0)
	done.pressed.connect(close)
	foot.add_child(done)
	foot.add_child(_button("Surprise me", func() -> void: rolled.emit(who)))
	foot.add_child(_button("The usual", func() -> void: reset.emit(who)))


## The parts to choose from, top to bottom: {id, label, names or colors, face}.
func set_parts(parts: Array[Dictionary]) -> void:
	build()
	_parts = parts
	for part in parts:
		var id: String = part["id"]
		var line := LookRow.new(str(part["label"]))
		var names: Array = part.get("names", [])
		line.names.assign(names)
		var colors: Array = part.get("colors", [])
		line.colors.assign(colors)
		var face: bool = part["face"]
		line.focus_entered.connect(func() -> void: attended.emit(face))
		line.chosen.connect(func(index: int) -> void: _choose(id, index))
		_list.add_child(line)
		_rows[id] = line
	UiMotion.lean_buttons(_root)


## Opens on the first player's human; with two looks, a tab says whose.
func open(looks: Array[Dictionary]) -> void:
	build()
	showing = true
	visible = true
	_looks.assign(looks)
	_tabs.visible = looks.size() > 1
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


func choose_for(p_who: int) -> void:
	who = clampi(p_who, 0, _looks.size() - 1)
	for i in _tab.size():
		_tab[i].button_pressed = i == who
	show_look(_looks[who])
	if is_inside_tree() and not _parts.is_empty():
		_rows[str(_parts[0]["id"])].grab_focus()


## Shows a look the player did not pick part by part.
func show_look(look: Dictionary) -> void:
	_looks[who] = look.duplicate()
	for id in _rows:
		var index: int = look[id]
		_rows[id].show_choice(index)
	changed.emit(_looks[who], who)


func row(id: String) -> LookRow:
	return _rows.get(id)


func _choose(id: String, index: int) -> void:
	_looks[who][id] = index
	changed.emit(_looks[who], who)


static func _button(text: String, does: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = "GhostButton"
	b.pressed.connect(does)
	return b


static func _label(text: String, role: String) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = role
	return l
