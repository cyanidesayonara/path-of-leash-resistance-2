class_name FeelCardPanel
extends CanvasLayer
## Playtest aid, never in a release: the feel card item being tried and the
## build it runs on, in the top-right corner (HudSpots.CARD; the goals
## list has the top-left) (`--card=<file>`, written by
## tools/play.py). F1 hides and shows it. Developer text, so not translated.

const FONT_SIZE := 18
const BACKGROUND := Color(0.08, 0.08, 0.1, 0.82)

## Read once, the card folds to a line: it covered the human in a small window.
const READ_FOR := 15.0  # s

var _panel: PanelContainer
var _label: Label
var _full := ""
## What it folds to; "" never folds by itself.
var _short := ""
var _read := 0.0  # s
var _folded := false


func show_card(card: String, short := "") -> void:
	_full = card.replace("\r", "") + "\n\nF1 hides this"
	_short = short
	_panel = PanelContainer.new()
	var width := HudSpots.width(HudSpots.CARD)
	_panel.custom_minimum_size = Vector2(width, 0)
	var box := StyleBoxFlat.new()
	box.bg_color = BACKGROUND
	box.set_content_margin_all(12)
	box.set_corner_radius_all(6)
	_panel.add_theme_stylebox_override("panel", box)
	_label = Label.new()
	var label := _label
	label.text = _full
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(width - 24, 0)
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	_panel.add_child(label)
	add_child(_panel)
	_place()


func _process(delta: float) -> void:
	if _panel != null:
		_read += delta
		if _short != "" and not _folded and _read > READ_FOR:
			fold(true)
		_place()


func _place() -> void:
	var screen := (
		get_viewport().get_visible_rect().size if get_viewport() != null else HudSpots.SMALLEST
	)
	var size := Vector2(maxf(_panel.size.x, _panel.custom_minimum_size.x), _panel.size.y)
	_panel.add_to_group(HudSpots.PANELS)
	_panel.position = HudSpots.place(HudSpots.CARD, size, screen)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F1 and _panel != null:
		if _short == "":
			_panel.visible = not _panel.visible
		else:
			fold(not _folded)


## Down to its one line, or open again for another read.
func fold(on: bool) -> void:
	_folded = on
	_read = 0.0
	_label.text = _short if on else _full
	var width := 0.0 if on else HudSpots.width(HudSpots.CARD)
	_label.autowrap_mode = TextServer.AUTOWRAP_OFF if on else TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size.x = maxf(0.0, width - 24.0)
	_panel.custom_minimum_size.x = width
	_panel.reset_size.call_deferred()


## What it says now, for tests.
func shown() -> String:
	return _label.text
