class_name SeaSwimmers
extends Node3D
## People in the sea where one may swim (docs/specs/swimming.md): most do lengths
## along the shore, some stand up to their necks and talk. Dressed for it by
## crowd_body.gdshader. They keep out of everybody's way. Drawing only.

const EVERY := 13.0  # m of shore each
const MOST := 18
const END := 5.0  # m from the end of a zone
const DEEP := Vector2(11.5, 20.5)  # m out from the shore
const LENGTH := Vector2(7.0, 15.0)  # m
const PACE := Vector2(0.55, 0.85)  # m/s
const STROKES := 0.62  # turns of the arms a second
const TALKERS := 5  # every so many, a group of three
const RING := 0.75  # m
const NECK := 1.13  # m up their body, where the water is on who stands
const PRONE := 0.24  # rad, head over heels
const ROOM := 2.0  # m they keep
const NEAR := 26.0  # m, past it a coarser body
const DRAWN := 110.0

var sea_view: SwimView
var at := PackedVector3Array()  # where each is, on the surface
var _sea: SwimSea
var _mid := PackedVector3Array()
var _half := PackedFloat32Array()  # m either way; 0 stands about
var _pace := PackedFloat32Array()
var _face := PackedFloat32Array()
var _aside := PackedVector3Array()
var _due := PackedFloat32Array()
var _bodies: MultiMesh
var _far: MultiMesh
var _time := 0.0


func bind(world: SimWorld) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_sea = world.solid_grid.sea
	at = PackedVector3Array()
	_mid = PackedVector3Array()
	_half = PackedFloat32Array()
	_pace = PackedFloat32Array()
	_face = PackedFloat32Array()
	var walk := world.mission.mission if world.mission != null else null
	visible = _sea != null and (walk == null or (walk.light != "night" and walk.weather != "rain"))
	if not visible:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 1887
	for zone in _sea.zones:
		var x := zone.x + END + EVERY * 0.5
		while x < zone.y - END and _mid.size() < MOST:
			_put(x + rng.randf_range(-3.0, 3.0), zone, rng)
			x += EVERY
	at = _mid.duplicate()
	_aside = PackedVector3Array()
	_aside.resize(at.size())
	_due = PackedFloat32Array()
	_due.resize(at.size())
	_bodies = CrowdBodies.multimesh(CrowdBodies.person_mesh(), at.size())
	_far = CrowdBodies.multimesh(CrowdBodies.shade_mesh(false), at.size())
	for mm: MultiMesh in [_bodies, _far]:
		var inst := CrowdBodies.drawn(mm, false)
		var m := CrowdBodies.material(false)
		m.set_shader_parameter("bathing", true)
		inst.material_override = m
		add_child(inst)


func _put(x: float, zone: Vector2, rng: RandomNumberGenerator) -> void:
	var z := _sea.shore + rng.randf_range(DEEP.x, DEEP.y)
	if _mid.size() % TALKERS == TALKERS - 2:
		for k in 3:
			var a := TAU * k / 3.0 + rng.randf_range(-0.3, 0.3)
			_mid.append(Vector3(x + cos(a) * RING, _sea.level, z + sin(a) * RING))
			_half.append(0.0)
			_pace.append(0.0)
			_face.append(atan2(cos(a), sin(a)))
		return
	var half := rng.randf_range(LENGTH.x, LENGTH.y) * 0.5
	_mid.append(Vector3(clampf(x, zone.x + half + 1.0, zone.y - half - 1.0), _sea.level, z))
	_half.append(half)
	_pace.append(rng.randf_range(PACE.x, PACE.y))
	_face.append(0.0)


func draw(dt: float, others: PackedVector3Array) -> void:
	if not visible or others.is_empty():
		return
	_time += dt
	var near := 0
	var far := 0
	for i in at.size():
		var off := _swum(i)
		var want := Vector3.ZERO
		for o in others:
			var from := (_mid[i] + off - o) * Vector3(1.0, 0.0, 1.0)
			if from.length() < ROOM * 1.6:
				var side := 1.0 if from.z >= 0.0 else -1.0
				want += Vector3(0.0, 0.0, side * (ROOM * 1.6 - absf(from.z)))
		_aside[i] = _aside[i].lerp(want.limit_length(ROOM * 1.6), 1.0 - exp(-2.2 * dt))
		at[i] = _mid[i] + off + _aside[i]
		var away := at[i].distance_to(others[0])
		if away > DRAWN:
			continue
		var pose := _pose(i)
		var swing := 1.0 if _half[i] > 0.0 else CrowdBodies.CHATTING
		var mask := CrowdBodies.outfit_mask(i + 300, false)
		for off_land: int in [
			CrowdBodies.Feature.PHONE,
			CrowdBodies.Feature.BAG,
			CrowdBodies.Feature.SKIRT,
			CrowdBodies.Feature.GLASSES
		]:
			mask &= ~(1 << off_land)
		var who := CrowdBodies.seed_of(i + 300, false)
		var data := CrowdBodies.pack(who, mask, _time * STROKES * TAU + i * 1.7, swing)
		if away < NEAR:
			_bodies.set_instance_transform(near, pose)
			_bodies.set_instance_custom_data(near, data)
			near += 1
		else:
			_far.set_instance_transform(far, pose)
			_far.set_instance_custom_data(far, data)
			far += 1
		_due[i] -= dt
		if _due[i] <= 0.0 and away < NEAR and sea_view != null:
			_due[i] = 0.7 if _half[i] > 0.0 else 1.9
			sea_view.ring(at[i])
	_bodies.visible_instance_count = near
	_far.visible_instance_count = far


## How far along its length swimmer `i` is, there and back.
func _swum(i: int) -> Vector3:
	if _half[i] <= 0.0:
		return Vector3.ZERO
	var way := pingpong(_time * _pace[i] + i * 4.1, _half[i] * 2.0) - _half[i]
	return Vector3(way, 0.0, 0.0)


## Lying along the way they go, or upright with the water at their neck.
func _pose(i: int) -> Transform3D:
	var bob := 0.03 * sin(_time * 1.9 + i * 2.3)
	var size := CrowdBodies.build(i + 300, false)
	if _half[i] <= 0.0:
		var turn := Basis(Vector3.UP, _face[i])
		return Transform3D(turn.scaled_local(size), at[i] + Vector3.UP * (bob - NECK * size.y))
	var turns := _time * _pace[i] + i * 4.1
	var way := 1.0 if fposmod(turns, _half[i] * 4.0) < _half[i] * 2.0 else -1.0
	var ahead := Vector3(way * cos(PRONE), sin(PRONE), 0.0)
	var back := Vector3(-way * sin(PRONE), cos(PRONE), 0.0)
	var lying := Basis(ahead.cross(back), ahead, back)
	var neck := at[i] + Vector3.UP * (bob - 0.02)
	return Transform3D(lying.scaled_local(size), neck - ahead * NECK * size.y)
