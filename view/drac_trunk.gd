class_name DracTrunk
extends Skeleton3D
## El Drac from his neck to the end of his tail: one skin on a bone for every
## joint the sim has of him (DracSim.spine), so he bends exactly where he is.
## At rest he is straight, feet at y = 0 and front at -z.

const SIDES := 22
const NECK := 0.42  # m ahead of his shoulders
const LOW := 0.05  # m, his belly off the ground
## [z, half width, half height]
const PROFILE: Array[Vector3] = [
	Vector3(-0.68, 0.2, 0.16),
	Vector3(-0.5, 0.27, 0.21),
	Vector3(-0.25, 0.31, 0.26),
	Vector3(0.05, 0.38, 0.32),
	Vector3(0.5, 0.43, 0.36),
	Vector3(1.05, 0.47, 0.39),
	Vector3(1.6, 0.43, 0.36),
	Vector3(2.05, 0.37, 0.32),
	Vector3(2.5, 0.28, 0.265),
	Vector3(3.1, 0.2, 0.205),
	Vector3(3.9, 0.135, 0.145),
	Vector3(4.7, 0.08, 0.09),
	Vector3(5.2, 0.042, 0.045),
	Vector3(5.34, 0.0, 0.0),
]

## How far his neck is raised, m, and how flat he lies, 1 being as he stands.
var lift := 0.0
var flat := 1.0
var _breath := 0.0


func _init() -> void:
	for k in DracSim.JOINTS + 1:
		add_bone("joint_%d" % k)
		var z := -NECK if k == 0 else (k - 1) * DracSim.GAP
		set_bone_rest(k, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, z)))
	var rings: Array[Vector4] = []
	for p in PROFILE:
		rings.append(Vector4(p.x, p.z * 0.96 + LOW, p.y, p.z))
	var made := DracSkin.arrays(rings, SIDES, Callable(), DracSkin.marks_of)
	var points: PackedVector3Array = made[Mesh.ARRAY_VERTEX]
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for p in points:
		var on := 1.0 + p.z / DracSim.GAP if p.z > 0.0 else 1.0 + p.z / NECK
		on = clampf(on, 0.0, DracSim.JOINTS)
		var low := mini(floori(on), DracSim.JOINTS - 1)
		bones.append_array([low, low + 1, 0, 0])
		weights.append_array([1.0 - (on - low), on - low, 0.0, 0.0])
	made[Mesh.ARRAY_BONES] = bones
	made[Mesh.ARRAY_WEIGHTS] = weights
	var skin := ArrayMesh.new()
	skin.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made)
	var mi := MeshInstance3D.new()
	mi.mesh = skin
	mi.material_override = DracSkin.paint()
	# he is never where he was built
	mi.custom_aabb = AABB(-Vector3.ONE * 9.0, Vector3.ONE * 18.0)
	add_child(mi)
	mi.skin = create_skin_from_rest_transforms()
	mi.skeleton = mi.get_path_to(self) if mi.is_inside_tree() else NodePath("..")


## Puts every bone where its joint is. `frames` are the joints' own, shoulders
## first; `size` is how big he is.
func lay(frames: Array[Transform3D], size: float, delta: float) -> void:
	_breath += delta
	for k in frames.size():
		var f := frames[k]
		var swell := 1.0 + 0.025 * sin(_breath * 2.2) * float(k in [1, 2, 3])
		var wide := (2.0 - flat) * swell
		f.basis = f.basis * Basis.from_scale(Vector3(size * wide, size * flat * swell, size))
		set_bone_pose(k + 1, f)
	set_bone_pose(0, neck(frames[0], size))


## Where his neck ends and his head goes on.
func neck(shoulders: Transform3D, size: float) -> Transform3D:
	var out := shoulders
	out.origin += shoulders.basis * Vector3(0.0, lift * size, -NECK * size)
	out.basis = out.basis * Basis.from_scale(Vector3.ONE * size)
	return out
