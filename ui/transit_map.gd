class_name TransitMap
extends CanvasLayer
## Barcelona Metro transit diagram world map (docs/WORLD_MAP.md Principle 6):
## press T to open our own Barcelona transit map with real line colors (L1 red,
## L3 green, L4 yellow, L5 blue, FGC orange), Vila de Gracia highlighted as the
## unlocked barri, and clickable buttons to launch any Gracia walk. Pure ui/.

signal walk_selected(mission_path: String)

const LINE_COLORS: Dictionary[String, Color] = {
	"L3": Color("#2fa84f"),
	"L4": Color("#f5c231"),
	"L5": Color("#2a74c9"),
	"L1": Color("#df3638"),
	"FGC": Color("#e87a24"),
}

const STATIONS: Array[Dictionary] = [
	{"id": "tibidabo", "name": "Tibidabo", "pt": Vector2(0.16, 0.14), "line": "FGC", "open": false},
	{"id": "sarria", "name": "Sarria", "pt": Vector2(0.24, 0.30), "line": "FGC", "open": false},
	{
		"id": "park_guell",
		"name": "Park Guell",
		"pt": Vector2(0.42, 0.22),
		"line": "L3",
		"open": false
	},
	{
		"id": "gracia",
		"name": "Vila de Gracia",
		"pt": Vector2(0.46, 0.42),
		"line": "L3",
		"open": true
	},
	{
		"id": "sagrada",
		"name": "Sagrada Familia",
		"pt": Vector2(0.68, 0.38),
		"line": "L5",
		"open": false
	},
	{"id": "horta", "name": "Horta", "pt": Vector2(0.76, 0.18), "line": "L5", "open": false},
	{"id": "eixample", "name": "Eixample", "pt": Vector2(0.46, 0.58), "line": "L3", "open": false},
	{"id": "gotic", "name": "Gotic / Born", "pt": Vector2(0.54, 0.72), "line": "L3", "open": false},
	{"id": "raval", "name": "Raval", "pt": Vector2(0.38, 0.72), "line": "L3", "open": false},
	{"id": "montjuic", "name": "Montjuic", "pt": Vector2(0.24, 0.84), "line": "L3", "open": false},
	{
		"id": "barceloneta",
		"name": "Barceloneta",
		"pt": Vector2(0.72, 0.80),
		"line": "L4",
		"open": false
	},
	{"id": "poblenou", "name": "Poblenou", "pt": Vector2(0.86, 0.62), "line": "L4", "open": false},
]

const ROUTES: Array[Dictionary] = [
	{"line": "FGC", "stops": ["tibidabo", "sarria", "gracia", "eixample"]},
	{"line": "L3", "stops": ["park_guell", "gracia", "eixample", "raval", "montjuic"]},
	{"line": "L5", "stops": ["horta", "sagrada", "eixample"]},
	{"line": "L4", "stops": ["gracia", "sagrada", "poblenou", "barceloneta", "gotic"]},
	{"line": "L1", "stops": ["raval", "gotic", "poblenou"]},
]


class _Diagram:
	extends Control

	func _draw() -> void:
		var s := size
		draw_rect(Rect2(Vector2.ZERO, s), Color("#f6f0e2"))
		var lookup: Dictionary[String, Vector2] = {}
		for st in STATIONS:
			var sid: String = st["id"]
			var pt: Vector2 = st["pt"]
			lookup[sid] = Vector2(pt.x * s.x, pt.y * s.y)
		# Draw metro lines
		for r in ROUTES:
			var lname: String = r["line"]
			var col: Color = LINE_COLORS.get(lname, Color.GRAY)
			var stops: Array = r["stops"]
			for i in range(stops.size() - 1):
				var a_id: String = stops[i]
				var b_id: String = stops[i + 1]
				draw_line(lookup[a_id], lookup[b_id], col, 5.0, true)
		# Draw station dots and labels
		var font := ThemeDB.fallback_font
		for st in STATIONS:
			var sid: String = st["id"]
			var pos := lookup[sid]
			var is_open: bool = st["open"]
			var rad := 10.0 if is_open else 6.0
			var ring_col := Color("#ffb020") if is_open else Color("#14203d")
			draw_circle(pos, rad + 2.5, ring_col)
			draw_circle(pos, rad - 1.5, Color("#fff8eb") if is_open else Color("#d8d2c5"))
			var text: String = st["name"]
			var fsize := 15 if is_open else 12
			var tcol := Color("#14203d") if is_open else Color("#4a5568")
			draw_string(
				font, pos + Vector2(12.0, 5.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, tcol
			)


var _head: Label
var _earned := 0
var _possible := 12


func _init() -> void:
	visible = false


func _ready() -> void:
	layer = 22
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 440)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.13, 0.24, 0.94)
	sb.border_color = Color("#ffb020")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	panel.add_child(root)
	_head = Label.new()
	_head.add_theme_color_override("font_color", Color("#fff8eb"))
	root.add_child(_head)
	_refresh_head()
	var diagram := _Diagram.new()
	diagram.custom_minimum_size = Vector2(640, 320)
	root.add_child(diagram)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	root.add_child(row)
	for w in MissionMenu.WALKS:
		var btn := Button.new()
		btn.text = w["title"]
		var target: String = w["path"]
		btn.pressed.connect(func() -> void: _pick(target))
		row.add_child(btn)


func toggle() -> bool:
	visible = not visible
	return visible


func set_stars(earned: int, possible := 12) -> void:
	_earned = earned
	_possible = possible
	_refresh_head()


func _refresh_head() -> void:
	if _head != null:
		_head.text = (
			"BARCELONA TRANSIT MAP  --  T-Passeig: %d/%d stars  (T or Esc to close)"
			% [_earned, _possible]
		)


func handle_key(keycode: Key) -> bool:
	if not visible:
		return false
	if keycode == KEY_ESCAPE:
		visible = false
		return true
	return false


func _pick(mission_path: String) -> void:
	visible = false
	walk_selected.emit(mission_path)
