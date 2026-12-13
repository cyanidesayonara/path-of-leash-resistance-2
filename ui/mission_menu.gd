class_name MissionMenu
extends CanvasLayer
## Minimal Gracia walk switcher (backlog 34): press M to pick any of the slice's
## missions or Free Walk (no goals, full five-plaza loop). Pure ui/ layer: emits
## selected(mission_path) with "" for Free Walk, never imports app/.

signal selected(mission_path: String)

const WALKS: Array[Dictionary] = [
	{
		"key": "1",
		"title": "The First Walk",
		"sub": "Seven lessons across Vila and Sol",
		"path": "res://data/missions/first_walk.json",
	},
	{
		"key": "2",
		"title": "El Barri",
		"sub": "Petanca boule in Virreina -> Diamant",
		"path": "res://data/missions/el_barri.json",
	},
	{
		"key": "3",
		"title": "La Volta de Gracia",
		"sub": "Full five-plaza loop with traffic & crowd",
		"path": "res://data/missions/volta_de_gracia.json",
	},
	{
		"key": "4",
		"title": "Festa de Gracia",
		"sub": "El Gegant & overhead garlands in Vila",
		"path": "res://data/missions/festa_de_gracia.json",
	},
	{
		"key": "5",
		"title": "Free Walk (Gracia)",
		"sub": "Roam all five plazas with no goals",
		"path": "",
	},
]

var _panel: PanelContainer


func _init() -> void:
	visible = false


func _ready() -> void:
	layer = 20
	visible = false
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(420, 0)
	center.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_panel.add_child(box)
	var head := Label.new()
	head.text = "GRACIA WALKS  (1-5 to pick, M or Esc to close)"
	box.add_child(head)
	for w in WALKS:
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "[%s] %s — %s" % [w["key"], w["title"], w["sub"]]
		var target: String = w["path"]
		btn.pressed.connect(func() -> void: _pick(target))
		box.add_child(btn)


func toggle() -> void:
	visible = not visible


## Handles 1-5 and Esc while the menu is visible. Returns true if consumed.
func handle_key(keycode: Key) -> bool:
	if not visible:
		return false
	if keycode == KEY_ESCAPE:
		visible = false
		return true
	var idx := int(keycode) - int(KEY_1)
	if idx >= 0 and idx < WALKS.size():
		var target: String = WALKS[idx]["path"]
		_pick(target)
		return true
	return false


func _pick(mission_path: String) -> void:
	visible = false
	selected.emit(mission_path)
