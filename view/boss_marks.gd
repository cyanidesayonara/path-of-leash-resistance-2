class_name BossMarks
extends RefCounted
## What a boss is about to do, drawn flat on the ground
## (docs/specs/bosses.md): the shape, and its fill as the warning runs.

const RING := Color(0.96, 0.32, 0.22, 0.3)
const FILL := Color(0.96, 0.32, 0.22, 0.6)
const DANCE := Color(0.95, 0.36, 0.71, 0.38)
const SHADE := Color(0.05, 0.07, 0.12, 0.38)
const OFF_GROUND := 0.03  # m


static func disc(on: Node3D, r: float, col: Color) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = 0.004
	return mark(on, m, col)


## Half a disc on the origin, on its -x side.
static func half_disc(on: Node3D, r: float, col: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 20
	for i in count:
		var a := PI * (0.5 + float(i) / count)
		var b := PI * (0.5 + float(i + 1) / count)
		for p: Vector2 in [Vector2.ZERO, Vector2(cos(a), sin(a)) * r, Vector2(cos(b), sin(b)) * r]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(p.x, 0.0, p.y))
	return mark(on, st.commit(), col)


## A lane from the origin along +x, 1 m long: scale x to its length.
static func lane(on: Node3D, half: float, col: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector2 in [
		Vector2(0, -half),
		Vector2(1, -half),
		Vector2(1, half),
		Vector2(0, -half),
		Vector2(1, half),
		Vector2(0, half)
	]:
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(p.x, 0.0, p.y))
	return mark(on, st.commit(), col)


## Arrowheads round a ring of radius `r`, pointing the way angles grow.
static func arrows(on: Node3D, r: float, col: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 9
	for i in count:
		var a := TAU * i / count
		var out := Vector3(cos(a), 0.0, sin(a))
		var along := Vector3(-out.z, 0.0, out.x)
		for p: Vector3 in [along * 0.45, out * 0.26 - along * 0.2, out * -0.26 - along * 0.2]:
			st.set_normal(Vector3.UP)
			st.add_vertex(out * r + p)
	return mark(on, st.commit(), col)


static func mark(on: Node3D, m: Mesh, col: Color) -> MeshInstance3D:
	var mat := SkinMesh.flat(col)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := SkinMesh.part(on, m, mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	return mi
