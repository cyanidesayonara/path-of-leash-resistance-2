class_name SettingsMenu
extends CanvasLayer
## Settings (docs/specs/settings.md): sound, picture and game, opened from
## the title and the pause menu. Shows the values it is given and emits
## each change; the app keeps and applies them. Pure ui/.

signal changed(key: String, value: Variant)
## The keys and buttons, and the credits, open over this.
signal controls_picked
signal credits_picked
signal closed

const SCALE_NAMES: Dictionary[float, String] = {
	0.5: "50%  (fastest)",
	0.67: "67%",
	0.75: "75%",
	0.85: "85%",
	1.0: "100%  (sharpest)",
}

var showing := false
var _root: Control
var _sliders: Dictionary[String, HSlider] = {}
var _switches: Dictionary[String, CheckButton] = {}
var _scale: OptionButton
var _scales: Array[float] = []
var _language: OptionButton
var _langs: Array[String] = [""]
var _more: Button
var _back: Button
var _quiet := false


func _init() -> void:
	visible = false


func _ready() -> void:
	build()


## Makes the menu's controls; _ready calls it, tests may call it first.
func build() -> void:
	if _root != null:
		return
	layer = 26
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
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(_label("SETTINGS", "Kicker"))
	box.add_child(_label("How the walk looks and sounds", "Heading"))
	box.add_child(HSeparator.new())
	box.add_child(_label("Sound", "Subhead"))
	_slider(box, "master", "Everything")
	_slider(box, "music", "Music")
	_slider(box, "effects", "Effects and the street")
	box.add_child(HSeparator.new())
	box.add_child(_label("Picture", "Subhead"))
	_switch(box, "fullscreen", "Full screen")
	_switch(box, "vsync", "Vertical sync")
	var row := _row(box, "3D resolution")
	_scale = OptionButton.new()
	_scale.custom_minimum_size = Vector2(220, 0)
	for s: float in SCALE_NAMES:
		_scale.add_item(SCALE_NAMES[s])
		_scales.append(s)
	_scale.item_selected.connect(
		func(i: int) -> void: _emit("render_scale", _scales[clampi(i, 0, _scales.size() - 1)])
	)
	row.add_child(_scale)
	box.add_child(HSeparator.new())
	box.add_child(_label("Game", "Subhead"))
	_switch(box, "show_hints", "Controls legend in play")
	_switch(box, "small_map", "Small map in play")
	_switch(box, "pause_unfocused", "Pause when the window is behind another")
	row = _row(box, "Language")
	_language = OptionButton.new()
	_language.custom_minimum_size = Vector2(220, 0)
	_language.add_item("As the system")
	for lang in Words.LANGS:
		_langs.append(lang)
		_language.add_item(Words.LANGS[lang])
	_language.item_selected.connect(
		func(i: int) -> void: _emit("language", _langs[clampi(i, 0, _langs.size() - 1)])
	)
	row.add_child(_language)
	box.add_child(HSeparator.new())
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(foot)
	foot.add_theme_constant_override("separation", 10)
	_more = _button(foot, "Keys and buttons", controls_picked)
	_button(foot, "Credits", credits_picked)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(gap)
	_back = Button.new()
	_back.text = "Done"
	_back.custom_minimum_size = Vector2(140, 0)
	_back.pressed.connect(close)
	foot.add_child(_back)
	UiMotion.lean_buttons(_root)


## The values to show, as GameSettings.to_dict() gives them.
func set_values(values: Dictionary[String, Variant]) -> void:
	_quiet = true
	for k: String in _sliders:
		var v: Variant = values.get(k, 1.0)
		if typeof(v) == TYPE_FLOAT:
			var f: float = v
			_sliders[k].value = f * 100.0
	for k: String in _switches:
		var v: Variant = values.get(k, false)
		if typeof(v) == TYPE_BOOL:
			var b: bool = v
			_switches[k].button_pressed = b
	var rs: Variant = values.get("render_scale", 1.0)
	if typeof(rs) == TYPE_FLOAT and _scale != null:
		var want: float = rs
		for i in _scales.size():
			if absf(_scales[i] - want) < 0.01:
				_scale.select(i)
	if _language != null:
		_language.select(maxi(0, _langs.find(str(values.get("language", "")))))
	_quiet = false


func open() -> void:
	showing = true
	visible = true
	if not _sliders.is_empty() and is_inside_tree():
		_sliders["master"].grab_focus()
	UiMotion.enter(_root)


func close() -> void:
	if not showing:
		return
	showing = false
	visible = false
	closed.emit()


## Out of sight while a screen it opened is up, and back.
func stand_aside(aside: bool) -> void:
	visible = showing and not aside
	if visible and is_inside_tree():
		_more.grab_focus()


## Esc closes it; while it shows it takes every key.
func handle_key(code: Key) -> bool:
	if not showing:
		return false
	if code == KEY_ESCAPE:
		close()
	return true


## The language picker, for tests and tools.
func language_box() -> OptionButton:
	return _language


## The controls, for tests and tools: slider and switch by key.
func slider(key: String) -> HSlider:
	return _sliders.get(key)


func switch(key: String) -> CheckButton:
	return _switches.get(key)


func _emit(key: String, value: Variant) -> void:
	if not _quiet:
		changed.emit(key, value)


func _slider(box: VBoxContainer, key: String, text: String) -> void:
	var row := _row(box, text)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 100.0
	s.step = 5.0
	s.custom_minimum_size = Vector2(260, 24)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pct := _label("100%", "Muted")
	pct.custom_minimum_size = Vector2(52, 0)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s.value_changed.connect(
		func(v: float) -> void:
			pct.text = "%d%%" % roundi(v)
			_emit(key, v / 100.0)
	)
	row.add_child(s)
	row.add_child(pct)
	_sliders[key] = s


func _switch(box: VBoxContainer, key: String, text: String) -> void:
	var row := _row(box, text)
	var c := CheckButton.new()
	c.toggled.connect(func(on: bool) -> void: _emit(key, on))
	row.add_child(c)
	_switches[key] = c


static func _button(foot: HBoxContainer, text: String, to: Signal) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(func() -> void: to.emit())
	foot.add_child(b)
	return b


static func _row(box: VBoxContainer, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 38)
	var lbl := _label(text, "Body")
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lbl)
	box.add_child(row)
	return row


static func _label(text: String, role: String) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = role
	return l
