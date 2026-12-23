class_name FeelCardPanel
extends CanvasLayer
## Playtest aid, never in a release: the feel card item being tried and the
## build it runs on, in the top-right corner (HudSpots.CARD; the goals
## list has the top-left) (`--card=<file>`, written by
## tools/play.py). F1 hides and shows it. Developer text, so not translated.

const FONT_SIZE := 18
const BACKGROUND := Color(0.08, 0.08, 0.1, 0.82)

var _panel: PanelContainer


func show_card(text: String) -> void:
	_panel = PanelContainer.new()
	var width := HudSpots.width(HudSpots.CARD)
	_panel.custom_minimum_size = Vector2(width, 0)
	var box := StyleBoxFlat.new()
	box.bg_color = BACKGROUND
	box.set_content_margin_all(12)
	box.set_corner_radius_all(6)
	_panel.add_theme_stylebox_override("panel", box)
	var label := Label.new()
	label.text = text.replace("\r", "") + "\n\nF1 hides this"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(width - 24, 0)
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	_panel.add_child(label)
	add_child(_panel)
	_place()


func _process(_delta: float) -> void:
	if _panel != null:
		_place()


func _place() -> void:
	var screen := (
		get_viewport().get_visible_rect().size if get_viewport() != null else HudSpots.SMALLEST
	)
	var size := Vector2(maxf(_panel.size.x, _panel.custom_minimum_size.x), _panel.size.y)
	_panel.position = HudSpots.place(HudSpots.CARD, size, screen)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F1 and _panel != null:
		_panel.visible = not _panel.visible
