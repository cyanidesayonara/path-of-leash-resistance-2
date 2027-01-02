extends TestCase
## A building is drawn as the row of houses that would stand there
## (docs/specs/barri-style.md, Houses; decision 46: no two barris alike).

const LAYOUTS := [
	"badalona",
	"barceloneta",
	"eixample",
	"gotic",
	"gracia_loop",
	"montjuic",
	"park_guell",
	"sagrada_familia",
	"santa_coloma",
	"sant_adria",
	"sitges",
	"tarragona",
	"tibidabo",
	"collserola",
	"raval",
	"poblenou",
]
## m, what may stand out from a wall: eaves, a coping, an attic's lid.
const OVERHANG := 0.4
const HEAD := 2.0  # m, over which an awning or a sign may reach out
const SHADE := 1.15  # m, how far


func test_every_barri_builds_in_its_own_way() -> void:
	var seen: Dictionary[String, String] = {}
	for id: String in LAYOUTS:
		var style := _style(_layout(id))
		check(style.houses != null, "%s says how it builds" % id)
		if style.houses == null:
			continue
		var h := style.houses
		var way := "%s %.1f %.1f %.1f" % [h.pattern, h.storey, h.plot.x, h.tiled]
		check(not seen.has(way), "%s builds as %s does: %s" % [id, seen.get(way, ""), way])
		seen[way] = id
		check(style.walls.size() <= 12, "%s: the shader holds twelve wall colours" % id)
		check(style.shutters.size() <= 8, "%s: the shader holds eight shutter colours" % id)


func test_rows_fill_their_building() -> void:
	for id: String in LAYOUTS:
		var layout := _layout(id)
		var style := _style(layout)
		for b in _buildings(layout):
			var rows := style.houses.rows(b, style)
			for row in rows:
				_check_row(b, row, style)
			var ring := rows.size() == 4
			check(ring or rows.size() == 1, "%s is a row or a ring" % b.id)
			if ring:
				check_near(rows[0].near, b.center.z - b.half.z, 1e-3, "%s: north" % b.id)
				check_near(rows[1].far, b.center.z + b.half.z, 1e-3, "%s: south" % b.id)
				check_near(rows[2].near, b.center.x - b.half.x, 1e-3, "%s: west" % b.id)
				check_near(rows[3].far, b.center.x + b.half.x, 1e-3, "%s: east" % b.id)
				check(rows[2].lo == rows[0].far, "%s: its corners meet" % b.id)
				check(rows[2].hi > rows[2].lo + 3.0, "%s: room for a courtyard" % b.id)


func _check_row(b: Solid, row: Houses.Row, style: BarriStyle) -> void:
	var homes := row.houses
	check_near(homes[0].lo, row.lo, 1e-3, "%s starts at its end" % b.id)
	check_near(homes[-1].hi, row.hi, 1e-3, "%s stops at its end" % b.id)
	for i in range(1, homes.size()):
		var one := homes[i]
		check_near(one.lo, homes[i - 1].hi, 1e-6, "%s has no gap at %d" % [b.id, i])
		check(one.hi - one.lo > style.houses.plot.x * 0.6, "%s: %d is a house" % [b.id, i])
		var bays := one.lo / style.bay_width
		check_near(bays, roundf(bays), 1e-3, "%s: %d cuts no window" % [b.id, i])
		check(one.wall != homes[i - 1].wall, "%s: %d has a colour of its own" % [b.id, i])


func test_a_landmark_is_one_house() -> void:
	for id: String in LAYOUTS:
		var layout := _layout(id)
		var style := _style(layout)
		for name in style.houses.landmarks:
			var b := layout.solid(name)
			check(b != null, "%s: there is a building %s" % [id, name])
			if b != null:
				var rows := style.houses.rows(b, style)
				check_eq(rows.size(), 1, "%s is no ring" % name)
				check_eq(rows[0].houses.size(), 1, "%s is one thing" % name)


func test_houses_stand_on_their_buildings_ground_plan() -> void:
	for id: String in LAYOUTS:
		var layout := _layout(id)
		var style := _style(layout)
		for b in _buildings(layout):
			var mesh: ArrayMesh = HouseMesh.build(b, style)
			var box := _lowest_of(mesh, -b.half.y + HEAD)
			var bent := Vector2.ZERO if b.bend == null else b.bend.most()
			check(
				box.position.x > -b.half.x - bent.x - OVERHANG,
				"%s keeps off the street west" % b.id
			)
			check(
				box.position.z > -b.half.z - bent.y - OVERHANG,
				"%s keeps off the street north" % b.id
			)
			check(box.end.x < b.half.x + bent.x + OVERHANG, "%s keeps off the street east" % b.id)
			check(box.end.z < b.half.z + bent.y + OVERHANG, "%s keeps off the street south" % b.id)
			check_near(box.position.y, -b.half.y, 1e-3, "%s stands on the ground" % b.id)
			var all := mesh.get_aabb()
			var out := maxf(
				all.size.x * 0.5 - b.half.x - bent.x, all.size.z * 0.5 - b.half.z - bent.y
			)
			check(out < SHADE, "%s shades %.2f m of the street" % [b.id, out])


func test_nothing_is_hidden_behind_a_house_that_is_not_there() -> void:
	var layout := _layout("santa_coloma")
	var style := _style(layout)
	var root := GreyboxBuilder.build(layout)
	for b in _buildings(layout):
		var node := root.get_node(NodePath(b.id))
		for c in node.get_children():
			if not c is OccluderInstance3D:
				continue
			var occ: OccluderInstance3D = c
			var box: BoxOccluder3D = occ.occluder
			var top := b.center.y + occ.position.y + box.size.y * 0.5
			var low := style.houses.lowest(b, style)
			check(top <= low + 1e-3, "%s hides only what its roofs do" % b.id)
	root.free()


## What of a mesh somebody could walk into: its triangles that start under
## `reach`.
func _lowest_of(mesh: ArrayMesh, reach: float) -> AABB:
	var out := AABB()
	var none := true
	for k in mesh.get_surface_count():
		var at := LayoutAudit.corners(mesh.surface_get_arrays(k))
		for i in range(0, at.size() - 2, 3):
			if minf(at[i].y, minf(at[i + 1].y, at[i + 2].y)) >= reach:
				continue
			for j in 3:
				out = AABB(at[i + j], Vector3.ZERO) if none else out.expand(at[i + j])
				none = false
	return out


func _layout(id: String) -> Layout:
	var r := DataReader.new()
	return LayoutFiles.load_layout("res://data/layouts/%s.json" % id, r)


func _style(layout: Layout) -> BarriStyle:
	return BarriStyle.load_id(layout.style, DataReader.new())


func _buildings(layout: Layout) -> Array[Solid]:
	var out: Array[Solid] = []
	for s in layout.drawn():
		if s.kind.id == "building":
			out.append(s)
	return out


## The facade shader picks a shop's name by its trade: eight to each, in the
## order it draws their windows, on a sheet of two columns.
func test_every_trade_has_its_shop_names() -> void:
	var said: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://data/shop_names.json")
	)
	var seen := {}
	for trade: String in ["greengrocer", "books", "bakery", "clothes", "bar", "plants"]:
		var names: Array = said.get(trade, [])
		check_eq(names.size(), 8, "%s has eight names" % trade)
		for one: String in names:
			check(not seen.has(one), "%s is one shop's name" % one)
			seen[one] = true
	check_eq(BarriStyle.SHOP_SIGNS.get_size(), Vector2(768, 1536), "the sheet holds all of them")


## No building ends in a knife edge: its corners are round, and only its own.
func test_a_building_has_round_corners() -> void:
	var layout := _layout("eixample")
	var style := _style(layout)
	for b in _buildings(layout):
		if style.houses.landmarks.has(b.id):
			continue
		var sharp := 0
		for v in LayoutAudit.corners(HouseMesh.build(b, style).surface_get_arrays(0)):
			var in_x := absf(absf(v.x) - b.half.x) < 0.01
			if in_x and absf(absf(v.z) - b.half.z) < 0.01 and v.y < 0.0:
				sharp += 1
		check_eq(sharp, 0, "%s has a sharp corner" % b.id)


## Street art (WallArt): a painted wall is a bare one, the picture lies on it
## and inside it, and a barri without street art has none.
## The shader draws a shop to a bay, so where a front ends inside one it has to
## know how much is left: a name was cut off at the corner (backlog 93).
func test_a_front_says_where_it_ends_inside_a_bay() -> void:
	var layout := _layout("gracia_loop")
	var style := _style(layout)
	var ends := 0
	for b in _buildings(layout):
		if b.bend != null:
			continue
		var a := HouseMesh.build(b, style).surface_get_arrays(0)
		var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nor: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		for k in range(0, at.size(), 3):
			if roundi(uv2[k].y) % 16 != HouseMesh.Part.FRONT:
				continue
			var mark := (uv[k].x - roundf(uv[k].x)) / HouseMesh.LOST
			for v in range(k, k + 3):
				var w := at[v] + b.center
				var along := (w.z if absf(nor[v].x) > 0.5 else w.x) / style.bay_width
				if absf(along - roundf(along)) < 0.003:
					continue
				ends += 1
				var lost := along - floorf(along) if mark > 0.0 else along - ceilf(along)
				if absf(lost - mark) > 0.01:
					check(false, "%s ends %.2f into a bay and says %.2f" % [b.id, lost, mark])
					return
	check(ends > 20, "and some do: %d" % ends)


func test_murals_hang_on_bare_walls() -> void:
	var layout := _layout("gracia_loop")
	var style := _style(layout)
	var none := _style(layout)
	none.street_art = 0.0
	var walls := 0
	for b in _buildings(layout):
		var node := Node3D.new()
		WallArt.add(node, b, none, {})
		check_eq(node.get_child_count(), 0, "%s: none where there is no street art" % b.id)
		WallArt.add(node, b, style, {})
		for row in style.houses.rows(b, style):
			for end: int in [-1, 1]:
				walls += 1 if WallArt.painted(b, style, row, end) else 0
		# headless, a MultiMesh gives no transform back: ask where they go
		var at: Array[Transform3D] = []
		var what: Array[Color] = []
		WallArt.pictures(b, style, at, what)
		check_eq(node.get_child_count(), 0 if at.is_empty() else 1, "%s: drawn if painted" % b.id)
		var room := AABB(-b.half, b.half * 2.0).grow(WallArt.OFF + 0.01)
		room.end.y = 99.0  # a house may stand over its solid
		for i in at.size():
			var spot := at[i] * AABB(Vector3(-0.5, -0.5, 0), Vector3(1, 1, 0))
			check(room.encloses(spot), "%s: picture %d at %s is on the wall" % [b.id, i, spot])
			check(spot.position.y + b.center.y > Houses.foot(b), "%s: over the ground" % b.id)
		node.free()
	check(walls > 5, "Gràcia has %d painted walls" % walls)


## The sheets hold as many pictures as WallArt and the facade shader count on.
func test_the_sheets_of_street_art_are_full() -> void:
	check_eq(WallArt.PIECES.get_size(), Vector2(6 * 384, 6 * 192), "36 small ones")
	check_eq(WallArt.TAGS + WallArt.PIECE_COUNT, 36, "all of them used")
	check_eq(WallArt.MURALS.get_size(), Vector2(5 * 512, 2 * 384), "ten murals")


func test_a_grimy_street_has_more_on_it() -> void:
	var clean := GroundBits.on_street(0.0)
	var grimy := GroundBits.on_street(1.0)
	var all := 0.0
	for bit: GroundBits.Bit in grimy:
		all += grimy[bit]
	check(grimy[GroundBits.Bit.STAIN] > clean[GroundBits.Bit.STAIN] * 2.0, "more stains")
	check(all < 1.0, "and clean places left")
