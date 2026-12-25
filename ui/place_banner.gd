class_name PlaceBanner
extends CanvasLayer
## The name of the plaza or street the dog is in, top center, on the pale
## stone plaque Barcelona hangs on its street corners. It drops into place
## when the name changes. Pure ui/ layer: never imports app/.

const DROP := 0.3  # s

var _label: Label
var _panel: PanelContainer
var _current := ""


func _ready() -> void:
	layer = 10
	_panel = PanelContainer.new()
	var stone := UiTheme.panel_box(UiTheme.STONE, UiTheme.NAVY, 5)
	stone.set_border_width_all(2)
	stone.shadow_size = 10
	stone.shadow_offset = Vector2(0, 3)
	stone.set_content_margin_all(4)
	stone.content_margin_left = 18
	stone.content_margin_right = 18
	stone.content_margin_bottom = 6
	_panel.add_theme_stylebox_override("panel", stone)
	_panel.visible = false
	HudSpots.pin(_panel, HudSpots.PLACE)
	add_child(_panel)
	_label = HudKit.label("Subhead")
	_label.add_theme_color_override("font_color", UiTheme.NAVY)
	_panel.add_child(_label)


func set_place(place_name: String) -> void:
	if place_name == _current:
		return
	_current = place_name
	if _panel == null or _label == null:
		return
	_panel.visible = place_name != ""
	_label.text = place_name
	if not _panel.visible or not is_inside_tree():
		return
	_panel.scale.y = 0.0
	var tw := _panel.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_panel, "scale:y", 1.0, DROP)
