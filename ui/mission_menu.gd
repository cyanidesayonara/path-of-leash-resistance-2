class_name MissionMenu
extends CanvasLayer
## Minimal Gracia walk switcher (backlog 34): pick any of the slice's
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
		"title": "Passeig de la Barceloneta",
		"sub": "Metro L4: beach promenade, sand & xiringuito",
		"path": "res://data/missions/barceloneta_walk.json",
	},
	{
		"key": "6",
		"title": "Laberint del Gotic",
		"sub": "Metro L3: Placa Reial courtyard & medieval alleys",
		"path": "res://data/missions/gotic_walk.json",
	},
	{
		"key": "7",
		"title": "La Superilla de l'Eixample",
		"sub": "Metro L3/FGC: chamfered xamfra & Consell de Cent",
		"path": "res://data/missions/eixample_walk.json",
	},
	{
		"key": "8",
		"title": "Volta a la Sagrada Familia",
		"sub": "Metro L5: central monument, twin ponds & crowds",
		"path": "res://data/missions/sagrada_walk.json",
	},
	{
		"key": "9",
		"title": "Terrasses del Park Guell",
		"sub": "Metro L3: Placa de la Natura mosaic terrace & palms",
		"path": "res://data/missions/park_guell_walk.json",
	},
	{
		"key": "0",
		"title": "Jardins de Montjuic",
		"sub": "Metro L3: Castle ridge, Font Magica & botanical gardens",
		"path": "res://data/missions/montjuic_walk.json",
	},
	{
		"key": "F",
		"title": "Free Walk (Gracia)",
		"sub": "Roam all five plazas with no goals",
		"path": "",
	},
]

var _panel: PanelContainer
var _head: Label
var _buttons: Array[Button] = []
var _stars: Dictionary[String, int] = {}
## Walks in barris not yet open on the metro map (docs/specs/loop.md).
var _locked: Array[String] = []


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
	_head = Label.new()
	box.add_child(_head)
	for w in WALKS:
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var target: String = w["path"]
		btn.pressed.connect(func() -> void: _pick(target))
		box.add_child(btn)
		_buttons.append(btn)
	_refresh_labels()


func set_progress(stars_by_walk: Dictionary[String, int]) -> void:
	_stars = stars_by_walk.duplicate()
	_refresh_labels()


func set_locked(paths: Array[String]) -> void:
	_locked = paths.duplicate()
	_refresh_labels()


func is_locked(mission_path: String) -> bool:
	return _locked.has(mission_path)


static func possible_stars() -> int:
	var total := 0
	for w in WALKS:
		var target: String = w["path"]
		if target != "":
			total += 3
	return total


static func star_badge(stars: int) -> String:
	var n := clampi(stars, 0, 3)
	return "[%s%s]" % ["*".repeat(n), "-".repeat(3 - n)]


func _refresh_labels() -> void:
	if _head == null:
		return
	var earned := 0
	var max_total := 0
	for i in WALKS.size():
		var w := WALKS[i]
		var target: String = w["path"]
		var badge := ""
		if target != "":
			var s: int = _stars.get(target, 0)
			earned += s
			max_total += 3
			badge = "  " + star_badge(s)
		if i < _buttons.size():
			var sub_text: String = w["sub"]
			if _locked.has(target):
				sub_text = "locked: open it on the metro map"
			_buttons[i].text = "[%s] %s%s -- %s" % [w["key"], w["title"], badge, sub_text]
			_buttons[i].disabled = _locked.has(target)
	_head.text = "BARCELONA WALKS  (%d/%d stars  |  1-9, 0, F or click)" % [earned, max_total]


func toggle() -> void:
	visible = not visible


## Handles 1-5 and Esc while the menu is visible. Returns true if consumed.
func handle_key(keycode: Key) -> bool:
	if not visible:
		return false
	if keycode == KEY_ESCAPE:
		visible = false
		return true
	if keycode == KEY_F:
		_pick("")
		return true
	var idx := 9 if keycode == KEY_0 else int(keycode) - int(KEY_1)
	if idx >= 0 and idx < WALKS.size():
		var target: String = WALKS[idx]["path"]
		_pick(target)
		return true
	return false


func _pick(mission_path: String) -> void:
	if _locked.has(mission_path):
		return
	visible = false
	selected.emit(mission_path)
