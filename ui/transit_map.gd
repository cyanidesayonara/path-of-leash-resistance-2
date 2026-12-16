class_name TransitMap
extends CanvasLayer
## The metro map (docs/WORLD_MAP.md Principle 6, docs/specs/loop.md): our own
## Barcelona transit diagram with the real line colors. Stations with a
## barri are open, locked or stamped; picking an open one lists its walks,
## and a walk emits walk_selected. Fed plain data by the app (set_network,
## set_state); pure ui/, never imports app/.

signal walk_selected(mission_path: String)

const LINE_COLORS: Dictionary[String, Color] = {
	"L3": Color("#2fa84f"),
	"L4": Color("#f5c231"),
	"L5": Color("#2a74c9"),
	"L1": Color("#df3638"),
	"FGC": Color("#e87a24"),
}
const OPEN_RING := Color("#ffb020")
const STAMP_RED := Color("#c8372d")
const NAVY := Color("#14203d")
const CREAM := Color("#fff8eb")
const LOCKED_FILL := Color("#d8d2c5")
const LOCKED_TEXT := Color("#4a5568")
## The Llista under the walks (docs/specs/llista.md): columns and text size.
const LLISTA_COLUMNS := 3
const LLISTA_FONT := 12
## A column's width: three fill the panel; a longer line ends in "...".
const LLISTA_WIDTH := 226.0


class _Diagram:
	extends Control

	var map: TransitMap

	func _draw() -> void:
		var s := size
		draw_rect(Rect2(Vector2.ZERO, s), Color("#f6f0e2"))
		var at: Dictionary[String, Vector2] = {}
		for st in map.stations:
			var pt: Vector2 = st["pt"]
			at[str(st["id"])] = Vector2(pt.x * s.x, pt.y * s.y)
		for r in map.routes:
			var col: Color = LINE_COLORS.get(str(r["line"]), Color.GRAY)
			var stops: Array[String] = r["stops"]
			for i in range(stops.size() - 1):
				if at.has(stops[i]) and at.has(stops[i + 1]):
					draw_line(at[stops[i]], at[stops[i + 1]], col, 5.0, true)
		var font := ThemeDB.fallback_font
		for st in map.stations:
			var id: String = st["id"]
			var pos := at[id]
			var is_open := map.open_ids.has(id)
			var rad := 10.0 if is_open else 6.0
			draw_circle(pos, rad + 2.5, OPEN_RING if is_open else NAVY)
			draw_circle(pos, rad - 1.5, CREAM if is_open else LOCKED_FILL)
			if map.stamped_ids.has(id):
				draw_arc(pos, rad + 6.0, 0.0, TAU, 24, STAMP_RED, 2.5, true)
			if id == map.selected:
				draw_arc(pos, rad + 10.0, 0.0, TAU, 24, NAVY, 2.0, true)
			var fsize := 15 if is_open else 12
			var tcol := NAVY if is_open else LOCKED_TEXT
			var text := str(st["name"])
			draw_string(
				font, pos + Vector2(12.0, 5.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, tcol
			)


## {id, name, pt, line}, as data/network.json has them.
var stations: Array[Dictionary] = []
## {line, stops}.
var routes: Array[Dictionary] = []
var open_ids: Array[String] = []
var stamped_ids: Array[String] = []
## Stations just opened by the walk before: named in the head line.
var fresh_ids: Array[String] = []
var selected := ""
## station id -> [{path, title}], the walks of each barri.
var walks_at: Dictionary[String, Array] = {}
## station id -> its Llista items, each {label, met, hidden}.
var llista_at: Dictionary[String, Array] = {}
var _head: Label
var _diagram: _Diagram
var _station_row: HFlowContainer
var _walk_row: HFlowContainer
var _llista_head: Label
var _llista_grid: GridContainer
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
	panel.custom_minimum_size = Vector2(760, 470)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.13, 0.24, 0.94)
	sb.border_color = OPEN_RING
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	panel.add_child(root)
	_head = Label.new()
	_head.add_theme_color_override("font_color", CREAM)
	root.add_child(_head)
	_diagram = _Diagram.new()
	_diagram.map = self
	_diagram.custom_minimum_size = Vector2(720, 300)
	root.add_child(_diagram)
	# rows that wrap: seven barris do not fit one line of the panel
	_station_row = _row()
	root.add_child(_station_row)
	_walk_row = _row()
	root.add_child(_walk_row)
	_llista_head = Label.new()
	_llista_head.add_theme_color_override("font_color", OPEN_RING)
	_llista_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_llista_head)
	_llista_grid = GridContainer.new()
	_llista_grid.columns = LLISTA_COLUMNS
	_llista_grid.add_theme_constant_override("h_separation", 12)
	_llista_grid.add_theme_constant_override("v_separation", 0)
	root.add_child(_llista_grid)
	_rebuild()


static func _row() -> HFlowContainer:
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	return row


func set_network(p_stations: Array[Dictionary], p_routes: Array[Dictionary]) -> void:
	stations = p_stations
	routes = p_routes
	_rebuild()


## What is open and stamped, each barri's walks, the station the map opens
## on, and the stations the last walk opened.
func set_state(
	p_open: Array[String],
	p_stamped: Array[String],
	p_walks: Dictionary[String, Array],
	p_selected: String,
	p_fresh: Array[String] = []
) -> void:
	open_ids = p_open
	stamped_ids = p_stamped
	walks_at = p_walks
	fresh_ids = p_fresh
	selected = p_selected if open_ids.has(p_selected) else ""
	if selected == "" and not open_ids.is_empty():
		selected = open_ids[0]
	_rebuild()


func set_llista(p_llista: Dictionary[String, Array]) -> void:
	llista_at = p_llista
	_rebuild_llista()


## "LLISTA 4/15  (finds 1/3)" for a station's items.
static func llista_count(items: Array) -> String:
	var met := 0
	var finds := 0
	var found := 0
	for v: Variant in items:
		var item: Dictionary = v
		var is_met: bool = item["met"]
		met += 1 if is_met else 0
		if item["hidden"]:
			finds += 1
			found += 1 if is_met else 0
	var text := "LLISTA %d/%d" % [met, items.size()]
	if finds > 0:
		text += "  (finds %d/%d)" % [found, finds]
	return text


## One item's line: met or not, a find unmet as "???".
static func llista_line(item: Dictionary) -> String:
	var is_met: bool = item["met"]
	var hidden: bool = item["hidden"]
	var label := "???" if hidden and not is_met else str(item["label"])
	return "%s %s" % ["[x]" if is_met else "[ ]", label]


func _rebuild_llista() -> void:
	if _llista_grid == null:
		return
	for c in _llista_grid.get_children():
		_llista_grid.remove_child(c)
		c.queue_free()
	var items: Array = llista_at.get(selected, [])
	_llista_head.visible = not items.is_empty()
	_llista_head.text = llista_count(items)
	for v: Variant in items:
		var item: Dictionary = v
		var lbl := Label.new()
		lbl.text = llista_line(item)
		lbl.add_theme_font_size_override("font_size", LLISTA_FONT)
		lbl.custom_minimum_size.x = LLISTA_WIDTH
		lbl.clip_text = true
		lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lbl.tooltip_text = lbl.text
		lbl.add_theme_color_override("font_color", CREAM if item["met"] else LOCKED_FILL)
		_llista_grid.add_child(lbl)


func toggle() -> bool:
	visible = not visible
	if visible:
		_focus()
	return visible


func set_stars(earned: int, possible := 12) -> void:
	_earned = earned
	_possible = possible
	_refresh_head()


func handle_key(keycode: Key) -> bool:
	if not visible:
		return false
	if keycode == KEY_ESCAPE:
		visible = false
		return true
	return false


func select_station(id: String) -> void:
	if not open_ids.has(id):
		return
	selected = id
	_rebuild()


## The buttons on the map, for tools that play it: stations, then walks.
func buttons() -> Array[Button]:
	var out: Array[Button] = []
	for row: HFlowContainer in [_station_row, _walk_row]:
		if row == null:
			continue
		for c in row.get_children():
			if c is Button:
				out.append(c as Button)
	return out


func station_label(id: String) -> String:
	for st in stations:
		if st["id"] == id:
			return str(st["name"])
	return id


func _refresh_head() -> void:
	if _head == null:
		return
	var line := (
		"BARCELONA TRANSIT MAP  --  T-Passeig: %d/%d stars  (T or Esc to close)"
		% [_earned, _possible]
	)
	if not fresh_ids.is_empty():
		var names: Array[String] = []
		for id in fresh_ids:
			names.append(station_label(id))
		line += "\nNow open: %s" % ", ".join(names)
	_head.text = line


func _rebuild() -> void:
	_refresh_head()
	if _station_row == null:
		return
	for row: HFlowContainer in [_station_row, _walk_row]:
		for c in row.get_children():
			row.remove_child(c)
			c.queue_free()
	for st in stations:
		var id: String = st["id"]
		if not walks_at.has(id):
			continue
		var btn := Button.new()
		var is_open := open_ids.has(id)
		var mark := " [stamped]" if stamped_ids.has(id) else ("" if is_open else " (locked)")
		btn.text = str(st["name"]) + mark
		btn.disabled = not is_open
		btn.toggle_mode = true
		btn.button_pressed = id == selected
		btn.pressed.connect(func() -> void: select_station(id))
		_station_row.add_child(btn)
	if selected != "" and walks_at.has(selected):
		for w: Variant in walks_at[selected]:
			if typeof(w) != TYPE_DICTIONARY:
				continue
			var walk: Dictionary = w
			var btn := Button.new()
			btn.text = str(walk.get("title", walk.get("path", "")))
			var target := str(walk.get("path", ""))
			btn.pressed.connect(func() -> void: _pick(target))
			_walk_row.add_child(btn)
	_rebuild_llista()
	if _diagram != null:
		_diagram.queue_redraw()
	if visible:
		_focus()


## Keyboard and pad play: the first walk of the selected station has focus,
## or the station itself when it lists none.
func _focus() -> void:
	if _walk_row == null or not is_inside_tree():
		return
	for row: HFlowContainer in [_walk_row, _station_row]:
		for c in row.get_children():
			var b: Button = c
			if not b.disabled and (row == _walk_row or b.button_pressed):
				b.grab_focus()
				return


func _pick(mission_path: String) -> void:
	if not open_ids.has(selected):
		return
	visible = false
	walk_selected.emit(mission_path)
