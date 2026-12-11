class_name LookLine
extends CanvasLayer
## Developer text, never in a release: what the look is switched to (Look,
## backlog 20), in the bottom-left corner for a few seconds after each
## switch, so a look test can name what it saw. Not translated.

const MARGIN := 16
const FONT_SIZE := 18
const SHOW_TIME := 4.0  # s
const BACKGROUND := Color(0.08, 0.08, 0.1, 0.82)

var _panel: PanelContainer
var _label: Label
var _left := 0.0


func _ready() -> void:
	_panel = PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = BACKGROUND
	box.set_content_margin_all(10)
	box.set_corner_radius_all(6)
	_panel.add_theme_stylebox_override("panel", box)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_panel.add_child(_label)
	_panel.visible = false
	add_child(_panel)


func show_line(text: String) -> void:
	if _label == null:
		return
	_label.text = text + "    (V zoom out, L lens, G light, O outline)"
	_panel.reset_size()
	var screen := get_viewport().get_visible_rect().size
	_panel.position = Vector2(MARGIN, screen.y - _panel.size.y - MARGIN)
	_panel.visible = true
	_left = SHOW_TIME


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			_panel.visible = false
