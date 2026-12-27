class_name CoveShore
extends RefCounted
## Where a beach meets a cove (docs/specs/barri-style.md, The beach): the
## sand rounds its corner and runs on up into the cove, sloping under the water,
## where it used to stop as if cut. The water is pale over it.

const FAN := 9  # steps round the corner
const CORNERS: Array[String] = ["corner_w", "corner_e"]  # med_sea's, the beach's side


## Rounds each sand of `layout` that lies beside its cove; `mesh_of` finds a
## solid's own mesh.
static func add(root: Node3D, layout: Layout, mesh_of: Callable) -> void:
	var cove := layout.solid(Coast.COVE)
	if cove == null:
		return
	var water: MeshInstance3D = mesh_of.call(root, cove)
	var beach: Solid = null
	var open: Array[float] = [-1.0, 1.0]  # sides with no beach of their own yet
	for sand in layout.solids:
		var side := side_of(sand, cove)
		var dry: MeshInstance3D = mesh_of.call(root, sand) if side != 0.0 else null
		if dry == null:
			continue
		beach = sand
		open.erase(-side)
		var at := corner(sand, side, sand.top() - cove.top())
		_round(root, cove, water, at, sand.top(), dry.material_override, sand.id)
	if beach == null:
		return
	# where the cove runs to the edge of the map, the coast beyond is a beach
	for from: float in open:
		var x := cove.center.x + from * cove.half.x
		var b := layout.world_bounds
		if absf(x - (b.position.x if from < 0.0 else b.end.x)) > BeachDressing.TOUCH:
			continue
		var at := corner(beach, -from, beach.top() - cove.top())
		at.x = x
		var sand: MeshInstance3D = mesh_of.call(root, beach)
		_round(root, cove, water, at, beach.top(), sand.material_override, "beyond")


static func _round(
	root: Node3D,
	cove: Solid,
	water: MeshInstance3D,
	at: Vector4,
	top: float,
	mat: Material,
	label: String
) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Round_%s" % label
	mi.mesh = rounded(at, cove.center.z - cove.half.z, top, top - cove.top())
	mi.material_override = mat
	root.add_child(mi)
	mi.set_instance_shader_parameter("shore", Vector4(0.0, 1.0, at.y + at.w, 2.0))
	mi.set_instance_shader_parameter("corner", at)
	water.set_instance_shader_parameter(CORNERS[0 if at.z > 0.0 else 1], at)


## 1 where `cove` lies east of `sand`, -1 west, 0 where they do not touch or
## the sand reaches no further out than the cove's own wall.
static func side_of(sand: Solid, cove: Solid) -> float:
	if not sand.id.begins_with(BeachDressing.SAND):
		return 0.0
	if sand.center.z + sand.half.z < cove.center.z - cove.half.z - BeachDressing.TOUCH:
		return 0.0
	var d := cove.center.x - sand.center.x
	if absf(absf(d) - sand.half.x - cove.half.x) > BeachDressing.TOUCH:
		return 0.0
	return signf(d)


## The corner as shore_round has it (shaders/shoreline.gdshaderinc).
static func corner(sand: Solid, side: float, drop: float) -> Vector4:
	return Vector4(
		sand.center.x + side * sand.half.x,
		sand.center.z + sand.half.z,
		side,
		Coast.shelf_width(drop)
	)


## Sand from the corner `at` round and up the cove's side to `head` (z), as deep
## at every step out as Coast.slope is beside it.
static func rounded(at: Vector4, head: float, top: float, drop: float) -> ArrayMesh:
	var feet := PackedVector2Array()
	var ways := PackedVector2Array()
	for k in FAN + 1:
		var turn := PI * 0.5 * k / FAN
		feet.append(Vector2(at.x, at.y))
		ways.append(Vector2(sin(turn) * at.z, cos(turn)))
	var up := maxf(at.y - head, 0.0)
	var steps := ceili(up / Coast.SHELF_STEP)
	for k in steps:
		feet.append(Vector2(at.x, at.y - up * (k + 1) / steps))
		ways.append(Vector2(at.z, 0.0))
	if at.z < 0.0:
		feet.reverse()
		ways.reverse()
	var wide := at.w + Coast.bay(at.x)
	var flat := Coast.level_sea(drop)
	var rows := 1 if flat else Coast.SHELF_ROWS
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spot := func(i: int, j: int) -> Vector3:
		var f := 1.0 * j if flat else Coast.SHELF_END * j / Coast.SHELF_ROWS / Coast.SHELF
		var p := feet[i] + ways[i] * f * wide
		return Vector3(p.x, top - (0.0 if flat else drop * SwimSea.sunk(f)), p.y)
	for j in rows:
		for i in feet.size() - 1:
			var a: Vector3 = spot.call(i, j)
			var b: Vector3 = spot.call(i + 1, j)
			var c: Vector3 = spot.call(i + 1, j + 1)
			var d: Vector3 = spot.call(i, j + 1)
			var n := (d - a).cross(c - a).normalized()
			for v: Vector3 in [a, b, c, a, c, d]:
				st.set_normal(n)
				st.add_vertex(v)
	return st.commit()
