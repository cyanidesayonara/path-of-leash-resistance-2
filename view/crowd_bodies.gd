class_name CrowdBodies
extends RefCounted
## The crowd's meshes and outfits (docs/specs/people.md, How they look): one
## person mesh and one dog mesh, every part tagged in its vertex colour for
## `crowd_body.gdshader`, which swings the limbs and dresses each instance.
## Feet at y 0, facing -z.

enum Region { TOP, BOTTOM, SKIN, HAIR, SHOES, ACCENT, LOWER_LEG, SCREEN }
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


## A person: legs, hips, torso, arms, head, and the optional skirt, hair,
## cap, bag and phone.
static func person_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		var leg := Limb.LEFT_LEG if side < 0.0 else Limb.RIGHT_LEG
		var arm := Limb.LEFT_ARM if side < 0.0 else Limb.RIGHT_ARM
		var x := side * 0.1
		_add(st, _box(Vector3(0.11, 0.07, 0.24)), Vector3(x, 0.035, -0.04), Region.SHOES, leg)
		_add(st, _cyl(0.07, 0.055, 0.44, 8), Vector3(x, 0.29, 0.0), Region.LOWER_LEG, leg)
		_add(st, _cyl(0.095, 0.075, 0.42, 8), Vector3(x, 0.72, 0.0), Region.BOTTOM, leg)
		var fore := Limb.LEFT_FOREARM if side < 0.0 else Limb.RIGHT_FOREARM
		var ax := side * 0.255
		_add(st, _cyl(0.056, 0.05, 0.3, 8), Vector3(ax, SHOULDER_Y - 0.15, 0.0), Region.TOP, arm)
		_add(st, _cyl(0.05, 0.044, 0.27, 8), Vector3(ax, ELBOW_Y - 0.12, 0.0), Region.TOP, fore)
		_add(st, _sphere(0.048, 6, 4), Vector3(ax, ELBOW_Y - 0.29, 0.0), Region.SKIN, fore)
	_add(st, _box(Vector3(0.34, 0.18, 0.22)), Vector3(0.0, HIP_Y, 0.0), Region.BOTTOM)
	_add(
		st,
		_cyl(0.19, 0.29, 0.42, 10),
		Vector3(0.0, 0.78, 0.0),
		Region.BOTTOM,
		Limb.NONE,
		Feature.SKIRT
	)
	var flat := Basis().scaled(Vector3(1.0, 1.0, 0.62))
	_add(st, _cyl(0.2, 0.16, 0.5, 10), Vector3(0.0, 1.2, 0.0), Region.TOP, Limb.NONE, 0, flat)
	var across := Basis(Vector3.BACK, PI * 0.5)
	var shoulders := CapsuleMesh.new()
	shoulders.radius = 0.075
	shoulders.height = 0.5
	shoulders.radial_segments = 8
	shoulders.rings = 2
	_add(st, shoulders, Vector3(0.0, SHOULDER_Y - 0.02, 0.0), Region.TOP, Limb.NONE, 0, across)
	_add(st, _cyl(0.05, 0.055, 0.12, 8), Vector3(0.0, 1.5, 0.0), Region.SKIN)
	_add(st, _sphere(0.11, 10, 6), Vector3(0.0, 1.63, 0.0), Region.SKIN)
	var crown := _sphere(0.118, 10, 4)
	crown.is_hemisphere = true
	crown.height = 0.118
	_add(st, crown, Vector3(0.0, 1.645, 0.012), Region.HAIR, Limb.NONE, Feature.SHORT_HAIR)
	_add(st, crown, Vector3(0.0, 1.645, 0.012), Region.HAIR, Limb.NONE, Feature.LONG_HAIR)
	_add(
		st,
		_box(Vector3(0.22, 0.32, 0.08)),
		Vector3(0.0, 1.53, 0.075),
		Region.HAIR,
		Limb.NONE,
		Feature.LONG_HAIR
	)
	var cap := _sphere(0.124, 10, 4)
	cap.is_hemisphere = true
	cap.height = 0.11
	_add(st, cap, Vector3(0.0, 1.66, 0.01), Region.ACCENT, Limb.NONE, Feature.CAP)
	_add(
		st,
		_box(Vector3(0.17, 0.02, 0.13)),
		Vector3(0.0, 1.67, -0.13),
		Region.ACCENT,
		Limb.NONE,
		Feature.CAP
	)
	_add(
		st,
		_box(Vector3(0.1, 0.3, 0.28)),
		Vector3(-0.31, 1.0, 0.02),
		Region.ACCENT,
		Limb.NONE,
		Feature.BAG
	)
	_add(
		st,
		_box(Vector3(0.025, 0.3, 0.025)),
		Vector3(-0.29, 1.28, 0.02),
		Region.ACCENT,
		Limb.NONE,
		Feature.BAG
	)
	_add(
		st,
		_box(Vector3(0.075, 0.015, 0.14)),
		Vector3(0.255, ELBOW_Y - 0.33, -0.04),
		Region.SCREEN,
		Limb.RIGHT_FOREARM,
		Feature.PHONE
	)
	return _commit(st, false)


## A mid-sized dog: body, four legs, head, snout, ears, collar and tail.
static func dog_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := Basis(Vector3.RIGHT, PI * 0.5)
	var body := CapsuleMesh.new()
	body.radius = 0.15
	body.height = 0.64
	body.radial_segments = 10
	body.rings = 3
	_add(st, body, Vector3(0.0, 0.38, 0.0), Region.TOP, Limb.NONE, 0, along)
	var legs: Array[int] = [Limb.LEFT_LEG, Limb.RIGHT_LEG, Limb.LEFT_ARM, Limb.RIGHT_ARM]
	for i in 4:
		var x := -0.085 if i % 2 == 0 else 0.085
		var z := -DOG_LEG_Z if i < 2 else DOG_LEG_Z
		_add(
			st,
			_cyl(0.045, 0.038, DOG_HIP_Y, 6),
			Vector3(x, DOG_HIP_Y * 0.5, z),
			Region.TOP,
			legs[i]
		)
	_add(st, _sphere(0.12, 10, 6), Vector3(0.0, 0.52, -0.34), Region.TOP)
	_add(st, _box(Vector3(0.09, 0.08, 0.13)), Vector3(0.0, 0.48, -0.46), Region.TOP)
	_add(st, _sphere(0.03, 6, 4), Vector3(0.0, 0.49, -0.53), Region.HAIR)
	for side: float in [-1.0, 1.0]:
		_add(st, _sphere(0.02, 6, 4), Vector3(side * 0.055, 0.56, -0.44), Region.HAIR)
		var ear := Basis(Vector3.FORWARD, side * 0.3)
		_add(
			st,
			_box(Vector3(0.05, 0.13, 0.08)),
			Vector3(side * 0.1, 0.55, -0.3),
			Region.BOTTOM,
			Limb.NONE,
			0,
			ear
		)
	_add(
		st,
		_cyl(0.105, 0.105, 0.045, 10),
		Vector3(0.0, 0.45, -0.25),
		Region.ACCENT,
		Limb.NONE,
		0,
		along
	)
	var tail := Basis(Vector3.RIGHT, 0.75)
	_add(
		st,
		_cyl(0.025, 0.04, 0.24, 6),
		Vector3(0.0, 0.5, DOG_TAIL_Z + 0.06),
		Region.BOTTOM,
		Limb.TAIL,
		0,
		tail
	)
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


static func _commit(st: SurfaceTool, dog: bool) -> ArrayMesh:
	var mesh := st.commit()
	mesh.surface_set_material(0, material(dog))
	return mesh


## Appends a primitive's triangles, moved by `rot` and `at`, tagged.
static func _add(
	st: SurfaceTool,
	m: PrimitiveMesh,
	at: Vector3,
	region: int,
	limb: int = Limb.NONE,
	feature: int = Feature.ALWAYS,
	rot := Basis.IDENTITY
) -> void:
	var arrays := m.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var tag := Color8(region, limb, feature)
	var xf := Transform3D(rot, at)
	var turn := rot.inverse().transposed()
	for k in index:
		st.set_color(tag)
		st.set_normal((turn * normals[k]).normalized())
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
