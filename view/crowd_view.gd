class_name CrowdView
extends Node3D
## Grey-box pedestrians and NPC dog walkers (docs/specs/people.md): all human
## bodies in one MultiMesh and all NPC dogs in a second MultiMesh (two draw
## calls for 20 walkers), plus one tube mesh per NPC walker leash.

const PED_COLORS: Array[Color] = [
	Color("#5a7d6c"),
	Color("#7a6888"),
	Color("#a36b58"),
	Color("#526b84"),
	Color("#8b7e55"),
]
const WALKER_COLOR := Color("#3a8c8c")
const NPC_DOG_COLOR := Color("#c48f5a")
const NPC_ROPE_COLOR := Color("#e26d5c")
const ROPE_RADIUS := 0.014
const TUBE_SIDES := 6

var _world: SimWorld
var _humans_mm: MultiMesh
var _dogs_mm: MultiMesh
var _dog_indices: PackedInt32Array = []
var _prev_pos: PackedVector3Array = []
var _prev_dog: PackedVector3Array = []
var _prev_rope: Array[PackedVector3Array] = []
var _rope_meshes: Array[ArrayMesh] = []
var _center := PackedVector3Array()
var _pos := PackedVector3Array()
var _nor := PackedVector3Array()
var _idx := PackedInt32Array()


func bind(world: SimWorld) -> void:
	_world = world
	if world.crowd == null:
		return
	var c := world.crowd
	_humans_mm = _make_humans_multimesh(c)
	_dogs_mm = _make_dogs_multimesh(c)
	_build_npc_ropes(c)
	before_step()


func before_step() -> void:
	if _world == null or _world.crowd == null:
		return
	var c := _world.crowd
	_prev_pos = c.pos.duplicate()
	_prev_dog = c.dog_pos.duplicate()
	for k in c.ropes.size():
		_prev_rope[k] = c.ropes[k].points.duplicate()


func draw(alpha: float) -> void:
	if _world == null or _world.crowd == null:
		return
	var c := _world.crowd
	for i in c.size():
		var p := _prev_pos[i].lerp(c.pos[i], alpha)
		var xf := Transform3D(Basis.IDENTITY, p + Vector3(0.0, CrowdSim.HUMAN_HEIGHT * 0.5, 0.0))
		_humans_mm.set_instance_transform(i, xf)
	for di in _dog_indices.size():
		var wi := _dog_indices[di]
		var dp := _prev_dog[wi].lerp(c.dog_pos[wi], alpha)
		var f := c.dog_facing[wi]
		var flat := Vector3(f.x, 0.0, f.z)
		var b := (
			Basis.looking_at(flat.normalized(), Vector3.UP)
			if flat.length_squared() > 1e-6
			else Basis.IDENTITY
		)
		var rot := b * Basis(Vector3.RIGHT, PI * 0.5)
		_dogs_mm.set_instance_transform(di, Transform3D(rot, dp + Vector3(0.0, 0.27, 0.0)))
	for k in c.ropes.size():
		_draw_rope(k, c.ropes[k], alpha)


func _make_humans_multimesh(c: CrowdSim) -> MultiMesh:
	var inst := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var cap := CapsuleMesh.new()
	cap.radius = CrowdSim.HUMAN_RADIUS
	cap.height = CrowdSim.HUMAN_HEIGHT
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.75
	cap.material = mat
	mm.mesh = cap
	mm.instance_count = c.size()
	for i in c.size():
		var col := WALKER_COLOR if c.is_walker[i] == 1 else PED_COLORS[i % PED_COLORS.size()]
		mm.set_instance_color(i, col)
	inst.multimesh = mm
	add_child(inst)
	return mm


func _make_dogs_multimesh(c: CrowdSim) -> MultiMesh:
	_dog_indices.clear()
	for i in c.size():
		if c.is_walker[i] == 1:
			_dog_indices.append(i)
	var inst := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var cap := CapsuleMesh.new()
	cap.radius = CrowdSim.DOG_RADIUS
	cap.height = 0.7
	var mat := StandardMaterial3D.new()
	mat.albedo_color = NPC_DOG_COLOR
	mat.roughness = 0.7
	cap.material = mat
	mm.mesh = cap
	mm.instance_count = _dog_indices.size()
	inst.multimesh = mm
	add_child(inst)
	return mm


func _build_npc_ropes(c: CrowdSim) -> void:
	var rings := RopeView.ring_count(RopeSim.N)
	_center.resize(rings)
	_pos.resize(rings * TUBE_SIDES)
	_nor.resize(rings * TUBE_SIDES)
	_idx = RopeView.tube_index(rings, TUBE_SIDES)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = NPC_ROPE_COLOR
	mat.roughness = 0.65
	for k in c.ropes.size():
		_prev_rope.append(c.ropes[k].points.duplicate())
		var mesh := ArrayMesh.new()
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		add_child(mi)
		_rope_meshes.append(mesh)


func _draw_rope(k: int, rope: RopeSim, alpha: float) -> void:
	var pts := PackedVector3Array()
	pts.resize(RopeSim.N)
	for j in RopeSim.N:
		pts[j] = _prev_rope[k][j].lerp(rope.points[j], alpha)
	RopeView.sample_catmull_rom(pts, _center)
	RopeView.write_tube(_center, ROPE_RADIUS, _pos, _nor)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _pos
	arrays[Mesh.ARRAY_NORMAL] = _nor
	arrays[Mesh.ARRAY_INDEX] = _idx
	var mesh := _rope_meshes[k]
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
