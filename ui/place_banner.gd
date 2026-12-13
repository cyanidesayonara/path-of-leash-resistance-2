class_name PlaceBanner
extends CanvasLayer
## Top-center Catalan street/plaza plaque showing the current plaza or street
## as the dog walks through the barri. Pure ui/ layer: never imports app/.

var _label: Label
var _panel: PanelContainer
var _current := ""


func _ready() -> void:
	layer = 10
	var top := MarginContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.add_theme_constant_override("margin_top", 10)
	add_child(top)
	var center := CenterContainer.new()
	top.add_child(center)
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.13, 0.24, 0.82)
	sb.border_color = Color("#fff8eb")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(6)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.visible = false
	center.add_child(_panel)
	_label = Label.new()
	_label.add_theme_color_override("font_color", Color("#fff8eb"))
	_panel.add_child(_label)


func set_place(place_name: String) -> void:
	if place_name == _current:
		return
	_current = place_name
	if _panel == null or _label == null:
		return
	_panel.visible = place_name != ""
	_label.text = place_name
