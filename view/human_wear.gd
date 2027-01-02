class_name HumanWear
extends RefCounted
## The cloth your human wears and the hair on their head, drawn close by
## view/shaders/human_wear.gdshader (docs/specs/human-body.md, What they wear).

enum { HOODIE, RIB, JEANS, HAIR, TEE, STRIPES, SWEATER, SHIRT, JACKET, SWEATS, SHORTS, SKIRT }

## The pieces of the sculpt each garment is, and its cloth, as HumanLook.TOPS and BOTTOMS
## have them. Short ones leave the arms or the legs bare.
const TOPS: Dictionary[String, Dictionary] = {
	"hoodie": {"pieces": ["Hoodie"], "cloth": HOODIE},
	"tee": {"pieces": ["Tee", "Arms"], "cloth": TEE},
	"striped": {"pieces": ["Tee", "Arms"], "cloth": STRIPES},
	"sweater": {"pieces": ["Sweater"], "cloth": SWEATER},
	"shirt": {"pieces": ["Shirt"], "cloth": SHIRT},
	"jacket": {"pieces": ["Jacket"], "cloth": JACKET},
}
const BOTTOMS: Dictionary[String, Dictionary] = {
	"jeans": {"pieces": ["Pants"], "cloth": JEANS},
	"sweats": {"pieces": ["Pants"], "cloth": SWEATS},
	"shorts": {"pieces": ["Shorts", "Legs"], "cloth": SHORTS},
	"skirt": {"pieces": ["Skirt", "Legs"], "cloth": SKIRT},
}

const SHADER := preload("res://view/shaders/human_wear.gdshader")

const TIGHTS := Color("#2c2f3d")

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


## The pieces of the sculpt that `top` and `bottoms` are, and whoever is in them.
static func pieces(top: String, bottoms: String) -> Array[String]:
	var out: Array[String] = []
	for garment: Dictionary in [TOPS[top], BOTTOMS[bottoms]]:
		for piece: String in garment["pieces"]:
			out.append(piece)
	return out


static func cloth_of(what: String) -> int:
	var garment: Dictionary = TOPS.get(what, BOTTOMS.get(what, {}))
	return garment["cloth"]


## What is on the legs: their own skin, or tights under a skirt.
static func under(bottoms: String, skin: Color) -> Material:
	if bottoms == "skirt":
		return worn(TIGHTS, TEE, true)
	return HumanBody.paint(skin, 0.62, 0.25)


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
