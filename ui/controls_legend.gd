class_name ControlsLegend
extends CanvasLayer
## Subtle bottom-right controls legend pill (H toggles visibility) so a new
## player sitting down at the Gracia slice knows every move at a glance.
## Pure ui/ layer: never imports app/.

const TEXT := (
	"WASD Move  Shift Sprint  Space Plant  |  E Sniff  Q Mark  F Dig  |  "
	+ "Wheel or - = Zoom  Right-drag or Z X Turn  |  "
	+ "V Overview  T Map  K Light  C Cam  N Audio  H Hide"
)

var _panel: PanelContainer


func _ready() -> void:
	layer = 12
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	margin.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.13, 0.24, 0.72)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(6)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	_panel.add_theme_stylebox_override("panel", sb)
	margin.add_child(_panel)
	var lbl := Label.new()
	lbl.text = TEXT
	lbl.add_theme_color_override("font_color", Color("#f5ead6"))
	lbl.add_theme_font_size_override("font_size", 13)
	_panel.add_child(lbl)


func toggle() -> bool:
	visible = not visible
	return visible
