class_name CrowdBodies
extends RefCounted
## The crowd's meshes and outfits (docs/specs/people.md, How they look): one
## person mesh and one dog mesh, sculpted by `tools/sculpt/crowd.py` with
## every part tagged in its vertex colour for `crowd_body.gdshader`, which
## swings the limbs, dresses each instance and draws the faces. Feet at y 0,
## facing -z.

enum Region { TOP, BOTTOM, SKIN, HAIR, SHOES, ACCENT, SCREEN, EYES, DARK }
enum Limb { NONE, LEFT_LEG, RIGHT_LEG, LEFT_ARM, RIGHT_ARM, TAIL }
## What a person may wear: bits of the mask. LEASH is a pose, not a part.
enum Feature {
	LEASH, SKIRT, LONG_HAIR, BAG, CAP, PHONE, SHORT_HAIR, BUN, CURLS, BEARD, GLASSES, HAT, PACK
}
enum DogFeature { ALWAYS, FLOPPY, PRICKED, WHIP, CURLED, BANDANA }

const SHADER := preload("res://view/shaders/crowd_body.gdshader")
const MODEL := preload("res://view/models/crowd.glb")

# shared with tools/sculpt/crowd.py
const HIP_Y := 0.66
const SHOULDER_X := 0.15
const SHOULDER_Y := 1.115
const ELBOW_Y := 0.898
const KNEE_Y := 0.37
const NECK := Vector3(0.0, 1.205, -0.006)
const EYE := Vector3(0.06, 0.206, -0.122)  # from the neck
const EYE_R := 0.05
const OUTWARD := 0.17  # rad, the arms at rest
const DOG_HIP_Y := 0.36
const DOG_LEG_Z := 0.17
const DOG_TAIL := Vector3(0.0, 0.43, 0.23)
const DOG_EYE := Vector3(0.047, 0.645, -0.372)
const DOG_EYE_R := 0.031
const DOG_COLLAR := Vector3(0.0, 0.53, -0.16)  # where the leash clips on
const HAND := Vector3(0.21, 0.9, -0.24)  # a leash hand, held out

const STRIDE := 1.15  # m walked per full gait cycle
const DOG_STRIDE := 0.8
const SWING := 0.5  # rad, legs at a walk
const DOG_SWING := 0.55
## In place of a swing: how somebody who is not walking holds themselves.
const CHATTING := -0.3
const SEATED := -1.0
const SEAT_DROP := 0.17  # m their hips come down onto a seat
const SEEDS := 128
## Shared with the shader: from OLD on they are old, from CHILD on children.
const OLD := 96
const CHILD := 112
const GRAY := 4  # of the shader's seven HAIRS
const BOWS := 15.0
## For `folded`, which every one of them goes through every frame.
const HAIRED := 1 << Feature.SHORT_HAIR
const LONG_OR_CURLS := 1 << Feature.LONG_HAIR | 1 << Feature.CURLS
const BUN_OR_CURLS := 1 << Feature.BUN | 1 << Feature.CURLS
const HATTED := 1 << Feature.HAT
const PACKED := 1 << Feature.PACK
const REST := ~(HAIRED | LONG_OR_CURLS | BUN_OR_CURLS | HATTED | PACKED)

static var _meshes: Dictionary[String, ArrayMesh] = {}


## A person: every part they might wear, all at once.
static func person_mesh() -> ArrayMesh:
	return _mesh("Person", false)


## A mid-sized dog, with both kinds of ears and of tail.
static func dog_mesh() -> ArrayMesh:
	return _mesh("Dog", true)


## The same body at a quarter of the triangles, to cast its shadow: what the
## crowd costs is mostly its shadows, drawn once per cascade.
static func shade_mesh(dog: bool) -> ArrayMesh:
	return _mesh("DogShade" if dog else "PersonShade", dog)


## The features a person wears, as the shader's mask: everyone has one head
## of hair, some a skirt, a bag, a beard, glasses, a phone in hand. Dog
## walkers hold the leash, not a phone.
static func outfit_mask(i: int, walker: bool, role := CrowdParty.Role.LOCAL) -> int:
	var h := absi(hash([i, "outfit"]))
	var skirt := h % 10 < 3
	var style := (h >> 4) % 10
	var hair := Feature.SHORT_HAIR
	if style < 3:
		hair = Feature.LONG_HAIR
	elif style < 5:
		hair = Feature.BUN
	elif style < 7:
		hair = Feature.CURLS
	var mask := 1 << hair
	if skirt:
		mask |= 1 << Feature.SKIRT
	if (h >> 8) % 10 < 3:
		mask |= 1 << Feature.BAG
	if hair == Feature.SHORT_HAIR and (h >> 12) % 10 < 4:
		mask |= 1 << Feature.CAP
	if hair in [Feature.SHORT_HAIR, Feature.CURLS] and not skirt and (h >> 20) % 10 < 5:
		mask |= 1 << Feature.BEARD
	if (h >> 24) % 10 < 3:
		mask |= 1 << Feature.GLASSES
	if walker:
		mask |= 1 << Feature.LEASH
	elif (h >> 16) % 10 < 4:
		mask |= 1 << Feature.PHONE
	match role:
		CrowdParty.Role.CHILD:
			return mask & ~_bits([Feature.BAG, Feature.BEARD, Feature.PHONE, Feature.GLASSES])
		CrowdParty.Role.HAWKER, CrowdParty.Role.VENDOR, CrowdParty.Role.TRICKSTER:
			mask = _hustler(h)
			return mask | (1 << Feature.LEASH if role == CrowdParty.Role.TRICKSTER else 0)
		CrowdParty.Role.OLD, CrowdParty.Role.SELLER:
			return mask & ~_bits([Feature.PHONE, Feature.BAG])
		CrowdParty.Role.GUIDE:
			return (mask | 1 << Feature.LEASH) & ~_bits([Feature.PHONE, Feature.BAG])
		CrowdParty.Role.TOURIST:
			mask &= ~_bits([Feature.BAG, Feature.CAP])
			if (h >> 3) % 10 < 6:
				mask |= 1 << Feature.PACK
			if (h >> 6) % 10 < 5:
				mask |= 1 << Feature.HAT
	return mask


## Who sells on the ground or runs a game on a box: nearly all men, in trousers and
## often a cap. Where they come from shows in what they call out, not here.
static func _hustler(h: int) -> int:
	var hair := Feature.CURLS if (h >> 4) % 10 < 3 else Feature.SHORT_HAIR
	if h % 10 == 0:
		hair = Feature.LONG_HAIR
	var mask := 1 << hair
	if hair == Feature.SHORT_HAIR and (h >> 12) % 10 < 6:
		mask |= 1 << Feature.CAP
	if hair != Feature.LONG_HAIR and (h >> 20) % 10 < 5:
		mask |= 1 << Feature.BEARD
	return mask | (1 << Feature.GLASSES if (h >> 24) % 10 < 1 else 0)


static func _bits(features: Array[Feature]) -> int:
	var out := 0
	for f in features:
		out |= 1 << f
	return out


## A dog's ears and tail, and a bandana for the few.
static func dog_mask(i: int) -> int:
	var h := absi(hash([i, "dog"]))
	var mask := 1 << (DogFeature.FLOPPY if h % 5 < 3 else DogFeature.PRICKED)
	mask |= 1 << (DogFeature.WHIP if (h >> 4) % 5 < 3 else DogFeature.CURLED)
	if (h >> 8) % 4 == 0:
		mask |= 1 << DogFeature.BANDANA
	return mask


static func seed_of(i: int, dog: bool) -> int:
	return absi(hash([i, "coat" if dog else "clothes"])) % (SEEDS if dog else OLD)


## The same for somebody of `role`: the old and the children have seeds of their own.
static func seed_in(i: int, role: CrowdParty.Role) -> int:
	var h := absi(hash([i, "clothes"]))
	if role == CrowdParty.Role.OLD:
		return OLD + h % (CHILD - OLD)
	if role == CrowdParty.Role.CHILD:
		return CHILD + h % (SEEDS - CHILD)
	var who := h % OLD
	if role >= CrowdParty.Role.HAWKER:
		while _mixed(who, 4) % 7 == GRAY:
			who = (who + 1) % OLD
	return who


## What the shader rolls for a seed, 0 to 1.
static func roll(who: int, k: int) -> float:
	return float(_mixed(who, k) % 1000) / 999.0


static func _mixed(who: int, k: int) -> int:
	var h := (((who + 1) * 2654435761) & 0xFFFFFFFF) ^ (k * 40503)
	h ^= h >> 15
	h = (h * 2246822519) & 0xFFFFFFFF
	return h ^ (h >> 13)


## How much longer their legs are than the mesh's, and so how much higher (m) their
## hands and hats are.
static func lift(who: int) -> float:
	var r := roll(who, 25)
	return (
		HIP_Y
		* (0.0 if who >= CHILD else lerpf(0.02, 0.08, r) if who >= OLD else lerpf(0.08, 0.2, r))
	)


## What the shader reads for one of them. Every number is small enough to be
## exact in the web renderer's half floats, so the phase must stay in a turn.
static func pack(who: int, mask: int, phase: float, swing: float, bow := 0.0) -> Color:
	return Color(
		fposmod(phase, TAU), swing, float(who + SEEDS * roundi(bow * BOWS)), float(folded(mask))
	)


## A person's thirteen features in eleven bits, the most a half float holds: a person has
## one head of hair, which takes two bits and not four. The shader unfolds them.
static func folded(mask: int) -> int:
	if mask < HAIRED:
		return mask  # a dog's
	var out := mask & REST
	if mask & LONG_OR_CURLS:
		out |= 1 << Feature.SHORT_HAIR
	if mask & BUN_OR_CURLS:
		out |= 1 << Feature.CURLS
	if mask & HATTED:
		out |= 1 << Feature.LONG_HAIR
	return out | (1 << Feature.BUN if mask & PACKED else 0)


## A build per person: height and breadth around the player's human.
static func build(i: int, dog: bool) -> Vector3:
	var h := absi(hash([i, "build"]))
	if dog:
		var s := 0.78 + float(h % 40) / 100.0
		return Vector3(s * (0.9 + float((h >> 6) % 20) / 100.0), s, s)
	var tall := 0.95 + float(h % 15) / 100.0
	var wide := 0.95 + float((h >> 5) % 14) / 100.0
	return Vector3(wide, tall, wide)


## And for the crowd, who are of every size: height and breadth.
static func stature(i: int, role: CrowdParty.Role) -> Vector3:
	var h := absi(hash([i, "build"]))
	var tall := 0.9 + float(h % 20) / 100.0
	var wide := 0.9 + float((h >> 5) % 21) / 100.0
	if role == CrowdParty.Role.CHILD:
		tall = 0.6 + float(h % 22) / 100.0
		wide = tall * 1.02
	elif role == CrowdParty.Role.OLD:
		tall = 0.87 + float(h % 11) / 100.0
	return Vector3(wide, tall, wide)


static func material(dog: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("quadruped", dog)
	m.set_shader_parameter("hip_y", DOG_HIP_Y if dog else HIP_Y)
	m.set_shader_parameter("shoulder_y", SHOULDER_Y)
	m.set_shader_parameter("shoulder_x", SHOULDER_X)
	m.set_shader_parameter("outward", OUTWARD)
	m.set_shader_parameter("elbow_y", ELBOW_Y)
	m.set_shader_parameter("knee_y", KNEE_Y)
	m.set_shader_parameter("neck_y", NECK.y)
	m.set_shader_parameter("leg_z", DOG_LEG_Z)
	m.set_shader_parameter("tail", DOG_TAIL)
	m.set_shader_parameter("eye_at", DOG_EYE if dog else NECK + EYE)
	m.set_shader_parameter("eye_r", DOG_EYE_R if dog else EYE_R)
	return m


static func multimesh(mesh: Mesh, count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	# white instance colors: the Compatibility renderer (the web build,
	# backlog 60) multiplies them into the vertex COLOR that tags each body
	# region, and without them every region read as the top's
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		mm.set_instance_color(i, Color.WHITE)
	return mm


## A node that draws them: the bodies, or only the shadows their coarse
## twins cast.
static func drawn(mm: MultiMesh, shade: bool) -> MultiMeshInstance3D:
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if shade:
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return inst


static func _mesh(part: String, dog: bool) -> ArrayMesh:
	if _meshes.is_empty():
		var whole := MODEL.instantiate()
		for mi: MeshInstance3D in whole.find_children("*", "MeshInstance3D", true, false):
			_meshes[String(mi.name)] = mi.mesh as ArrayMesh
		whole.free()
	var mesh: ArrayMesh = _meshes[part]
	mesh.surface_set_material(0, material(dog))
	return mesh
