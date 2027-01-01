class_name HumanWear
extends RefCounted
## The cloth your human wears and the hair on their head, drawn close by
## view/shaders/human_wear.gdshader (docs/specs/human-body.md, What they wear).

enum { HOODIE, RIB, TROUSERS, HAIR }

const SHADER := preload("res://view/shaders/human_wear.gdshader")

static var _rested: Dictionary[ArrayMesh, ArrayMesh] = {}


## Cloth or hair, seen close. `on_bones` for what a skeleton moves (rested).
static func worn(col: Color, what: int, on_bones := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("color", col)
	m.set_shader_parameter("what", what)
	m.set_shader_parameter("rested", on_bones)
	m.set_shader_parameter("rim", 0.45 if what == HAIR else 0.12)
	return m


## The same mesh with each point's own resting place in UV and UV2: a shader never sees
## it otherwise, for the bones have moved it by then.
static func rested(mesh: ArrayMesh) -> ArrayMesh:
	if _rested.has(mesh):
		return _rested[mesh]
	var out := ArrayMesh.new()
	for i in mesh.get_surface_count():
		var parts := mesh.surface_get_arrays(i)
		var at: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
		var xy := PackedVector2Array()
		var z := PackedVector2Array()
		for p in at:
			xy.append(Vector2(p.x, p.y))
			z.append(Vector2(p.z, 0.0))
		parts[Mesh.ARRAY_TEX_UV] = xy
		parts[Mesh.ARRAY_TEX_UV2] = z
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
		out.surface_set_material(i, mesh.surface_get_material(i))
	_rested[mesh] = out
	return out
