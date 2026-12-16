class_name LlistaToast
extends CanvasLayer
## A Llista item met, on screen for a moment (docs/specs/llista.md): "Llista:
## Reach Placa del Sol", or "Found: ..." for a hidden find. Keeps the labels
## met in this walk for the results card. Text until ART_DIRECTION.md's look.

const NODE := "LlistaToast"
const SHOW := 2.6  # s
## Below the place banner, at the top centre of the whole window (in split
## screen too: an item is the pair's together).
const TOP := 112
## Long labels wrap rather than reach the mission card at the top left.
const MAX_WIDTH := 560.0
const FONT_SIZE := 20
const COLOR := Color("#ffe08a")
const BACKGROUND := Color(0.08, 0.08, 0.1, 0.78)

## Labels met in this walk, in order.
var met: Array[String] = []
var _queue: Array[String] = []
var _left := 0.0
var _panel: PanelContainer
var _label: Label


func _ready() -> void:
	layer = 6
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.set_content_margin_all(10)
	style.set_corner_radius_all(6)
	_panel.add_theme_stylebox_override("panel", style)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_label.add_theme_color_override("font_color", COLOR)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(_label)
	_panel.visible = false
	add_child(_panel)


func met_item(label: String, hidden: bool) -> void:
	met.append(label)
	_queue.append(line(label, hidden))


static func line(label: String, hidden: bool) -> String:
	return "%s %s" % ["Found:" if hidden else "Llista:", label]


func _process(delta: float) -> void:
	if _panel == null:
		return
	_left -= delta
	if _left <= 0.0:
		if _queue.is_empty():
			_panel.visible = false
			return
		_label.text = _queue.pop_front()
		var one_line := _label.get_theme_font("font").get_string_size(
			_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE
		)
		_label.custom_minimum_size.x = minf(one_line.x + 2.0, MAX_WIDTH)
		_panel.reset_size()
		_left = SHOW
	_panel.visible = true
	var view := get_viewport().get_visible_rect().size
	_panel.position = Vector2((view.x - _panel.size.x) * 0.5, TOP)
