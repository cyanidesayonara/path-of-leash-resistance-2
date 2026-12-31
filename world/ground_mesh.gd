class_name GroundMesh
extends RefCounted
## Draws a layout's streets and squares as what they are paved with
## (docs/specs/barri-style.md, Ground). Where two pieces of ground overlap at
## one height, the one the layout names first is drawn and the other is cut
## away under it, so a street stops at a square instead of flickering
## through it.

## Tops this close are the same height, m.
const PIECE := 0.8  # m of a bending street that is laid straight
const INSIDE := 0.002  # of a piece, in from its ends: past them another bend may begin
const UNDER := 0.5  # m that its paving goes in under the houses
const LEVEL := 0.005
const NOSING := 0.05  # m, the worn pale edge along a step
const NOSE_COLOR := 0.3  # how much paler
const RISER_COLOR := 0.24  # how much darker its upright is


## The mesh of ground `s`: its box, with a top laid in zones, one material
## to a paving. Null for what is not paved: the beach, the sea, a road's own
## sidewalks. The steps of a flight are alike and share one of `meshes`.
static func mesh_for(
	s: Solid,
	layout: Layout,
	style: BarriStyle,
	materials: Dictionary[String, Material],
	meshes: Dictionary[String, Mesh]
) -> Mesh:
	if not is_paved(s):
		return null
	var here := rect_of(s)
	var paving := style.paving_of(s.id)
	var over: Array[Rect2] = []
	for other in layout.drawn():
		if other == s:
			break
		if is_paved(other) and absf(_top(other) - _top(s)) < LEVEL:
			over.append(rect_of(other))
	var tools: Dictionary[String, SurfaceTool] = {}
	var edge := here.position.y if climbs_south(s.id) else here.end.y - NOSING
	var nose := Rect2(here.position.x, edge, here.size.x, NOSING)
	var alike := ""
	var ramp := PontPetroli.is_ramp(s.id)
	if ramp:
		alike = "ramp %s %.4f" % [s.half.snappedf(0.001), PontPetroli.narrows(s)]
		if meshes.has(alike):
			return meshes[alike]
	if is_step(s.id):
		if over.is_empty():
			alike = "step %s %s" % [s.id.rstrip("0123456789"), s.half.snappedf(0.001)]
			if meshes.has(alike):
				return meshes[alike]
		over.append(nose)
	for zone in paving.zones(here):
		var parts: Array[Rect2] = [zone.rect]
		for o in over:
			parts = Paving.without(parts, o)
		if parts.is_empty():
			continue
		var st := _tool(tools, zone.paving, zone.along_z, materials)
		for part in parts:
			var local := Rect2(part.position - here.get_center(), part.size)
			for cut in _cuts(local, s):
				_top_face(st, cut, s.half.y, s)
	var turned := here.size.y > here.size.x
	if is_step(s.id):
		var worn := Paving.make("kerb", paving.color.lightened(NOSE_COLOR), 0.0)
		nose.position -= here.get_center()
		_top_face(_tool(tools, worn, false, materials), nose, s.half.y, s)
		paving = Paving.make(paving.kind, paving.color.darkened(RISER_COLOR), paving.grime)
	if s.bend == null:  # between houses, where nobody sees its edge
		_sides(_tool(tools, paving, turned, materials), s.half)
	var mesh := ArrayMesh.new()
	for key: String in tools:
		tools[key].commit(mesh)
	if ramp:
		mesh = PontPetroli.sloped(mesh, s.half, PontPetroli.narrows(s))
	elif s.slope_axis != 0:
		mesh = _sloped(mesh, s)
	if alike != "":
		meshes[alike] = mesh
	return mesh


## Tilts a sloped surface's vertices along its grade so awnings draw tilted.
static func _sloped(mesh: ArrayMesh, s: Solid) -> ArrayMesh:
	var out := ArrayMesh.new()
	var mean := s.top()
	for k in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(k)
		var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in at.size():
			at[i].y += s.top_at(at[i].x, at[i].z) - mean
		arrays[Mesh.ARRAY_VERTEX] = at
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(k, mesh.surface_get_material(k))
	return out


## One of a flight's slabs (Layout: `<id>_<n>`), which climb to the north, or to
## the south where the flight's id ends in `_s`.
static func is_step(id: String) -> bool:
	return id.contains("_stair") or id.contains("_escales")


static func climbs_south(id: String) -> bool:
	return id.rstrip("0123456789").ends_with("_s_")


static func is_paved(s: Solid) -> bool:
	if not s.kind.id in ["ground", "deck"]:
		return false
	return not (s.id.begins_with("beach_sand") or s.id.begins_with("sea_water"))


static func rect_of(s: Solid) -> Rect2:
	var half := Vector2(s.half.x, s.half.z)
	return Rect2(Vector2(s.center.x, s.center.z) - half, half * 2.0)


static func _top(s: Solid) -> float:
	return s.center.y + s.half.y


static func _tool(
	tools: Dictionary[String, SurfaceTool],
	paving: Paving,
	along_z: bool,
	materials: Dictionary[String, Material]
) -> SurfaceTool:
	var key := "paving %s %s %s %s" % [paving.kind, paving.color, paving.other, along_z]
	if paving.design != "":
		key += " %s %s" % [paving.design, paving.design_at]
	if not tools.has(key):
		if not materials.has(key):
			materials[key] = paving.material(along_z)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(materials[key])
		tools[key] = st
	return tools[key]


## `r` (from the middle of `s`) in pieces that are each straight.
static func _cuts(r: Rect2, s: Solid) -> Array[Rect2]:
	if s.bend == null:
		return [r]
	var out: Array[Rect2] = []
	var along_x := s.bend.along_x()
	var mid_at := s.center.x if along_x else s.center.z
	var from := (r.position.x if along_x else r.position.y) + mid_at
	var to := (r.end.x if along_x else r.end.y) + mid_at
	var at := PackedFloat64Array([from])
	for turn in s.bend.turns(along_x, from, to).slice(1):  # also where a block ends
		var last := at[-1]
		var n := ceili((turn - last) / PIECE)
		for k in range(1, n + 1):
			at.append(lerpf(last, turn, k / float(n)))
	for i in range(1, at.size()):
		var lo := at[i - 1] - mid_at
		var long := at[i] - at[i - 1]
		var piece := Rect2(r.position.x, lo, r.size.x, long)
		if along_x:
			piece = Rect2(lo, r.position.y, long, r.size.y)
		# an edge that is off goes in under the houses, whose fronts have corners
		var mid := piece.get_center()
		var half := s.half.z if along_x else s.half.x
		for side: float in [-1.0, 1.0]:
			var edge := Vector2(mid.x, side * half) if along_x else Vector2(side * half, mid.y)
			var on := piece.position if side < 0.0 else piece.end
			if not is_equal_approx(on.y if along_x else on.x, side * half):
				continue
			if not off(s, edge).is_zero_approx():
				var way := SIDE_TOP if along_x else SIDE_LEFT
				if side > 0.0:
					way = SIDE_BOTTOM if along_x else SIDE_RIGHT
				piece = piece.grow_side(way, UNDER)
		out.append(piece)
	return out


## m off at `p` (from the middle of `s`), its turns rounded.
static func off(s: Solid, p: Vector2) -> Vector2:
	if s.bend == null:
		return Vector2.ZERO
	var b := s.bend
	if b.along_x():
		var x := p.x + s.center.x
		var v := clampf(0.5 + 0.5 * p.y / s.half.z, 0.0, 1.0)
		return Vector2(
			0.0,
			b.across(Bend.eased(b.north, x), Bend.eased(b.middle, x), Bend.eased(b.south, x), v)
		)
	var z := p.y + s.center.z
	var u := clampf(0.5 + 0.5 * p.x / s.half.x, 0.0, 1.0)
	return Vector2(
		b.across(Bend.eased(b.west, z), Bend.eased(b.middle, z), Bend.eased(b.east, z), u), 0.0
	)


static func _top_face(st: SurfaceTool, r: Rect2, y: float, s: Solid) -> void:
	var corners: Array[Vector3] = []
	for p: Vector2 in [
		r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)
	]:
		var to := p + off(s, p.lerp(r.get_center(), INSIDE))
		corners.append(Vector3(to.x, y, to.y))
	_quad(st, Vector3.UP, corners)


static func _sides(st: SurfaceTool, half: Vector3) -> void:
	for n: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var t := Vector3.UP.cross(n)
		var up := Vector3.UP * half.y
		var out := n * half
		var side := t * half
		_quad(st, n, [out - side + up, out + side + up, out + side - up, out - side - up])


## Corners clockwise as seen from outside.
static func _quad(st: SurfaceTool, n: Vector3, corners: Array[Vector3]) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(n)
		st.add_vertex(corners[i])
