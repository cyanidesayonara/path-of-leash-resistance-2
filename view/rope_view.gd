class_name RopeView
extends Node3D
## Each leash as one tube mesh (docs/specs/rope.md, Drawing it), ported from
## the walk's ropeTube.ts: a Catmull-Rom curve through the rope's points,
## swept by a small ring with parallel-transport frames, rewritten every
## frame into one ArrayMesh surface. Reads the sim and never writes it.
## Heights until rope height (backlog 15): collar to hand, sagging by slack.

const SIDES := 6
const RADIUS := 0.018  # m
const RINGS_PER_SEGMENT := 2
const COLORS: Array[Color] = [Color("#ffb020"), Color("#1fc9b7")]  # saffron, turquoise
## The collar: ahead of the dog's centre along her facing, and up.
const COLLAR_FORWARD := 0.3  # m
const COLLAR_HEIGHT := 0.35  # m
## Points from the dog end that bend out from her centre to her collar.
const COLLAR_BEND := 6
const SAG_BASE := 0.15  # m of sag in a rope just short of taut
const SAG_SLACK := 0.32  # extra sag per metre of slack
const GROUND_LIFT := 0.02  # m

var _world: SimWorld
var _meshes: Array[MeshInstance3D] = []
var _prev: Array[PackedVector3Array] = []
var _prev_dog: PackedVector3Array = []
var _prev_facing: PackedVector3Array = []
var _prev_hand: PackedVector3Array = []
var _prev_taut: PackedFloat64Array = []
var _prev_stretch: PackedFloat64Array = []
## The surface arrays, built once; only the vertex and normal arrays change.
var _arrays := []
var _index := PackedInt32Array()
var _ctl := PackedVector3Array()
var _center := PackedVector3Array()
var _pos := PackedVector3Array()
var _nor := PackedVector3Array()


func bind(world: SimWorld) -> void:
	_world = world
	var rings := ring_count(RopeSim.N)
	_index = tube_index(rings, SIDES)
	_ctl.resize(RopeSim.N)
	_center.resize(rings)
	_pos.resize(rings * SIDES)
	_nor.resize(rings * SIDES)
	_arrays.resize(Mesh.ARRAY_MAX)
	_arrays[Mesh.ARRAY_INDEX] = _index
	for i in world.ropes.size():
		var mi := MeshInstance3D.new()
		mi.mesh = ArrayMesh.new()
		var m := StandardMaterial3D.new()
		m.albedo_color = COLORS[i % COLORS.size()]
		m.roughness = 0.6
		mi.material_override = m
		add_child(mi)
		_meshes.append(mi)
	before_step()


## Call before each sim step: remembers where every rope was.
func before_step() -> void:
	_prev.clear()
	_prev_dog.clear()
	_prev_facing.clear()
	_prev_hand.clear()
	_prev_taut.clear()
	_prev_stretch.clear()
	for i in _world.ropes.size():
		_prev.append(_world.ropes[i].points.duplicate())
		_prev_dog.append(_world.dogs[i].position)
		_prev_facing.append(_world.dogs[i].facing)
		_prev_hand.append(_world.humans[i].hand())
		_prev_taut.append(_world.ropes[i].taut)
		_prev_stretch.append(_world.ropes[i].stretch)


func draw(alpha: float) -> void:
	for i in _world.ropes.size():
		_draw_rope(i, alpha)


func _draw_rope(i: int, alpha: float) -> void:
	var rope := _world.ropes[i]
	var dog := _prev_dog[i].lerp(_world.dogs[i].position, alpha)
	var facing := _prev_facing[i].slerp(_world.dogs[i].facing, alpha)
	var hand := _prev_hand[i].lerp(_world.humans[i].hand(), alpha)
	var taut := lerpf(_prev_taut[i], rope.taut, alpha)
	var collar := dog + facing * COLLAR_FORWARD + Vector3.UP * COLLAR_HEIGHT
	var slack := clampf(1.0 - lerpf(_prev_stretch[i], rope.stretch, alpha), 0.0, 1.0)
	var last := RopeSim.N - 1
	for k in RopeSim.N:
		var t := float(k) / last
		var p := _prev[i][k].lerp(rope.points[k], alpha)
		var to_collar := 1.0 - float(k) / COLLAR_BEND if k < COLLAR_BEND else 0.0
		var x := p.x + (collar.x - dog.x) * to_collar
		var z := p.z + (collar.z - dog.z) * to_collar
		if k == 0:
			x = collar.x
			z = collar.z
		elif k == last:
			x = hand.x
			z = hand.z
		var base := lerpf(collar.y, hand.y, t)
		var sag := sin(PI * t) * (SAG_BASE + slack * rope.rest * SAG_SLACK) * (1.0 - taut)
		var ground := lerpf(dog.y, _world.humans[i].position.y, t) + GROUND_LIFT
		_ctl[k] = Vector3(x, maxf(ground, base - sag), z)
	sample_catmull_rom(_ctl, _center)
	write_tube(_center, RADIUS, _pos, _nor)
	_arrays[Mesh.ARRAY_VERTEX] = _pos
	_arrays[Mesh.ARRAY_NORMAL] = _nor
	# A rebuilt surface: about 280 vertices, well under 0.1 ms (the rope
	# research). Updating vertex regions in place waits on Godot's packed
	# vertex layout being checked.
	var mesh := _meshes[i].mesh as ArrayMesh
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays)


## Rings for n control points: two a segment, so the tube passes every point.
static func ring_count(n: int) -> int:
	return RINGS_PER_SEGMENT * (n - 1) + 1


## Triangles for an open tube of `rings` rings of `sides` vertices, facing
## outward. Clockwise is front in Godot, so the order is the walk's
## (three.js, counter-clockwise) reversed.
static func tube_index(rings: int, sides: int) -> PackedInt32Array:
	var idx := PackedInt32Array()
	for r in rings - 1:
		for j in sides:
			var a := r * sides + j
			var b := r * sides + (j + 1) % sides
			idx.append_array([a, a + sides, b, b, a + sides, b + sides])
	return idx


## A uniform Catmull-Rom spline through src, sampled into out; mirrored
## phantom points keep it straight at the ends.
static func sample_catmull_rom(src: PackedVector3Array, out: PackedVector3Array) -> void:
	var n := src.size()
	var rings := out.size()
	for r in rings:
		var u := float(r) / (rings - 1) * (n - 1)
		var i := mini(n - 2, floori(u))
		var s := u - i
		var p1 := src[i]
		var p2 := src[i + 1]
		var p0 := src[i - 1] if i > 0 else 2.0 * p1 - p2
		var p3 := src[i + 2] if i + 2 < n else 2.0 * p2 - p1
		out[r] = (
			0.5
			* (
				2.0 * p1
				+ (p2 - p0) * s
				+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * s * s
				+ (3.0 * p1 - p0 - 3.0 * p2 + p3) * s * s * s
			)
		)


## Sweeps a ring of SIDES vertices along the centres. Each ring's frame is
## carried from the last (projected off the new tangent), so the tube never
## twists or flips at a bend.
static func write_tube(
	center: PackedVector3Array, radius: float, pos: PackedVector3Array, nor: PackedVector3Array
) -> void:
	var rings := center.size()
	var tangent := Vector3.RIGHT
	var normal := Vector3.UP
	for i in rings:
		var d := center[mini(rings - 1, i + 1)] - center[maxi(0, i - 1)]
		if d.length() > 1e-6:
			tangent = d.normalized()
		if i == 0:
			normal = _seed(tangent)
		normal -= tangent * normal.dot(tangent)
		if normal.length() < 1e-6:
			normal = _seed(tangent)
			normal -= tangent * normal.dot(tangent)
		normal = normal.normalized()
		var binormal := tangent.cross(normal)
		for j in SIDES:
			var ang := float(j) / SIDES * TAU
			var o := normal * cos(ang) + binormal * sin(ang)
			pos[i * SIDES + j] = center[i] + o * radius
			nor[i * SIDES + j] = o


## The world axis least aligned with the tangent.
static func _seed(tangent: Vector3) -> Vector3:
	return Vector3.UP if absf(tangent.y) < 0.9 else Vector3.RIGHT
