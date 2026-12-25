class_name ControlsLegend
extends CanvasLayer
## Subtle bottom-right controls legend pill (H toggles visibility) so a new
## player sitting down at the Gràcia slice knows every move at a glance.
## Pure ui/ layer: never imports app/.

const TEXT := (
	"WASD move   ·   Shift run   Space plant   ·   E sniff   Q mark   F dig   ·   "
	+ "Wheel zoom   Right-drag turn   V overview   C camera   "
	+ "L list   Tab pause   H hide"
)

var _panel: PanelContainer


func _ready() -> void:
	layer = 12
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	margin.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)
	_panel = PanelContainer.new()
	var sb := UiTheme.panel_box(UiTheme.NAVY_DEEP, Color(UiTheme.CREAM, 0.08), 99)
	sb.bg_color = Color(UiTheme.NAVY_DEEP, 0.7)
	sb.shadow_size = 0
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 6
	sb.content_margin_bottom = 7
	_panel.add_theme_stylebox_override("panel", sb)
	margin.add_child(_panel)
	var lbl := Label.new()
	lbl.text = TEXT
	lbl.theme_type_variation = "Small"
	lbl.add_theme_color_override("font_color", Color(UiTheme.CREAM, 0.85))
	_panel.add_child(lbl)


func toggle() -> bool:
	visible = not visible
	return visible
