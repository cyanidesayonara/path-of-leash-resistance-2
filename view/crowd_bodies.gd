class_name CrowdBodies
extends RefCounted
## The crowd's meshes and outfits (docs/specs/people.md, How they look): one
## person mesh and one dog mesh, every part tagged in its vertex colour for
## `crowd_body.gdshader`, which swings the limbs and dresses each instance.
## Feet at y 0, facing -z.

enum Region { TOP, BOTTOM, SKIN, HAIR, SHOES, ACCENT, LOWER_LEG, SCREEN, EYES }
enum Limb { NONE, LEFT_LEG, RIGHT_LEG, LEFT_ARM, RIGHT_ARM, TAIL, LEFT_FOREARM, RIGHT_FOREARM }
enum Feature { ALWAYS, SKIRT, LONG_HAIR, BAG, CAP, PHONE, SHORT_HAIR }

const SHADER := preload("res://view/shaders/crowd_body.gdshader")

const HIP_Y := 0.92
const SHOULDER_Y := 1.41
const ELBOW_Y := 1.12
const KNEE_Y := 0.51
const DOG_HIP_Y := 0.3
const DOG_LEG_Z := 0.2
const DOG_TAIL_Z := 0.36
const STRIDE := 1.35  # m walked per full gait cycle
const DOG_STRIDE := 0.8
const SWING := 0.42  # rad, legs at a walk
const DOG_SWING := 0.55

## Rings of each part: [z, y, half width, half depth].
const TORSO: Array[Vector4] = [
	Vector4(0.0, 0.9, 0.02, 0.02),
	Vector4(0.0, 0.905, 0.15, 0.105),
	Vector4(0.0, 1.06, 0.148, 0.104),
	Vector4(0.0, 1.24, 0.172, 0.112),
	Vector4(0.004, 1.37, 0.186, 0.1),
	Vector4(0.006, 1.425, 0.16, 0.078),
	Vector4(0.008, 1.455, 0.1, 0.066),
	Vector4(0.006, 1.475, 0.058, 0.055),
	Vector4(0.004, 1.48, 0.02, 0.02),
]
const HIPS: Array[Vector4] = [
	Vector4(0.0, 0.8, 0.02, 0.02),
	Vector4(0.0, 0.83, 0.13, 0.09),
	Vector4(0.0, 0.92, 0.152, 0.106),
	Vector4(0.0, 0.97, 0.13, 0.09),
]
const SKIRT: Array[Vector4] = [
	Vector4(0.0, 0.56, 0.21, 0.19),
	Vector4(0.0, 0.565, 0.232, 0.212),
	Vector4(0.0, 0.76, 0.196, 0.165),
	Vector4(0.0, 0.94, 0.158, 0.112),
]
const HEAD: Array[Vector4] = [
	Vector4(0.006, 1.42, 0.05, 0.05),
	Vector4(0.0, 1.5, 0.048, 0.052),
	Vector4(-0.012, 1.525, 0.07, 0.076),
	Vector4(-0.008, 1.58, 0.106, 0.112),
	Vector4(0.0, 1.65, 0.119, 0.124),
	Vector4(0.004, 1.71, 0.09, 0.1),
	Vector4(0.004, 1.738, 0.01, 0.01),
]
const HAIR: Array[Vector4] = [
	Vector4(0.08, 1.54, 0.02, 0.02),
	Vector4(0.062, 1.57, 0.09, 0.062),
	Vector4(0.036, 1.64, 0.127, 0.1),
	Vector4(0.016, 1.69, 0.124, 0.122),
	Vector4(0.0, 1.735, 0.086, 0.094),
	Vector4(0.0, 1.762, 0.03, 0.035),
	Vector4(0.0, 1.766, 0.004, 0.004),
]
const TRESS: Array[Vector4] = [
	Vector4(0.115, 1.34, 0.02, 0.01),
	Vector4(0.11, 1.36, 0.082, 0.03),
	Vector4(0.082, 1.48, 0.112, 0.05),
	Vector4(0.056, 1.6, 0.13, 0.08),
	Vector4(0.03, 1.69, 0.12, 0.1),
]
const BAG: Array[Vector4] = [
	Vector4(0.0, 0.8, 0.01, 0.02),
	Vector4(0.0, 0.82, 0.048, 0.13),
	Vector4(0.0, 0.94, 0.055, 0.14),
	Vector4(0.0, 1.05, 0.03, 0.12),
	Vector4(0.0, 1.06, 0.01, 0.02),
]
const SHOE: Array[Vector4] = [
	Vector4(0.075, 0.045, 0.01, 0.01),
	Vector4(0.06, 0.048, 0.042, 0.047),
	Vector4(-0.03, 0.045, 0.047, 0.044),
	Vector4(-0.125, 0.03, 0.043, 0.029),
	Vector4(-0.15, 0.026, 0.01, 0.01),
]
const CALF: Array[Vector4] = [
	Vector4(0.0, 0.055, 0.04, 0.042),
	Vector4(0.004, 0.13, 0.048, 0.05),
	Vector4(0.01, 0.34, 0.06, 0.063),
	Vector4(0.0, 0.51, 0.062, 0.065),
	Vector4(0.0, 0.56, 0.03, 0.03),
]
const THIGH: Array[Vector4] = [
	Vector4(0.0, 0.46, 0.03, 0.03),
	Vector4(0.0, 0.5, 0.063, 0.066),
	Vector4(0.0, 0.7, 0.076, 0.082),
	Vector4(0.0, 0.88, 0.078, 0.092),
	Vector4(0.0, 0.94, 0.03, 0.04),
]
const UPPER_ARM: Array[Vector4] = [
	Vector4(0.0, 1.45, 0.01, 0.01),
	Vector4(0.0, 1.43, 0.045, 0.045),
	Vector4(0.0, 1.38, 0.058, 0.06),
	Vector4(0.0, 1.24, 0.05, 0.053),
	Vector4(0.0, 1.11, 0.044, 0.046),
	Vector4(0.0, 1.08, 0.02, 0.02),
]
const FOREARM: Array[Vector4] = [
	Vector4(0.0, 1.15, 0.02, 0.02),
	Vector4(0.0, 1.12, 0.044, 0.046),
	Vector4(0.0, 1.0, 0.043, 0.045),
	Vector4(0.0, 0.88, 0.036, 0.038),
	Vector4(0.0, 0.865, 0.02, 0.02),
]
const DOG_BODY: Array[Vector4] = [
	Vector4(0.37, 0.43, 0.01, 0.01),
	Vector4(0.34, 0.42, 0.075, 0.075),
	Vector4(0.22, 0.4, 0.11, 0.115),
	Vector4(0.05, 0.405, 0.105, 0.1),
	Vector4(-0.13, 0.385, 0.122, 0.138),
	Vector4(-0.24, 0.42, 0.1, 0.12),
	Vector4(-0.3, 0.52, 0.082, 0.09),
	Vector4(-0.33, 0.58, 0.07, 0.07),
]
const DOG_HEAD: Array[Vector4] = [
	Vector4(-0.24, 0.6, 0.01, 0.01),
	Vector4(-0.27, 0.605, 0.07, 0.07),
	Vector4(-0.35, 0.61, 0.093, 0.085),
	Vector4(-0.42, 0.59, 0.068, 0.06),
	Vector4(-0.48, 0.565, 0.044, 0.04),
	Vector4(-0.54, 0.555, 0.036, 0.032),
	Vector4(-0.56, 0.555, 0.008, 0.008),
]
const DOG_FORELEG: Array[Vector4] = [
	Vector4(0.0, 0.42, 0.02, 0.03),
	Vector4(0.0, 0.36, 0.045, 0.06),
	Vector4(0.0, 0.2, 0.031, 0.036),
	Vector4(0.0, 0.05, 0.026, 0.029),
	Vector4(0.0, 0.03, 0.01, 0.01),
]
const DOG_HINDLEG: Array[Vector4] = [
	Vector4(0.02, 0.45, 0.02, 0.04),
	Vector4(0.015, 0.38, 0.055, 0.092),
	Vector4(0.0, 0.26, 0.042, 0.055),
	Vector4(0.035, 0.16, 0.026, 0.03),
	Vector4(0.0, 0.05, 0.026, 0.029),
	Vector4(0.0, 0.03, 0.01, 0.01),
]
const DOG_EAR: Array[Vector4] = [
	Vector4(0.0, 0.01, 0.008, 0.02),
	Vector4(0.0, 0.0, 0.016, 0.04),
	Vector4(-0.004, -0.06, 0.013, 0.043),
	Vector4(-0.01, -0.11, 0.009, 0.024),
	Vector4(-0.012, -0.12, 0.003, 0.004),
]
const DOG_TAIL: Array[Vector4] = [
	Vector4(0.32, 0.43, 0.02, 0.02),
	Vector4(0.38, 0.47, 0.03, 0.03),
	Vector4(0.46, 0.56, 0.026, 0.026),
	Vector4(0.5, 0.66, 0.017, 0.017),
	Vector4(0.5, 0.71, 0.003, 0.003),
]

static var _coarse := false


## A person: legs, hips, torso, arms, a head with a face, and the optional
## skirt, hair, cap, bag and phone. Lofted like the leads (SkinMesh), but
## coarser: this one is drawn dozens of times.
static func person_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		_person_side(st, side)
	_skin(st, TORSO, Vector3.ZERO, Region.TOP, Limb.NONE, 0, 12, 2)
	_skin(st, HIPS, Vector3.ZERO, Region.BOTTOM)
	_skin(st, SKIRT, Vector3.ZERO, Region.BOTTOM, Limb.NONE, Feature.SKIRT, 14, 1)
	_skin(st, HEAD, Vector3.ZERO, Region.SKIN, Limb.NONE, 0, 12, 2)
	_add(st, _sphere(0.017, 6, 4), Vector3(0.0, 1.585, -0.121), Region.SKIN)
	_add(st, _box(Vector3(0.04, 0.007, 0.01)), Vector3(0.0, 1.545, -0.107), Region.EYES)
	for feature: int in [Feature.SHORT_HAIR, Feature.LONG_HAIR]:
		_skin(st, HAIR, Vector3.ZERO, Region.HAIR, Limb.NONE, feature, 12, 2)
	_skin(st, TRESS, Vector3.ZERO, Region.HAIR, Limb.NONE, Feature.LONG_HAIR, 10, 1)
	var cap := _sphere(0.144, 12, 4)
	cap.is_hemisphere = true
	cap.height = 0.128
	_add(st, cap, Vector3(0.0, 1.655, 0.008), Region.ACCENT, Limb.NONE, Feature.CAP)
	var peak := _cyl(0.1, 0.105, 0.012, 10)
	_add(st, peak, Vector3(0.0, 1.66, -0.1), Region.ACCENT, Limb.NONE, Feature.CAP)
	_skin(st, BAG, Vector3(-0.29, 0.0, 0.03), Region.ACCENT, Limb.NONE, Feature.BAG)
	var strap := Basis(Vector3.BACK, -0.95)
	var over := _box(Vector3(0.52, 0.026, 0.245))
	_add(st, over, Vector3(-0.05, 1.21, 0.0), Region.ACCENT, Limb.NONE, Feature.BAG, strap)
	_add(
		st,
		_box(Vector3(0.075, 0.015, 0.14)),
		Vector3(0.21, ELBOW_Y - 0.31, -0.045),
		Region.SCREEN,
		Limb.RIGHT_FOREARM,
		Feature.PHONE
	)
	return _commit(st, false)


## One side of a person: leg, arm, eye and brow.
static func _person_side(st: SurfaceTool, side: float) -> void:
	var left := side < 0.0
	var leg := Limb.LEFT_LEG if left else Limb.RIGHT_LEG
	var arm := Limb.LEFT_ARM if left else Limb.RIGHT_ARM
	var fore := Limb.LEFT_FOREARM if left else Limb.RIGHT_FOREARM
	var hip := Vector3(side * 0.088, 0.0, 0.0)
	var shoulder := Vector3(side * 0.18, 0.0, 0.0)
	_skin(st, SHOE, hip, Region.SHOES, leg)
	_skin(st, CALF, hip, Region.LOWER_LEG, leg)
	_skin(st, THIGH, hip, Region.BOTTOM, leg)
	_skin(st, UPPER_ARM, shoulder, Region.TOP, arm)
	_skin(st, FOREARM, shoulder + Vector3(side * 0.03, 0.0, 0.0), Region.TOP, fore)
	var hand := Vector3(side * 0.21, ELBOW_Y - 0.275, -0.005)
	_add(st, _sphere(0.042, 8, 5), hand, Region.SKIN, fore)
	_add(st, _sphere(0.0135, 6, 4), Vector3(side * 0.045, 1.612, -0.11), Region.EYES)
	var brow := Vector3(side * 0.045, 1.645, -0.112)
	_add(st, _box(Vector3(0.042, 0.009, 0.012)), brow, Region.HAIR)
	_add(st, _sphere(0.024, 6, 4), Vector3(side * 0.122, 1.6, 0.0), Region.SKIN)


## A mid-sized dog: deep chest, tucked belly, a head with a muzzle, eyes and
## ears, legs with paws, collar and tail. The shader marks its coat.
static func dog_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_skin(st, DOG_BODY, Vector3.ZERO, Region.TOP, Limb.NONE, 0, 12, 2)
	_skin(st, DOG_HEAD, Vector3.ZERO, Region.TOP, Limb.NONE, 0, 12, 2)
	_add(st, _sphere(0.021, 8, 5), Vector3(0.0, 0.565, -0.56), Region.HAIR)
	var legs: Array[int] = [Limb.LEFT_LEG, Limb.RIGHT_LEG, Limb.LEFT_ARM, Limb.RIGHT_ARM]
	for i in 4:
		var at := Vector3(-0.075 if i % 2 == 0 else 0.075, 0.0, -DOG_LEG_Z)
		if i >= 2:
			at.z = DOG_LEG_Z
		_skin(st, DOG_FORELEG if i < 2 else DOG_HINDLEG, at, Region.TOP, legs[i])
		_add(st, _sphere(0.036, 8, 5), at + Vector3(0.0, 0.032, -0.018), Region.LOWER_LEG, legs[i])
	for side: float in [-1.0, 1.0]:
		_add(st, _sphere(0.017, 8, 5), Vector3(side * 0.05, 0.625, -0.425), Region.HAIR)
		var hang := Basis(Vector3.BACK, side * 0.25) * Basis(Vector3.RIGHT, 0.15)
		var at := Vector3(side * 0.09, 0.665, -0.335)
		_skin(st, DOG_EAR, at, Region.BOTTOM, Limb.NONE, 0, 8, 1, hang)
	var round_neck := Basis(Vector3.RIGHT, PI * 0.5 - 0.75)
	var collar := _cyl(0.093, 0.097, 0.035, 14)
	_add(st, collar, Vector3(0.0, 0.515, -0.262), Region.ACCENT, Limb.NONE, 0, round_neck)
	_skin(st, DOG_TAIL, Vector3.ZERO, Region.TOP, Limb.TAIL)
	return _commit(st, true)


## The features a person wears, as the shader's mask: everyone has hair or
## a cap, some a skirt, a bag, a phone in hand. Dog walkers hold the leash,
## not a phone.
static func outfit_mask(i: int, walker: bool) -> int:
	var h := absi(hash([i, "outfit"]))
	var mask := 0
	if h % 10 < 3:
		mask |= 1 << Feature.SKIRT
	if (h >> 4) % 10 < 4:
		mask |= 1 << Feature.LONG_HAIR
	else:
		mask |= 1 << Feature.SHORT_HAIR
	if (h >> 8) % 10 < 3:
		mask |= 1 << Feature.BAG
	if (h >> 12) % 10 < 2 and (mask & (1 << Feature.LONG_HAIR)) == 0:
		mask |= 1 << Feature.CAP
	if not walker and (h >> 16) % 10 < 5:
		mask |= 1 << Feature.PHONE
	return mask


## A build per person: height and breadth around the sim's 1.75 m body.
static func build(i: int, dog: bool) -> Vector3:
	var h := absi(hash([i, "build"]))
	if dog:
		var s := 0.78 + float(h % 40) / 100.0
		return Vector3(s * (0.9 + float((h >> 6) % 20) / 100.0), s, s)
	var tall := 0.93 + float(h % 12) / 100.0
	var wide := 0.94 + float((h >> 5) % 16) / 100.0
	return Vector3(wide, tall, wide)


static func material(dog: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("quadruped", dog)
	m.set_shader_parameter("hip_y", DOG_HIP_Y if dog else HIP_Y)
	m.set_shader_parameter("shoulder_y", SHOULDER_Y)
	m.set_shader_parameter("elbow_y", ELBOW_Y)
	m.set_shader_parameter("knee_y", KNEE_Y)
	m.set_shader_parameter("leg_front_z", -DOG_LEG_Z)
	m.set_shader_parameter("tail_z", DOG_TAIL_Z)
	return m


## The same body at a third of the triangles, to cast its shadow: what the
## crowd costs is mostly its shadows, drawn once per cascade.
static func shade_mesh(dog: bool) -> ArrayMesh:
	_coarse = true
	var mesh := dog_mesh() if dog else person_mesh()
	_coarse = false
	return mesh


static func _commit(st: SurfaceTool, dog: bool) -> ArrayMesh:
	st.index()
	var mesh := st.commit()
	mesh.surface_set_material(0, material(dog))
	return mesh


## Appends a skin lofted through `rings`, tagged.
static func _skin(
	st: SurfaceTool,
	rings: Array[Vector4],
	at: Vector3,
	region: int,
	limb: int = Limb.NONE,
	feature: int = Feature.ALWAYS,
	sides := 8,
	smooth := 1,
	rot := Basis.IDENTITY
) -> void:
	var shell := SkinMesh.shell(rings, 5 if _coarse else sides, 1 if _coarse else smooth)
	var verts: PackedVector3Array = shell[0]
	var normals: PackedVector3Array = shell[1]
	var index: PackedInt32Array = shell[2]
	_append(st, verts, normals, index, Transform3D(rot, at), Color8(region, limb, feature))


## Appends a primitive, tagged.
static func _add(
	st: SurfaceTool,
	m: PrimitiveMesh,
	at: Vector3,
	region: int,
	limb: int = Limb.NONE,
	feature: int = Feature.ALWAYS,
	rot := Basis.IDENTITY
) -> void:
	if _coarse and region != Region.ACCENT:
		return  # too small to see in a shadow
	var arrays := m.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	_append(st, verts, normals, index, Transform3D(rot, at), Color8(region, limb, feature))


static func _append(
	st: SurfaceTool,
	verts: PackedVector3Array,
	normals: PackedVector3Array,
	index: PackedInt32Array,
	xf: Transform3D,
	tag: Color
) -> void:
	for k in index:
		st.set_color(tag)
		st.set_normal((xf.basis * normals[k]).normalized())
		st.add_vertex(xf * verts[k])


static func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func _cyl(top: float, bottom: float, h: float, sides: int) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return c


static func _sphere(r: float, sides: int, rings: int) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = sides
	s.rings = rings
	return s
