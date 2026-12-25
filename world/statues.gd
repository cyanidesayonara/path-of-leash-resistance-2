class_name Statues
extends RefCounted
## The city's sculpted statues (world/models/statues.glb, baked by
## tools/sculpt/statues.py), each a mesh with its bronze's wear in its colors.

const MODEL := preload("res://world/models/statues.glb")
const ROUGH := 0.34
const METAL := 0.55

static var _meshes: Dictionary[String, Mesh] = {}


## The statue `named`, standing on the ground at the origin, looking along +x.
static func mesh(named: String) -> Mesh:
	if _meshes.is_empty():
		var whole := MODEL.instantiate()
		for mi: MeshInstance3D in whole.find_children("*", "MeshInstance3D", true, false):
			_meshes[str(mi.name)] = mi.mesh
		whole.free()
	return _meshes[named]


static func bronze() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = ROUGH
	m.metallic = METAL
	return m
