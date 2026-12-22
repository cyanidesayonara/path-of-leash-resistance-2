class_name CrowdView
extends Node3D
## Pedestrians and NPC dog walkers (docs/specs/people.md): every person in
## one MultiMesh and every NPC dog in a second (two draw calls for twenty
## walkers, and as many for their shadows), dressed and walked by
## `crowd_body.gdshader` from per-instance data (`CrowdBodies`), plus one
## tube mesh per NPC walker leash.

const NPC_ROPE_COLOR := Color("#e26d5c")
const ROPE_RADIUS := 0.014
const TUBE_SIDES := 6
## What people say to a dog like that, here.
const COOS: Array[String] = ["Que maca!", "Awww.", "Hola, bonica!"]
const SAY_HEIGHT := 1.85  # m
const SAY_TIME := 1.8  # s
const BOW_RATE := 3.0  # 1/s, down to her and up again
const SWING_EASE := 0.25  # per tick, toward walking or standing

var _world: SimWorld
var _humans_mm: MultiMesh
var _dogs_mm: MultiMesh
## Their coarse twins, which cast the shadows.
var _humans_shade: MultiMesh
var _dogs_shade: MultiMesh
var _dog_indices: PackedInt32Array = []
var _prev_pos: PackedVector3Array = []
var _prev_dog: PackedVector3Array = []
var _prev_rope: Array[PackedVector3Array] = []
## Gait per person and per dog: phase (rad) and swing (rad), advanced by the
## distance drawn, so a stopped walker stands still.
var _phase := PackedFloat32Array()
var _swing := PackedFloat32Array()
var _drawn := PackedVector3Array()
var _dog_phase := PackedFloat32Array()
var _dog_swing := PackedFloat32Array()
var _dog_drawn := PackedVector3Array()
var _bow := PackedFloat32Array()
var _mask := PackedInt32Array()
var _says: Label3D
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
	_humans_shade = _shade_of(_humans_mm, false)
	_dogs_shade = _shade_of(_dogs_mm, true)
	_build_npc_ropes(c)
	before_step()


func before_step() -> void:
	if _world == null or _world.crowd == null:
		return
	var c := _world.crowd
	# Walking or standing is judged once a tick, from the last tick's move:
	# judged per frame it read as standing whenever frames outran ticks.
	for i in mini(_prev_pos.size(), _swing.size()):
		var on := _flat(c.pos[i] - _prev_pos[i]) > SimClock.DT * 0.2
		var bent := 1.0 if c.minds.mind[i] == CrowdMinds.Mind.COOING else 0.0
		_bow[i] = move_toward(_bow[i], bent, BOW_RATE * SimClock.DT)
		_swing[i] = lerpf(_swing[i], CrowdBodies.SWING if on else 0.0, SWING_EASE)
	for di in _dog_indices.size():
		var wi := _dog_indices[di]
		if wi < _prev_dog.size():
			var on := _flat(c.dog_pos[wi] - _prev_dog[wi]) > SimClock.DT * 0.2
			_dog_swing[di] = lerpf(_dog_swing[di], CrowdBodies.DOG_SWING if on else 0.0, SWING_EASE)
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
		var look := _facing(c.facing[i])
		var size := CrowdBodies.build(i, false)
		var at := Transform3D(look.scaled_local(size), p)
		_humans_mm.set_instance_transform(i, at)
		_humans_shade.set_instance_transform(i, at)
		_walk(_humans_mm, _humans_shade, i, p, false)
	for di in _dog_indices.size():
		var wi := _dog_indices[di]
		var dp := _prev_dog[wi].lerp(c.dog_pos[wi], alpha)
		var size := CrowdBodies.build(wi, true)
		var look := _facing(c.dog_facing[wi]).scaled_local(size)
		_dogs_mm.set_instance_transform(di, Transform3D(look, dp))
		_dogs_shade.set_instance_transform(di, Transform3D(look, dp))
		_walk(_dogs_mm, _dogs_shade, di, dp, true)
	_draw_says(c)
	for k in c.ropes.size():
		_draw_rope(k, c.ropes[k], alpha)


## One of those bent over her says so, and then the next.
func _draw_says(c: CrowdSim) -> void:
	var bent := PackedInt32Array()
	for i in c.size():
		if _bow[i] > 0.5:
			bent.append(i)
	if _says == null:
		if bent.is_empty():
			return
		_says = _say()
	_says.visible = not bent.is_empty()
	if not bent.is_empty():
		var turn := floori(_world.tick * SimClock.DT / SAY_TIME)
		var i := bent[turn % bent.size()]
		_says.text = COOS[(turn + i) % COOS.size()]
		_says.position = c.pos[i] + Vector3.UP * SAY_HEIGHT


func _say() -> Label3D:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = CapsuleView.BUBBLE_FONT
	l.outline_size = CapsuleView.BUBBLE_OUTLINE
	l.pixel_size = CapsuleView.BUBBLE_PIXEL * 0.8
	l.modulate = Color("#ffc2d8")
	l.outline_modulate = CapsuleView.BUBBLE_OUTLINE_COLOR
	add_child(l)
	return l


## A person's gait as (phase, swing) in radians, for tests: a headless run
## keeps no MultiMesh custom data to read back.
func gait_of(i: int) -> Vector2:
	return Vector2(_phase[i], _swing[i])


## Advances one instance's gait phase by the distance it moved since the
## last frame and hands the shader its phase, swing, outfit and features.
## Packed arrays are copied into calls, so this writes the members itself.
func _walk(mm: MultiMesh, shade: MultiMesh, i: int, p: Vector3, dog: bool) -> void:
	var last := _dog_drawn[i] if dog else _drawn[i]
	var moved := _flat(p - last)
	if moved > 0.5:
		moved = 0.0
	var stride := CrowdBodies.DOG_STRIDE if dog else CrowdBodies.STRIDE
	var phase := (_dog_phase[i] if dog else _phase[i]) + moved / stride * TAU
	phase = fmod(phase, TAU * 64.0)
	var swing := _dog_swing[i] if dog else _swing[i]
	if dog:
		_dog_drawn[i] = p
		_dog_phase[i] = phase
	else:
		_drawn[i] = p
		_phase[i] = phase
	var custom := mm.get_instance_custom_data(i)
	var features := custom.a
	if not dog:
		features = _mask[i] + 128 * roundi(_bow[i] * 15.0)
	var gait := Color(phase, swing, custom.b, features)
	mm.set_instance_custom_data(i, gait)
	shade.set_instance_custom_data(i, gait)


static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


static func _facing(f: Vector3) -> Basis:
	var flat := Vector3(f.x, 0.0, f.z)
	if flat.length_squared() < 1e-6:
		return Basis.IDENTITY
	return Basis.looking_at(flat.normalized(), Vector3.UP)


func _make_humans_multimesh(c: CrowdSim) -> MultiMesh:
	var mm := _multimesh(CrowdBodies.person_mesh(), c.size())
	for i in c.size():
		var mask := CrowdBodies.outfit_mask(i, c.is_walker[i] == 1)
		mm.set_instance_custom_data(i, Color(0.0, 0.0, float(i * 7 + 3), float(mask)))
		_drawn.append(c.pos[i])
		_mask.append(mask)
	_bow.resize(c.size())
	_phase.resize(c.size())
	_swing.resize(c.size())
	return mm


func _make_dogs_multimesh(c: CrowdSim) -> MultiMesh:
	_dog_indices.clear()
	for i in c.size():
		if c.is_walker[i] == 1:
			_dog_indices.append(i)
	var mm := _multimesh(CrowdBodies.dog_mesh(), _dog_indices.size())
	for di in _dog_indices.size():
		var wi := _dog_indices[di]
		mm.set_instance_custom_data(di, Color(0.0, 0.0, float(wi * 5 + 1), 0.0))
		_dog_drawn.append(c.dog_pos[wi])
	_dog_phase.resize(_dog_indices.size())
	_dog_swing.resize(_dog_indices.size())
	return mm


func _shade_of(mm: MultiMesh, dog: bool) -> MultiMesh:
	const ONLY := GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return _multimesh(CrowdBodies.shade_mesh(dog), mm.instance_count, ONLY)


func _multimesh(
	mesh: Mesh, count: int, cast := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
) -> MultiMesh:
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
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.cast_shadow = cast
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
