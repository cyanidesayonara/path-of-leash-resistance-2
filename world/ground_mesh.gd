class_name GroundMesh
extends RefCounted
## Draws a layout's streets and squares as what they are paved with
## (docs/specs/barri-style.md, Ground). Where two pieces of ground overlap at
## one height, the one the layout names first is drawn and the other is cut
## away under it, so a street stops at a square instead of flickering
## through it.

## Tops this close are the same height, m.
const PIECE := 0.8  # m of a bending street that is laid straight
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
	var nose := Rect2(here.position.x, here.end.y - NOSING, here.size.x, NOSING)
	var alike := ""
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
	if alike != "":
		meshes[alike] = mesh
	return mesh


## One of a flight's slabs (Layout: `<id>_<n>`), which all climb to the north.
static func is_step(id: String) -> bool:
	return id.contains("_stair") or id.contains("_escales")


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
	var n := ceili(r.size.y / PIECE)
	var long := r.size.y / n
	for i in n:
		var piece := Rect2(r.position.x, r.position.y + i * long, r.size.x, long)
		var z := s.center.z + piece.get_center().y
		if not is_zero_approx(s.bend.eased(z)):
			# its edges go in under the houses, whose fronts have corners
			if is_equal_approx(r.position.x, -s.half.x):
				piece = piece.grow_side(SIDE_LEFT, UNDER)
			if is_equal_approx(r.end.x, s.half.x):
				piece = piece.grow_side(SIDE_RIGHT, UNDER)
		out.append(piece)
	return out


static func _top_face(st: SurfaceTool, r: Rect2, y: float, s: Solid) -> void:
	var north := 0.0 if s.bend == null else s.bend.eased(r.position.y + s.center.z)
	var south := 0.0 if s.bend == null else s.bend.eased(r.end.y + s.center.z)
	var a := Vector3(r.position.x + north, y, r.position.y)
	var b := Vector3(r.end.x + north, y, r.position.y)
	var c := Vector3(r.end.x + south, y, r.end.y)
	var d := Vector3(r.position.x + south, y, r.end.y)
	_quad(st, Vector3.UP, [a, b, c, d])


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
