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
const ENDS := 6  # points at either end of a leash that lead to collar and hand
const NEAR := 15.0  # m within which somebody is drawn in full
const DUCKS := 0.8  # of a bow, under a leash or finding their feet
const HOP := 0.13  # m, over one
const SWING_EASE := 0.25  # per tick, toward walking or standing

var _world: SimWorld
var _humans_mm: MultiMesh
## Those too far off for their eyelids to show: the coarse twin, dressed.
var _humans_far: MultiMesh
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
var _who := PackedInt32Array()
var _seen := PackedByteArray()
var _idle := PackedByteArray()  # ticks each has stood still
var _size := PackedVector3Array()
var _dog_mask := PackedInt32Array()
## Where each stands, as drawn: reading it back from a MultiMesh is slow.
var _at: Array[Transform3D] = []
var _dog_at: Array[Transform3D] = []
var _says: Speech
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
	_humans_far = _multimesh(CrowdBodies.shade_mesh(false), c.size())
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
		_idle[i] = (
			0 if _flat(c.pos[i] - _prev_pos[i]) > SimClock.DT * 0.2 else mini(_idle[i] + 1, 9)
		)
		var on := _idle[i] < CrowdStroll.FAR_STEP  # the far ones move every so many ticks
		var bent := 1.0 if c.minds.mind[i] == CrowdMinds.Mind.COOING else 0.0
		if c.leash.passes(i) and (c.leash.reeling(i) or c.leash.high[i] == 1):
			bent = DUCKS
		if c.still[i] == CrowdSim.Still.SITS:
			_swing[i] = CrowdBodies.SEATED
			continue
		var idle := CrowdBodies.CHATTING if c.still[i] == CrowdSim.Still.STANDS else 0.0
		_bow[i] = move_toward(_bow[i], bent, BOW_RATE * SimClock.DT)
		_swing[i] = lerpf(_swing[i], CrowdBodies.SWING if on else idle, SWING_EASE)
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
	var eyes := _eyes()
	var seen := InView.of(self)
	var on_web := WebPerf.is_web()
	var phone := WebPerf.is_phone()
	var near_d := WebPerf.crowd_near_dist(on_web, phone)
	var near_sq := near_d * near_d
	var max_d := WebPerf.crowd_max_dist(on_web, phone)
	var max_sq := max_d * max_d
	var near := 0
	var far := 0
	var shades := 0
	for i in c.size():
		var p := _prev_pos[i].lerp(c.pos[i], alpha)
		var visible_here := seen.sees(p)
		if visible_here and max_sq > 0.0:
			visible_here = _within(p, eyes, max_sq)
		_seen[i] = 1 if visible_here else 0
		if not visible_here:
			_at[i] = Transform3D(Basis.IDENTITY, p)
			_drawn[i] = p
			continue
		var look := _facing(c.facing[i])
		var size := _size[i]
		if c.still[i] == CrowdSim.Still.SITS:
			p.y -= CrowdBodies.SEAT_DROP * size.y
		elif c.leash.over[i] > 0.0 and c.leash.high[i] == 0:
			p.y += HOP * sin(PI * c.leash.over[i] / CrowdLeash.OVER)
		var at := Transform3D(look.scaled_local(size), p)
		_at[i] = at
		var gait := _walk(i, p, false)
		if seen.shades(p):
			_humans_shade.set_instance_transform(shades, at)
			_humans_shade.set_instance_custom_data(shades, gait)
			shades += 1
		if _within(p, eyes, near_sq):
			_humans_mm.set_instance_transform(near, at)
			_humans_mm.set_instance_custom_data(near, gait)
			near += 1
		else:
			_humans_far.set_instance_transform(far, at)
			_humans_far.set_instance_custom_data(far, gait)
			far += 1
	_humans_mm.visible_instance_count = near
	_humans_far.visible_instance_count = far
	_humans_shade.visible_instance_count = shades
	var dogs := 0
	for di in _dog_indices.size():
		var wi := _dog_indices[di]
		var dp := _prev_dog[wi].lerp(c.dog_pos[wi], alpha)
		var size := CrowdBodies.build(wi, true)
		var look := _facing(c.dog_facing[wi]).scaled_local(size)
		_dog_at[di] = Transform3D(look, dp)
		var gait := _walk(di, dp, true)
		if not seen.sees(dp):
			continue
		_dogs_mm.set_instance_transform(dogs, _dog_at[di])
		_dogs_shade.set_instance_transform(dogs, _dog_at[di])
		_dogs_mm.set_instance_custom_data(dogs, gait)
		_dogs_shade.set_instance_custom_data(dogs, gait)
		dogs += 1
	_dogs_mm.visible_instance_count = dogs
	_dogs_shade.visible_instance_count = dogs
	_draw_says(c)
	for k in c.ropes.size():
		if _seen[_dog_indices[k]] == 1:
			_draw_rope(k, c.ropes[k], alpha)


## Where everybody stands, as drawn.
func places() -> Array[Transform3D]:
	return _at


func sits(i: int) -> bool:
	return _world.crowd.still[i] == CrowdSim.Still.SITS


## Whether a camera may see them, and how much higher than the mesh's their hands are.
func in_sight(i: int) -> bool:
	return _seen[i] == 1


func lift(i: int) -> float:
	return CrowdBodies.lift(_who[i])


## Where the crowd is seen up close from: the cameras, and each dog, whom the
## second player's camera is never far from.
func _eyes() -> PackedVector3Array:
	var out := PackedVector3Array()
	for d in _world.dogs:
		out.append(d.position)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != null:
		out.append(cam.global_position)
	return out


static func _within(p: Vector3, eyes: PackedVector3Array, dist_sq: float) -> bool:
	for e in eyes:
		if p.distance_squared_to(e) < dist_sq:
			return true
	return false


## One of those bent over her says so, and then the next.
func _draw_says(c: CrowdSim) -> void:
	var bent := PackedInt32Array()
	for i in c.size():
		if _bow[i] > 0.5:
			bent.append(i)
	if _says == null:
		if bent.is_empty():
			return
		_says = Speech.open(self, Speech.Kind.SAY)
	_says.visible = not bent.is_empty()
	if not bent.is_empty():
		var turn := floori(_world.tick * SimClock.DT / SAY_TIME)
		var i := bent[turn % bent.size()]
		_says.text = COOS[(turn + i) % COOS.size()]
		_says.position = c.pos[i] + Vector3.UP * SAY_HEIGHT


## A person's gait as (phase, swing) in radians, for tests: a headless run
## keeps no MultiMesh custom data to read back.
func gait_of(i: int) -> Vector2:
	return Vector2(_phase[i], _swing[i])


## Advances one instance's gait phase by the distance it moved since the
## last frame. What the shader reads of it: phase, swing, outfit, features.
## Packed arrays are copied into calls, so this writes the members itself.
func _walk(i: int, p: Vector3, dog: bool) -> Color:
	var last := _dog_drawn[i] if dog else _drawn[i]
	var moved := _flat(p - last)
	if moved > 0.5:
		moved = 0.0
	var stride := CrowdBodies.DOG_STRIDE if dog else CrowdBodies.STRIDE
	var phase := (_dog_phase[i] if dog else _phase[i]) + moved / stride * TAU
	var swing := _dog_swing[i] if dog else _swing[i]
	if dog:
		_dog_drawn[i] = p
		_dog_phase[i] = phase
	else:
		_drawn[i] = p
		_phase[i] = phase
	if dog:
		var who := CrowdBodies.seed_of(_dog_indices[i], true)
		return CrowdBodies.pack(who, _dog_mask[i], phase, swing)
	return CrowdBodies.pack(_who[i], _mask[i], phase, swing, _bow[i])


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
		var role := c.role[i] as CrowdParty.Role
		var mask := CrowdBodies.outfit_mask(i, c.is_walker[i] == 1, role)
		_who.append(CrowdBodies.seed_in(i, role))
		mm.set_instance_custom_data(i, CrowdBodies.pack(_who[i], mask, 0.0, 0.0))
		_drawn.append(c.pos[i])
		_mask.append(mask)
		_size.append(CrowdBodies.stature(i, role))
	_at.resize(c.size())
	_seen.resize(c.size())
	_idle.resize(c.size())
	_idle.fill(9)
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
		var mask := CrowdBodies.dog_mask(wi)
		mm.set_instance_custom_data(
			di, CrowdBodies.pack(CrowdBodies.seed_of(wi, true), mask, 0.0, 0.0)
		)
		_dog_mask.append(mask)
		_dog_drawn.append(c.dog_pos[wi])
	_dog_at.resize(_dog_indices.size())
	_dog_phase.resize(_dog_indices.size())
	_dog_swing.resize(_dog_indices.size())
	return mm


func _shade_of(mm: MultiMesh, dog: bool) -> MultiMesh:
	return _multimesh(CrowdBodies.shade_mesh(dog), mm.instance_count, true)


func _multimesh(mesh: Mesh, count: int, shade := false) -> MultiMesh:
	var mm := CrowdBodies.multimesh(mesh, count)
	add_child(CrowdBodies.drawn(mm, shade))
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


## Where a leash is drawn from and to: the dog's own collar and the hand held
## out for it. The sim's ends are on nobody in particular.
func leash_ends(k: int) -> PackedVector3Array:
	var i := _dog_indices[k]
	var hand := CrowdBodies.HAND + Vector3.UP * lift(i)
	return [_dog_at[k] * CrowdBodies.DOG_COLLAR, _at[i] * hand]


func _draw_rope(k: int, rope: RopeSim, alpha: float) -> void:
	var pts := PackedVector3Array()
	pts.resize(RopeSim.N)
	for j in RopeSim.N:
		pts[j] = _prev_rope[k][j].lerp(rope.points[j], alpha)
	var ends := leash_ends(k)
	var dog := ends[0] - pts[0]
	var hand := ends[1] - pts[RopeSim.N - 1]
	for j in ENDS:
		var share := 1.0 - float(j) / ENDS
		pts[j] += dog * share
		pts[RopeSim.N - 1 - j] += hand * share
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
