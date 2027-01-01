class_name WaitingDog
extends Node3D
## A dog out on her own in a barri, until you meet her and after
## (docs/specs/meeting-dogs.md): sits with the leash she slipped lying behind
## her, gets up and wags when a dog comes near, and dances when they meet.
## Drawing only.

const SEE := 6.5  # m, where she gets up and turns to you
const DRAWN := 60.0  # m, farther than this she is not drawn
const TURN := 4.0  # 1/s
const ROOM := 1.0  # m she keeps from a dog who comes too close
const ASIDE := 1.1  # m she will go from her place for it
const STEP := 2.4  # m/s
const BACK := 0.8  # m/s, returning to it
const GIRTH := 0.28  # m, what she keeps from walls
const HEIGHT := 0.6  # m
const DANCE := 1.4  # s
const DANCE_SPEED := 2.6
const NECK_MOST := 0.7  # rad
const LEASH_RADIUS := 0.011
const RINGS := 26
## Where her leash lies, from her feet as she first sat: behind and aside.
const TRAIL: Array[Vector3] = [
	Vector3(0.22, 0.0, 0.12),
	Vector3(0.5, 0.0, 0.42),
	Vector3(0.2, 0.0, 0.78),
	Vector3(-0.28, 0.0, 0.92),
	Vector3(-0.42, 0.0, 1.28)
]
const REEL := Vector3(0.16, 0.09, 0.045)  # m, the handle nobody is holding

var breed := ""
var body: DogBody
var _walls: Array[Solid] = []
var _rest := 0.0  # rad, the way she faces when nobody is near
var _dance := 0.0
var _trail := PackedVector3Array()
var _mesh := ArrayMesh.new()
var _pos := PackedVector3Array()
var _nor := PackedVector3Array()
var _index := PackedInt32Array()
var _mat: StandardMaterial3D


## Sits breed `id` at `at`, facing `toward`, among `solids`.
func seat(id: String, at: Vector3, toward: Vector3, solids: Array[Solid] = []) -> void:
	for s in solids:
		if Collide.gap(s, at) < ASIDE + 1.0:
			_walls.append(s)
	breed = id
	position = at
	_rest = atan2(at.x - toward.x, at.z - toward.z)
	body = DogBody.new()
	add_child(body)
	body.build(id)
	body.rotation.y = _rest
	var colors: Color = DogBreeds.breed(id)["collar"]
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = colors
	_mat.roughness = 0.6
	var line := MeshInstance3D.new()
	line.mesh = _mesh
	add_child(line)
	var turn := Basis(Vector3.UP, _rest)
	for p in TRAIL:
		_trail.append(turn * p + Vector3.UP * LEASH_RADIUS)
	var reel := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = REEL
	reel.mesh = box
	reel.material_override = _mat
	reel.position = _trail[-1] + Vector3.UP * REEL.z * 0.5
	reel.rotation = Vector3(PI * 0.5, _rest + 0.6, 0.0)
	add_child(reel)
	_index = RopeView.tube_index(RINGS, RopeView.SIDES)
	_pos.resize(RINGS * RopeView.SIDES)
	_nor.resize(_pos.size())
	# she has been here a while
	for _i in 90:
		body.tick(0.1)
	_lay_leash()


## They have met, and she is pleased about it.
func dance() -> void:
	_dance = DANCE


func update(dt: float, dogs: PackedVector3Array) -> void:
	if body == null or not visible:
		return
	var near := INF
	var to := Vector3.ZERO
	for d in dogs:
		var off := d - position
		off.y = 0.0
		if off.length() < near:
			near = off.length()
			to = off
	if near > DRAWN:
		return
	body.alert = near < SEE
	var want := atan2(-to.x, -to.z) if body.alert else _rest
	var off_by := angle_difference(body.rotation.y, want)
	body.rotation.y += off_by * (1.0 - exp(-TURN * dt))
	_dance = maxf(_dance - dt, 0.0)
	body.speed = maxf(_give_way(to, near, dt), DANCE_SPEED if _dance > 0.0 else 0.0)
	body.tick(dt)
	if body.alert:
		body.neck.rotation.y += clampf(off_by, -NECK_MOST, NECK_MOST) * 0.5
	_lay_leash()


## Steps back and round from a dog on top of her, and returns to her place
## after; how fast she moved. The walk's dogs are not stopped by her.
func _give_way(to: Vector3, near: float, dt: float) -> float:
	if dt <= 0.0:
		return 0.0
	var was := body.position
	var off := Vector3(was.x - to.x, 0.0, was.z - to.z)
	var gap := off.length()
	var p := was
	if gap < ROOM:
		var out := off / gap if gap > 0.01 else Basis(Vector3.UP, _rest) * Vector3.BACK
		p += (out + Vector3(-out.z, 0.0, out.x) * 0.6).normalized() * minf(STEP * dt, ROOM - gap)
		p = p.limit_length(ASIDE)
	elif near > ROOM * 1.6:
		p = p.move_toward(Vector3.ZERO, BACK * dt)
	var clear := Collide.push_out(_walls, position + p, GIRTH, HEIGHT) - position
	body.position = Vector3(clear.x, 0.0, clear.z)
	return body.position.distance_to(was) / dt


## From her collar down to where it lies.
func _lay_leash() -> void:
	var clip := body.clip_leash(_trail[0])
	var pts := PackedVector3Array([clip, clip.lerp(_trail[0], 0.6) + Vector3.DOWN * 0.08])
	pts[1].y = maxf(pts[1].y, LEASH_RADIUS)
	pts.append_array(_trail)
	var center := PackedVector3Array()
	center.resize(RINGS)
	RopeView.sample_catmull_rom(pts, center)
	for i in center.size():
		center[i].y = maxf(center[i].y, LEASH_RADIUS)
	body.wear_leash(center, LEASH_RADIUS)
	RopeView.write_tube(center, LEASH_RADIUS, _pos, _nor)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _pos
	arrays[Mesh.ARRAY_NORMAL] = _nor
	arrays[Mesh.ARRAY_INDEX] = _index
	_mesh.clear_surfaces()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_mesh.surface_set_material(0, _mat)
