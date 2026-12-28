class_name TransitMap
extends CanvasLayer
## The metro map (docs/WORLD_MAP.md Principle 6, docs/specs/loop.md): our own
## Barcelona transit diagram with the real line colors. Stations with a
## barri are open, locked or stamped, each with a postcard under the lines
## (Postcard); picking an open one shows its own large, with its walks, and
## a walk emits walk_selected. Fed plain data by the app (set_network,
## set_state); pure ui/, never imports app/.

signal walk_selected(mission_path: String)

const LINE_COLORS: Dictionary[String, Color] = {
	"L2": Color("#8e3f97"),
	"L3": Color("#2fa84f"),
	"L4": Color("#f5c231"),
	"L5": Color("#2a74c9"),
	"L1": Color("#df3638"),
	"R1": Color("#6fb6dc"),
	"R2": Color("#4f9d5b"),
	"R16": Color("#c2557a"),
	"FGC": Color("#e87a24"),
}
const OPEN_RING := Color("#ffb020")
const SAFFRON_RING := Color("#ffb020")
const PAPER := Color("#f6f0e2")
const GRID := Color(0.08, 0.13, 0.24, 0.05)
const STAMP_RED := Color("#c8372d")
const NAVY := Color("#14203d")
const CREAM := Color("#fff8eb")
const LOCKED_FILL := Color("#d8d2c5")
const LOCKED_TEXT := Color("#4a5568")
const PAD := Vector2(40, 30)
## Where a boss sits, from its station: the stamp has the other side.
const BOSS_AT := Vector2(-34, -20)
const LINES := Vector2(902, 412)  # px, the diagram
const CARD_WIDE := 540.0  # px, the picked barri's postcard
const SMALL_WIDE := 142.0  # px, six to a row under the diagram


class _Diagram:
	extends Control

	const LEGEND := 34.0  # px kept for it at the foot

	var map: TransitMap
	var named: Array[Rect2] = []  # where the names went, this frame
	var pulse := 0.0

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			pulse = fmod(pulse + delta, 1.6)
			queue_redraw()

	func _draw() -> void:
		var s := size
		named.clear()
		draw_rect(Rect2(Vector2.ZERO, s), PAPER)
		MapGround.draw(self, s, PAD)
		# a faint grid, as on a printed diagram
		for gx in range(0, int(s.x), 40):
			draw_line(Vector2(gx, 0), Vector2(gx, s.y), GRID, 1.0)
		for gy in range(0, int(s.y), 40):
			draw_line(Vector2(0, gy), Vector2(s.x, gy), GRID, 1.0)
		var at: Dictionary[String, Vector2] = {}
		for st in map.stations:
			at[str(st["id"])] = map.point_of(st, s)
		var segs: Array[PackedVector2Array] = []
		for r in map.routes:
			var col: Color = LINE_COLORS.get(str(r["line"]), Color.GRAY)
			var stops: Array[String] = r["stops"]
			for i in range(stops.size() - 1):
				if at.has(stops[i]) and at.has(stops[i + 1]):
					var p0 := at[stops[i]]
					var p1 := at[stops[i + 1]]
					draw_line(p0, p1, Color(NAVY, 0.15), 11.0, true)
					draw_line(p0, p1, col, 8.0, true)
					draw_circle(p0, 4.0, col)
					draw_circle(p1, 4.0, col)
					segs.append(PackedVector2Array([p0, p1]))
		var font := UiTheme.display(700)
		var small := UiTheme.body(500)
		for st in map.stations:
			var id: String = st["id"]
			var pos := at[id]
			var is_open := map.open_ids.has(id)
			var has_barri := map.walks_at.has(id)
			var rad := 11.0 if is_open else (8.0 if has_barri else 6.0)
			if id == map.selected:
				var k := pulse / 1.6
				draw_arc(
					pos, rad + 8.0 + k * 14.0, 0.0, TAU, 40, Color(SAFFRON_RING, 1.0 - k), 3.0, true
				)
			draw_circle(pos, rad + 3.0, NAVY)
			draw_circle(pos, rad, CREAM if is_open else LOCKED_FILL)
			if is_open:
				draw_circle(pos, rad - 4.5, SAFFRON_RING)
			if map.bosses.has(id):
				_boss(pos + BOSS_AT, map.bosses[id])
			if map.stamped_ids.has(id):
				_stamp(pos + Vector2(rad + 4.0, -rad - 4.0))
			var text := str(st["name"])
			var fsize := 17 if is_open else 14
			var f: Font = font if has_barri else small
			var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
			var off := _label_offset(pos, rad, w, fsize, segs)
			var tcol := NAVY if is_open else LOCKED_TEXT
			draw_string_outline(f, pos + off, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, 6, PAPER)
			draw_string(f, pos + off, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, tcol)
		_legend(small)

	## Where a station's name goes: of eight places round it, the one whose
	## box the fewest lines, badges and names cross, then the one nearest the
	## right.
	func _label_offset(
		pos: Vector2, rad: float, w: float, fsize: int, segs: Array[PackedVector2Array]
	) -> Vector2:
		var h := float(fsize)
		var gap := rad + 8.0
		var cands: Array[Vector2] = [
			Vector2(gap, h * 0.35),
			Vector2(-gap - w, h * 0.35),
			Vector2(-w * 0.5, -gap),
			Vector2(-w * 0.5, gap + h),
			Vector2(gap * 0.8, -gap * 0.6),
			Vector2(gap * 0.8, gap + h * 0.6),
			Vector2(-gap * 0.8 - w, -gap * 0.6),
			Vector2(-gap * 0.8 - w, gap + h * 0.6),
		]
		var best := cands[0]
		var best_hits := 1 << 20
		for c in cands:
			var box := Rect2(pos + c - Vector2(2, h), Vector2(w + 4, h + 5))
			var hits := 0
			for id: String in map.bosses:
				var badge := Rect2(map.badge_at(id, size) - Vector2.ONE * 20.0, Vector2.ONE * 40.0)
				hits += 6 if badge.intersects(box) else 0
			for other in named:
				hits += 6 if other.grow(-3.0).intersects(box) else 0
			if box.end.y > size.y - LEGEND:
				hits += 6
			for sg in segs:
				for k in 13:
					if box.has_point(sg[0].lerp(sg[1], k / 12.0)):
						hits += 1
			if box.position.x < 0.0 or box.end.x > size.x or box.position.y < 0.0:
				hits += 100
			if hits < best_hits:
				best_hits = hits
				best = c
		named.append(Rect2(pos + best - Vector2(2, h), Vector2(w + 4, h + 5)))
		return best

	## A rubber stamp: a red ring, slightly turned, round a star.
	func _stamp(c: Vector2) -> void:
		draw_arc(c, 13.0, 0.0, TAU, 28, Color(STAMP_RED, 0.9), 2.5, true)
		draw_arc(c, 9.5, 0.0, TAU, 24, Color(STAMP_RED, 0.6), 1.0, true)
		UiShapes.draw_star(self, c, 6.5, true, STAMP_RED)

	## A boss by its station: awake, it has a ring that will not keep still;
	## settled, it has its star.
	func _boss(c: Vector2, boss: Dictionary) -> void:
		var stars: int = boss["stars"]
		var up := stars <= 0
		if up:
			var k := fmod(pulse / 1.6 + 0.4, 1.0)
			draw_arc(c, 17.0 + k * 9.0, 0.0, TAU, 32, Color(STAMP_RED, 1.0 - k), 2.5, true)
		draw_circle(c, 18.0, STAMP_RED if up else NAVY)
		draw_circle(c, 15.5, CREAM)
		BossFaces.draw(self, c, str(boss["path"]))
		if not up:
			draw_circle(c + Vector2(13.0, 13.0), 8.0, NAVY)
			UiShapes.draw_star(self, c + Vector2(13.0, 13.0), 5.5, true, OPEN_RING)

	func _legend(f: Font) -> void:
		var x := 18.0
		var y := size.y - 16.0
		for line: String in LINE_COLORS:
			draw_line(Vector2(x, y - 5.0), Vector2(x + 22.0, y - 5.0), LINE_COLORS[line], 6.0, true)
			draw_string(f, Vector2(x + 28.0, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, NAVY)
			x += 32.0 + f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 16.0


## {id, name, pt, line}, as data/network.json has them.
var stations: Array[Dictionary] = []
## {line, stops}.
var routes: Array[Dictionary] = []
var open_ids: Array[String] = []
var stamped_ids: Array[String] = []
## Stations just opened by the walk before: named in the head line.
var fresh_ids: Array[String] = []
var selected := ""
## station id -> {path, title, stars}, the bosses awake (docs/specs/bosses.md).
var bosses: Dictionary[String, Dictionary] = {}
## station id -> [{path, title}], the walks of each barri.
var walks_at: Dictionary[String, Array] = {}
## station id -> {walked, walks, met, items}: walks finished of the
## barri's walks, and its Llista items met of its items.
var counts: Dictionary[String, Dictionary] = {}
var _head: Label
var _panel: PanelContainer
var _walk_label: Label
var _walk_counts: Label
var _diagram: _Diagram
var _station_row: HFlowContainer
var _walk_row: VBoxContainer
var _card_at: CenterContainer
var _earned := 0
var _possible := 12
var _demo := false


func _init() -> void:
	visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_rebuild()


func _ready() -> void:
	layer = 22
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiFit.wrap(self, root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(UiTheme.NAVY_DEEP, 0.5)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(1500, 0)
	center.add_child(_panel)
	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 12)
	_panel.add_child(root_box)
	var top := HBoxContainer.new()
	root_box.add_child(top)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(titles)
	var kick := Label.new()
	kick.text = "T-PASSEIG  ·  BARCELONA"
	kick.theme_type_variation = "Kicker"
	titles.add_child(kick)
	var heading := Label.new()
	heading.text = "Metro map"
	heading.theme_type_variation = "Heading"
	titles.add_child(heading)
	_head = Label.new()
	_head.theme_type_variation = "Muted"
	_head.size_flags_vertical = Control.SIZE_SHRINK_END
	_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(_head)
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 26)
	root_box.add_child(halves)
	halves.add_child(_lines_side())
	halves.add_child(_card_side())
	visibility_changed.connect(
		func() -> void:
			if visible:
				UiMotion.enter(_panel)
	)
	_rebuild()


## The lines, and every barri's postcard under them.
func _lines_side() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	var sheet := PanelContainer.new()
	sheet.theme_type_variation = "Sheet"
	sheet.clip_contents = true
	box.add_child(sheet)
	_diagram = _Diagram.new()
	_diagram.map = self
	_diagram.custom_minimum_size = LINES
	sheet.add_child(_diagram)
	_station_row = _row()
	box.add_child(_station_row)
	return box


## The picked barri: its postcard, how far its walks are, and the walks.
func _card_side() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_at = CenterContainer.new()
	_card_at.custom_minimum_size = Postcard.size_for(CARD_WIDE) + Vector2(10, 14)
	box.add_child(_card_at)
	_walk_label = Label.new()
	_walk_label.theme_type_variation = "Kicker"
	box.add_child(_walk_label)
	_walk_counts = Label.new()
	_walk_counts.theme_type_variation = "Muted"
	_walk_counts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_walk_counts)
	_walk_row = VBoxContainer.new()
	_walk_row.add_theme_constant_override("separation", 2)
	box.add_child(_walk_row)
	return box


static func _row() -> HFlowContainer:
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_BEGIN
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 10)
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


## In the demo the map says what the gray stations are (docs/specs/demo.md).
func set_demo(on: bool) -> void:
	_demo = on
	_refresh_head()


func set_counts(p_counts: Dictionary[String, Dictionary]) -> void:
	counts = p_counts
	_rebuild()


func set_bosses(p_bosses: Dictionary[String, Dictionary]) -> void:
	bosses = p_bosses
	_rebuild()


## Where a station of the network is drawn on a diagram this big.
func point_of(st: Dictionary, on: Vector2) -> Vector2:
	var pt: Vector2 = st["pt"]
	return PAD + pt * (on - PAD * 2.0)


func badge_at(id: String, on: Vector2) -> Vector2:
	for st in stations:
		if st["id"] == id:
			return point_of(st, on) + BOSS_AT
	return Vector2.ZERO


## "awake" or "settled": the word a boss's line in the table ends in.
static func boss_text(stars: int) -> String:
	return "awake" if stars <= 0 else "settled"


## "2 of 4 walks  ·  Goals 9 of 15" for a barri, "" with no counts.
func count_line(id: String) -> String:
	if not counts.has(id):
		return ""
	var c: Dictionary = counts[id]
	var walked: int = c["walked"]
	var walks: int = c["walks"]
	var met: int = c["met"]
	var items: int = c["items"]
	var line := Words.t("%d of %d walks") % [walked, walks]
	if items > 0:
		line += "  ·  " + Words.t("Goals %d of %d") % [met, items]
	var dogs: int = c.get("dogs", 0)
	if dogs > 0:
		line += (
			"  ·  " + (Words.t("a dog to meet") if dogs == 1 else Words.t("%d dogs to meet") % dogs)
		)
	if bosses.has(id):
		var beaten: int = bosses[id]["stars"]
		line += "  ·  " + Words.t("%s %s" % [bosses[id]["title"], boss_text(beaten)])
	return line


## "not walked yet", "1 star", "3 stars".
static func stars_text(stars: int) -> String:
	if stars <= 0:
		return Words.t("not walked yet")
	return Words.t("1 star") if stars == 1 else Words.t("%d stars") % stars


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
	for row: Container in [_station_row, _walk_row]:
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
	var met := 0
	var items := 0
	for c: Dictionary in counts.values():
		var m: int = c["met"]
		var n: int = c["items"]
		met += m
		items += n
	var line := Words.t("%d of %d stars") % [_earned, _possible]
	if items > 0:
		line += "  ·  " + Words.t("Goals %d of %d") % [met, items]
	line += "  ·  " + Words.t("T or Esc to close")
	if _demo:
		line += "\n" + Words.t("This is the demo. The gray stations are in the full game.")
	if not fresh_ids.is_empty():
		var names: Array[String] = []
		for id in fresh_ids:
			names.append(station_label(id))
		line = Words.t("Now open: %s") % ", ".join(names) + "\n" + line
	_head.text = line


func _rebuild() -> void:
	_refresh_head()
	if _station_row == null:
		return
	for row: Container in [_station_row, _walk_row, _card_at]:
		for c in row.get_children():
			row.remove_child(c)
			c.queue_free()
	for st in stations:
		var id: String = st["id"]
		if not walks_at.has(id):
			continue
		var btn := Postcard.make(id, str(st["name"]), SMALL_WIDE)
		btn.stamped = stamped_ids.has(id)
		btn.disabled = not open_ids.has(id)
		btn.toggle_mode = true
		btn.button_pressed = id == selected
		btn.pressed.connect(func() -> void: select_station(id))
		_station_row.add_child(btn)
	if selected != "":
		var card := Postcard.make(selected, station_label(selected), CARD_WIDE, true)
		card.stamped = stamped_ids.has(selected)
		_card_at.add_child(card)
	if _walk_label != null:
		_walk_label.text = Words.t("WALKS FROM %s") % station_label(selected).to_upper()
		_walk_label.visible = selected != ""
		_walk_counts.text = count_line(selected)
	if selected != "" and walks_at.has(selected):
		for w: Variant in walks_at[selected]:
			if typeof(w) != TYPE_DICTIONARY:
				continue
			var walk: Dictionary = w
			var btn := Button.new()
			btn.theme_type_variation = "MenuRow"
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.custom_minimum_size = Vector2(0, 44)
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # the card stays as wide
			btn.text = Words.t(str(walk.get("title", walk.get("path", ""))))
			if walk.has("stars"):
				var got: int = walk["stars"]
				btn.text += "  ·  " + stars_text(got)
			if str(walk.get("day", "")) != "":
				btn.text += "  ·  " + Words.t(str(walk["day"]))
			var target := str(walk.get("path", ""))
			btn.pressed.connect(func() -> void: _pick(target))
			_walk_row.add_child(btn)
		if bosses.has(selected):
			_walk_row.add_child(_boss_button(bosses[selected]))
	if _diagram != null:
		_diagram.queue_redraw()
	if _panel != null:
		UiMotion.lean_buttons(_panel)
	if visible:
		_focus()


func _boss_button(boss: Dictionary) -> Button:
	var btn := Button.new()
	btn.theme_type_variation = "MenuRow"
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(0, 44)
	var stars: int = boss["stars"]
	btn.text = Words.t("%s  ·  %s" % [boss["title"], boss_text(stars)])
	if stars > 0:
		btn.text += "  ·  " + stars_text(stars)
	btn.add_theme_color_override("font_color", UiTheme.SAFFRON)
	btn.pressed.connect(func() -> void: _pick(str(boss["path"])))
	return btn


## Keyboard and pad play: the first walk of the selected station has focus,
## or the station itself when it lists none.
func _focus() -> void:
	if _walk_row == null or not is_inside_tree():
		return
	for row: Container in [_walk_row, _station_row]:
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
