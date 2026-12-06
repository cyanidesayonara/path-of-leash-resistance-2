class_name FeelCardPanel
extends CanvasLayer
## Playtest aid, never in a release: the feel card item being tried and the
## build it runs on, in the top-left corner (`--card=<file>`, written by
## tools/play.py). F1 hides and shows it. Developer text, so not translated.

const MARGIN := 16
const WIDTH := 520
const FONT_SIZE := 18
const BACKGROUND := Color(0.08, 0.08, 0.1, 0.82)

var _panel: PanelContainer


func show_card(text: String) -> void:
	_panel = PanelContainer.new()
	_panel.position = Vector2(MARGIN, MARGIN)
	_panel.custom_minimum_size = Vector2(WIDTH, 0)
	var box := StyleBoxFlat.new()
	box.bg_color = BACKGROUND
	box.set_content_margin_all(12)
	box.set_corner_radius_all(6)
	_panel.add_theme_stylebox_override("panel", box)
	var label := Label.new()
	label.text = text.replace("\r", "") + "\n\nF1 hides this"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(WIDTH - 24, 0)
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	_panel.add_child(label)
	add_child(_panel)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F1 and _panel != null:
		_panel.visible = not _panel.visible
