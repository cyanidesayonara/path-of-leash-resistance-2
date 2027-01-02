class_name DogSculpt
extends RefCounted
## A dog's sculpt (tools/sculpt/dog.py), its fur grown the first time she is wanted: one
## coat on the bones DogBody poses, and the pieces of her head (docs/specs/dog-body.md).

const PATH := "res://view/models/dog_%s.glb"
const GLOSS: Dictionary[String, float] = {"nose": 0.22, "tongue": 0.3, "ink": 0.5, "teeth": 0.3}

static var _all: Dictionary[String, DogSculpt] = {}

var model: PackedScene
var pieces: Dictionary[String, Mesh] = {}
var paints: Dictionary[String, Material] = {}
## The tips of her hair (from the middle of her trunk, and from her neck's joint): what a
## collar and a leash have to lie on.
var trunk := PackedVector3Array()
var throat := PackedVector3Array()

var _rests: Array[Transform3D] = []


static func of(id: String) -> DogSculpt:
	var key := id + ("/carved" if SkinMesh.carving else "")
	if not _all.has(key):
		_all[key] = DogSculpt.new(id)
	return _all[key]


func _init(id: String) -> void:
	model = load(PATH % id)
	var b := DogBreeds.breed(id)
	var dark: Color = b["coat"]
	var pepper: float = b.get("pepper", 0.12)
	var whole := model.instantiate()
	for mi: MeshInstance3D in whole.find_children("*", "MeshInstance3D", true, false):
		var what := String(mi.name)
		var kind := mi.mesh.surface_get_material(0).resource_name
		if kind == "fur":
			if what == "Body":
				_measure(mi.mesh, mi.get_parent() as Skeleton3D)
			pieces[what] = SkinMesh.fleece(mi.mesh)
			var luma := dark.get_luminance()
			var rim := luma < 0.5 and not b.has("limb")
			var lift := clampf((0.45 - luma) / 0.3, 0.0, 1.0) if rim else 0.0
			paints[what] = SkinMesh.coat(pieces[what], rim, pepper, lift)
		else:
			pieces[what] = (
				SkinMesh.cut(mi.mesh.surface_get_arrays(0)) if SkinMesh.carving else mi.mesh
			)
			var flat := SkinMesh.material(false)
			flat.roughness = GLOSS.get(kind, 0.8)
			paints[what] = flat
	whole.free()


func _measure(mesh: Mesh, bones: Skeleton3D) -> void:
	var parts := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = parts[Mesh.ARRAY_NORMAL]
	var says: PackedVector2Array = parts[Mesh.ARRAY_TEX_UV]
	var on: PackedInt32Array = parts[Mesh.ARRAY_BONES]
	var middle := bones.get_bone_rest(bones.find_bone("trunk")).origin
	var joint := bones.get_bone_rest(bones.find_bone("neck")).origin
	var hers := PackedStringArray()
	for i in bones.get_bone_count():
		hers.append(bones.get_bone_name(i))
		_rests.append(bones.get_bone_rest(i))
	@warning_ignore("integer_division")
	var each := on.size() / points.size()
	for i in points.size():
		var tip := points[i] + normals[i] * says[i].x * 0.6
		var most := hers[on[i * each]]  # the first is the heaviest
		if most == "neck":
			throat.append(tip - joint)
		elif most == "trunk" or most.ends_with("_0"):
			trunk.append(tip - middle)


## Her coat bent as `joints` stand (DogBody.bones_at).
func posed(joints: Array[Transform3D]) -> ArrayMesh:
	var parts := pieces["Body"].surface_get_arrays(0)
	var points: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = parts[Mesh.ARRAY_NORMAL]
	var on: PackedInt32Array = parts[Mesh.ARRAY_BONES]
	var most: PackedFloat32Array = parts[Mesh.ARRAY_WEIGHTS]
	var moves: Array[Transform3D] = []
	for i in joints.size():
		moves.append(joints[i] * _rests[i].affine_inverse())
	@warning_ignore("integer_division")
	var each := on.size() / points.size()
	for i in points.size():
		var p := Vector3.ZERO
		var n := Vector3.ZERO
		for k in range(i * each, (i + 1) * each):
			if most[k] > 0.0:
				p += moves[on[k]] * points[i] * most[k]
				n += moves[on[k]].basis * normals[i] * most[k]
		points[i] = p
		normals[i] = n.normalized()
	var colors: PackedColorArray = parts[Mesh.ARRAY_COLOR]
	var index: PackedInt32Array = parts[Mesh.ARRAY_INDEX]
	return Carved.mesh(points, normals, index, colors)
