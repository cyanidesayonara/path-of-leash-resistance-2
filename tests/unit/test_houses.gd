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
			check(box.position.x > -b.half.x - OVERHANG, "%s keeps off the street west" % b.id)
			check(box.position.z > -b.half.z - OVERHANG, "%s keeps off the street north" % b.id)
			check(box.end.x < b.half.x + OVERHANG, "%s keeps off the street east" % b.id)
			check(box.end.z < b.half.z + OVERHANG, "%s keeps off the street south" % b.id)
			check_near(box.position.y, -b.half.y, 1e-3, "%s stands on the ground" % b.id)
			var all := mesh.get_aabb()
			var out := maxf(all.size.x * 0.5 - b.half.x, all.size.z * 0.5 - b.half.z)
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
	for s in layout.solids:
		if s.kind.id == "building":
			out.append(s)
	return out
