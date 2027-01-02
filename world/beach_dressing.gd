class_name BeachDressing
extends RefCounted
## What makes the Barceloneta's sand a beach (docs/specs/barri-style.md, The
## beach): the waterline both shaders meet at, towels laid on the sand, and
## boats and buoys moored past the swim line. None of it is a solid: towels
## are flat ground cover, and the rest is out at sea, out of reach.

const AFLOAT := preload("res://world/shaders/afloat.gdshader")
const SAND := "beach_sand"
const SEA := "sea_water"
const BANK := "sc_parc_cami"  # the earth the Besòs runs in
const TOUCH := 0.5  # m, sand and sea slabs this close share a shore
const TOWEL := Vector3(0.95, 0.018, 1.85)
const SOLE := Vector3(0.09, 0.02, 0.25)
const TOWEL_CELL := Vector2(6.5, 5.0)  # m, at most one group of towels in each
const TOWEL_SHARE := 0.42
const TOWEL_KEEP := 5.0  # m of sand left clear by the water, for the surf
const CLEAR := 2.2  # m from a solid on the sand
const ROUTE_CLEAR := 1.6  # m from a walked route
const TOWELS: Array[Color] = [
	Color("#b5574a"), Color("#4f7a86"), Color("#d9b65a"), Color("#6b7d55"), Color("#a86a72")
]
const CREAM := Color("#efe6d2")
const HULLS: Array[Color] = [Color("#e8e2d4"), Color("#2f5f7a"), Color("#a5483a")]
const BUOY := Color("#d8a93a")
const BOAT_WOOD := Color("#a9835a")
const RANGE := 160.0
const VOLLEY := "volley_"
const PAD := Color("#2f5f7a")
const NET := Color("#3a3a38")
const NET_DROP := 1.25  # m of net under its tape
const NET_MESH := 0.16  # m
const OPEN_SEA := Vector2(2400.0, 900.0)  # m, along the shore and out
const OPEN_SEA_DROP := -0.02  # m under the tabletop: just over the slab's foot


## Meets every beach's sand to its sea and dresses it.
static func add(root: Node3D, layout: Layout, coast := false) -> void:
	var cove := layout.solid(Coast.COVE)
	if cove != null:  # it breaks on the wall
		var foot := Vector4(0.0, 1.0, cove.center.z - cove.half.z, 1.0)
		_mesh_of(root, cove).set_instance_shader_parameter("shore", foot)
		CoveShore.add(root, layout, _mesh_of)
	_river_bank(root, layout)
	for sand in layout.solids:
		if not sand.id.begins_with(SAND):
			continue
		for sea in layout.solids:
			if not sea.id.begins_with(SEA) or sea.id == Coast.COVE:
				continue
			var line := shoreline(sand, sea)
			if line.w < 0.5:
				continue
			var drop := sand.top() - sea.top()
			var dry := _mesh_of(root, sand)
			if line.y > 0.5 and dry != null:  # out to the south, as here it always is
				line = Coast.waterline(line, drop)
				var shelf := Coast.shelf(sand, sea, dry.material_override)
				root.add_child(shelf)
				shelf.set_instance_shader_parameter("shore", line)
			for s: Solid in [sand, sea]:
				var mesh := _mesh_of(root, s)
				if mesh != null:
					mesh.set_instance_shader_parameter("shore", line)
			_towels(root, layout, sand, line)
			if coast and root.has_node("OpenSea"):
				continue
			_afloat(root, sea, line, layout.sea)
			var level := NAN if Coast.level_sea(drop) else sea.top()
			_open_sea(root, layout, line, level)


## Where one can go into a river, its bank runs down under the water (SwimSea.bed).
static func _river_bank(root: Node3D, layout: Layout) -> void:
	var sea := layout.sea
	var side := layout.solid(BANK)
	if sea == null or side == null:
		return
	var mi := MeshInstance3D.new()
	mi.name = "RiverBank"
	mi.mesh = Coast.slope(
		sea.zones[0], sea.shore, sea.sand, sea.sand - sea.level, sea.shelf, sea.bend
	)
	var earth := _mesh_of(root, side)
	mi.material_override = earth.material_override
	if mi.material_override == null:
		mi.material_override = earth.mesh.surface_get_material(0)
	root.add_child(mi)


## True for a beach's sand and for the sea: no street, so nothing a street
## gathers lies on it.
static func is_shore(s: Solid) -> bool:
	return s.id.begins_with(SAND) or s.id.begins_with(SEA)


## The waterline between two slabs lying square to the world: a unit normal
## out to sea in xz, its distance, and 1; or zero where they do not meet.
static func shoreline(sand: Solid, sea: Solid) -> Vector4:
	var d := Vector2(sea.center.x - sand.center.x, sea.center.z - sand.center.z)
	var reach := Vector2(sand.half.x + sea.half.x, sand.half.z + sea.half.z)
	var n := Vector2.ZERO
	if absf(absf(d.y) - reach.y) < TOUCH and absf(d.x) < reach.x:
		n.y = signf(d.y)
		return Vector4(0.0, n.y, n.y * sand.center.z + sand.half.z, 1.0)
	if absf(absf(d.x) - reach.x) < TOUCH and absf(d.y) < reach.y:
		n.x = signf(d.x)
		return Vector4(n.x, 0.0, n.x * sand.center.x + sand.half.x, 1.0)
	return Vector4.ZERO


static func _mesh_of(root: Node3D, s: Solid) -> MeshInstance3D:
	var node := root.get_node_or_null(NodePath(s.id.validate_node_name()))
	if node == null:
		return null
	for c in node.get_children():
		if c is MeshInstance3D and c.has_meta(GreyboxBuilder.META):
			return c
	return null


## Pairs of towels scattered over the dry sand, clear of props and routes,
## one striped mesh per color.
static func _towels(root: Node3D, layout: Layout, sand: Solid, line: Vector4) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(sand.id.hash())
	var laid: Array[Array] = []
	laid.resize(TOWELS.size())
	var y := sand.top() + TOWEL.y * 0.5
	var nx := floori(sand.half.x * 2.0 / TOWEL_CELL.x)
	var nz := floori(sand.half.z * 2.0 / TOWEL_CELL.y)
	for i in nx:
		for j in nz:
			var skip := rng.randf() > TOWEL_SHARE
			var at := Vector3(
				sand.center.x - sand.half.x + (float(i) + rng.randf_range(0.3, 0.7)) * TOWEL_CELL.x,
				y,
				sand.center.z - sand.half.z + (float(j) + rng.randf_range(0.3, 0.7)) * TOWEL_CELL.y
			)
			var turn := rng.randf_range(-0.35, 0.35)
			var pair := rng.randf() < 0.55
			var pick := rng.randi() % TOWELS.size()
			var room := line.z - (at.x * line.x + at.z * line.y)
			room += Coast.bay(at.x) * line.y  # the water's edge bends
			if skip or room < TOWEL_KEEP or not _clear(layout, at):
				continue
			var rot := Basis(Vector3.UP, turn)
			laid[pick].append(Transform3D(rot, at))
			if pair:
				var other := (pick + 2) % TOWELS.size()
				laid[other].append(Transform3D(rot, at + rot.x * (TOWEL.x + 0.25)))
	var cache: Dictionary[String, Material] = {}
	for c in TOWELS.size():
		if laid[c].is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _towel(cache, c)
		mm.instance_count = laid[c].size()
		for k in laid[c].size():
			var xf: Transform3D = laid[c][k]
			MeshSpots.put(mm, k, xf)
		var mi := MultiMeshInstance3D.new()
		mi.name = "Towels%d" % c
		mi.multimesh = mm
		mi.visibility_range_end = RANGE
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)


## A striped towel, a rolled one for a pillow and a pair of flip-flops.
static func _towel(cache: Dictionary[String, Material], c: int) -> ArrayMesh:
	var t := ToyMesh.new()
	var base := ToyMesh.paint(cache, "towel_%d" % c, TOWELS[c], 0.95)
	var pale := ToyMesh.paint(cache, "towel_pale", CREAM, 0.95)
	var bands := 9
	var step := TOWEL.z / float(bands)
	for k in bands:
		var mat := pale if k in [1, 4, 7] else base
		var z := -TOWEL.z * 0.5 + (float(k) + 0.5) * step
		t.box(mat, Vector3(TOWEL.x, TOWEL.y, step), Vector3(0, 0, z))
	var lie := Basis(Vector3.BACK, PI * 0.5)
	t.cylinder(pale, 0.04, 0.04, 0.5, Vector3(0, 0.04, -TOWEL.z * 0.5 + 0.16), 8, lie)
	var sole := ToyMesh.paint(cache, "sole", BOAT_WOOD.darkened(0.45), 0.9)
	for sx: float in [0.0, 0.13]:
		var at := Vector3(TOWEL.x * 0.5 + 0.12 + sx, 0, TOWEL.z * 0.5 - 0.3 + sx * 0.6)
		t.box(sole, SOLE, at, Basis(Vector3.UP, sx * 2.0))
	return t.mesh()


static func _clear(layout: Layout, at: Vector3) -> bool:
	for s in layout.solids:
		if s.kind.shape == KindRecord.Shape.GROUND:
			continue
		var d := s.center - at
		var out := Vector2(maxf(absf(d.x) - s.half.x, 0.0), maxf(absf(d.z) - s.half.z, 0.0))
		if s.yaw == 0.0 and out.length() < CLEAR:
			return false
	for name: String in layout.route_names():
		var route := layout.route(name)
		for i in range(1, route.size()):
			var flat := Vector3(at.x, route[i].y, at.z)
			var near := Geometry3D.get_closest_point_to_segment(flat, route[i - 1], route[i])
			if near.distance_to(flat) < ROUTE_CLEAR:
				return false
	return true


## Rowing boats and a line of buoys, moored along the shore past the swim
## line.
static func _afloat(root: Node3D, sea: Solid, line: Vector4, swim: SwimSea) -> void:
	var out := Vector3(line.x, 0.0, line.y)
	var along := Vector3(line.y, 0.0, -line.x)
	var wide := absf(along.dot(sea.half))
	var deep := absf(out.dot(sea.half))
	var mid := sea.center + Vector3.UP * sea.half.y
	var boats := maxi(1, floori(wide / 22.0))
	for k in boats:
		var f := (float(k) + 0.5) / float(boats) * 2.0 - 1.0
		var at := mid + along * f * (wide - 8.0) + out * deep * (0.15 + 0.3 * float(k % 3))
		var turn := Basis(Vector3.UP, 0.5 * sin(float(k) * 2.1) + PI * float(k % 2))
		root.add_child(_moored("Boat%d" % k, _boat(HULLS[k % HULLS.size()]), at, turn))
	if swim != null:
		SwimLine.add(root, swim)
		return
	var buoys := floori(wide * 2.0 / 12.0)
	var buoy := _buoy()
	for k in buoys:
		var f := (float(k) + 0.5) / float(buoys) * 2.0 - 1.0
		var at := mid + along * f * wide - out * deep * 0.35
		root.add_child(_moored("Buoy%d" % k, buoy, at, Basis.IDENTITY))


## A post of the beach court, padded where players meet it.
static func dress_post(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var t := ToyMesh.new()
	var pad := ToyMesh.paint(cache, "_volley_pad", PAD, 0.7)
	var tall := s.half.y * 1.3
	t.cylinder(pad, 0.13, 0.13, tall, Vector3.UP * (tall * 0.5 - s.half.y), 12)
	t.ball(pad, s.radius() * 1.1, Vector3.UP * s.half.y)
	var mi := MeshInstance3D.new()
	mi.name = "Pad"
	mi.mesh = t.mesh()
	mi.visibility_range_end = GreyboxBuilder.RANGE_SMALL
	node.add_child(mi)


## The court's net, the solid's one mesh: a pale tape along its top and
## another under NET_DROP of cord. Bodies pass under; leashes do not.
static func net(s: Solid, cache: Dictionary[String, Material]) -> Mesh:
	var t := ToyMesh.new()
	var tape := ToyMesh.paint(cache, "_volley_tape", CREAM, 0.85)
	var cord := ToyMesh.paint(cache, "_volley_net", NET, 0.9)
	var span := s.half.x * 2.0
	var top := s.half.y - 0.035
	for y: float in [top, top - NET_DROP]:
		t.box(tape, Vector3(span, 0.07, 0.05), Vector3(0, y, 0))
	var columns := roundi(span / NET_MESH)
	for k in columns + 1:
		var at := Vector3(-s.half.x + span * float(k) / float(columns), top, 0)
		t.tube(cord, PackedVector3Array([at, at + Vector3.DOWN * NET_DROP]), 0.006, 3)
	var rows := roundi(NET_DROP / NET_MESH)
	for k in range(1, rows):
		var y := top - NET_DROP * float(k) / float(rows)
		var row := PackedVector3Array([Vector3(-s.half.x, y, 0), Vector3(s.half.x, y, 0)])
		t.tube(cord, row, 0.006, 3)
	return t.mesh()


## The sea beyond the tabletop's edge, out to the haze, so a beach looks
## out on water. A backdrop: it lies under the plinth's rim and nothing
## reaches it.
static func _open_sea(root: Node3D, layout: Layout, line: Vector4, level := NAN) -> void:
	var b := GreyboxBuilder.built_over(layout)
	var out := Vector3(line.x, 0.0, line.y)
	var edge := out * Vector3(b.size.x * 0.5, 0.0, b.size.y * 0.5)
	var mid := b.get_center()
	var plane := PlaneMesh.new()
	plane.size = OPEN_SEA if absf(line.y) > 0.5 else Vector2(OPEN_SEA.y, OPEN_SEA.x)
	var mat := ShaderMaterial.new()
	mat.shader = BarcelonaDressing.SEA_SHADER
	var mi := MeshInstance3D.new()
	mi.name = "OpenSea"
	mi.mesh = plane
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = (
		Vector3(mid.x, layout.ground_y - OPEN_SEA_DROP, mid.y) + edge + out * OPEN_SEA.y * 0.5
	)
	if is_nan(level) and absf(line.y) > 0.5:  # from the waterline, past the slab's ends
		var from := line.z - (Coast.LEVEL_SHELF if line.w > 1.5 else 0.0)
		mi.position.z = line.y * from + line.y * OPEN_SEA.y * 0.5
	if not is_nan(level):  # the coast's own sea, from the land's edge out
		var start := line.z - Coast.SHELF
		mi.position = Vector3(mid.x, level - 0.03, start + OPEN_SEA.y * 0.5)
	root.add_child(mi)
	mi.set_instance_shader_parameter("shore", line)


static func _moored(label: String, mesh: Mesh, at: Vector3, rot: Basis) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = mesh
	mi.transform = Transform3D(rot, at)
	mi.visibility_range_end = RANGE * 1.5
	return mi


static func _paint(col: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = AFLOAT
	m.set_shader_parameter("paint", col)
	return m


static func _buoy() -> ArrayMesh:
	var t := ToyMesh.new()
	t.ball(_paint(BUOY), 0.26, Vector3.UP * 0.08, Vector3.ONE, 10)
	t.cylinder(_paint(CREAM), 0.03, 0.03, 0.3, Vector3.UP * 0.42, 6)
	return t.mesh()


## An open wooden boat 4 m long: planked sides swept up to the bow, a
## painted gunwale, thwarts and shipped oars.
static func _boat(hull: Color) -> ArrayMesh:
	var t := ToyMesh.new()
	var side := _paint(hull)
	var inner := _paint(BOAT_WOOD)
	var rail := _paint(CREAM)
	var ribs := 9
	var top_l := PackedVector3Array()
	var top_r := PackedVector3Array()
	var low_l := PackedVector3Array()
	var low_r := PackedVector3Array()
	for i in ribs:
		var f := float(i) / float(ribs - 1)  # stern to bow
		var x := lerpf(-2.0, 2.1, f)
		var w := 0.78 * sqrt(maxf(0.0, 1.0 - pow(maxf(f - 0.25, 0.0) / 0.75, 2.4)))
		w *= lerpf(0.72, 1.0, smoothstep(0.0, 0.3, f))
		var y := 0.42 + 0.28 * pow(f, 2.5)
		top_l.append(Vector3(x, y, -w))
		top_r.append(Vector3(x, y, w))
		low_l.append(Vector3(x * 0.9, -0.12, -w * 0.62))
		low_r.append(Vector3(x * 0.9, -0.12, w * 0.62))
	for i in ribs - 1:
		for pair: Array in [[top_l, low_l, -1.0], [top_r, low_r, 1.0]]:
			var top: PackedVector3Array = pair[0]
			var low: PackedVector3Array = pair[1]
			var z: float = pair[2]
			var n := (top[i + 1] - top[i]).cross(low[i] - top[i]).normalized()
			n *= signf(n.z * z) if n.z != 0.0 else 1.0
			t.sheet(side, [top[i], top[i + 1], low[i + 1], low[i]], n)
			t.sheet(inner, [top[i], top[i + 1], low[i + 1], low[i]], -n)
		var floor_y := Vector3.UP * 0.2
		t.sheet(
			inner,
			[
				low_l[i] + floor_y,
				low_l[i + 1] + floor_y,
				low_r[i + 1] + floor_y,
				low_r[i] + floor_y
			],
			Vector3.UP
		)
	t.sheet(side, [top_l[0], top_r[0], low_r[0], low_l[0]], Vector3.LEFT)
	t.sheet(inner, [top_l[0], top_r[0], low_r[0], low_l[0]], Vector3.RIGHT)
	for edge: PackedVector3Array in [top_l, top_r]:
		t.tube(rail, edge, 0.035)
	for x: float in [-1.35, -0.2, 0.85]:
		t.box(inner, Vector3(0.24, 0.05, 1.3 - 0.15 * absf(x)), Vector3(x, 0.32, 0))
	for z: float in [-0.3, 0.3]:
		t.tube(
			rail, PackedVector3Array([Vector3(-1.7, 0.42, z), Vector3(1.0, 0.48, z * 0.6)]), 0.022
		)
	return t.mesh()
