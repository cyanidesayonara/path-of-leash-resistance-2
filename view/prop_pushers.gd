class_name PropPushers
extends Node3D
## Kinematic stand-ins for the dog, the human and every leash point, on the
## pusher physics layer, so loose props (GreyboxBuilder) get knocked about
## by what the player sees. Reads the sim, never writes it: a prop never
## pushes back (docs/specs/layout.md, Loose props). A layout with no loose
## props gets no stand-ins.

const ROPE_RADIUS := 0.04  # m, about the drawn tube
const SUPER_PUSHER_SCALE := 2.4  # horizontal scale during a Super Whirl
## Physics frames a snap keeps the stand-ins out of contact: the step that
## carries them to their new spots, and the frame before it.
const SNAP_FRAMES := 2

var _world: SimWorld
var _dogs: Array[AnimatableBody3D] = []
var _humans: Array[AnimatableBody3D] = []
var _human_shapes: Array[CapsuleShape3D] = []
## One body per rope point, rope after rope.
var _rope: Array[AnimatableBody3D] = []
## Where update() last sent each body, dogs, humans, rope points. In the
## tree a body reaches its spot at the next physics step.
var _targets := PackedVector3Array()
var _snap_left := 0


func bind(world: SimWorld, layout: Layout) -> void:
	_world = world
	if layout.loose.is_empty():
		return
	for _d in world.dogs:
		_dogs.append(_body(_capsule(DogSim.RADIUS, DogSim.HEIGHT)))
	for _h in world.humans:
		var shape := _capsule(HumanSim.RADIUS, HumanSim.HEIGHT)
		_human_shapes.append(shape)
		_humans.append(_body(shape))
	var dot := SphereShape3D.new()
	dot.radius = ROPE_RADIUS
	for rope in world.ropes:
		for _p in rope.points.size():
			_rope.append(_body(dot))
	snap()


## Moves every stand-in to the sim's latest state; the bodies carry it to
## the next physics step, which gives them the velocity props are hit with.
func update() -> void:
	if _dogs.is_empty():
		return
	_targets.clear()
	for i in _dogs.size():
		_send(_dogs[i], _world.dogs[i].position + Vector3.UP * DogSim.HEIGHT * 0.5)
	for i in _humans.size():
		var spinning := (
			i < _world.whirls.size()
			and _world.whirls[i].state == WhirlSim.State.FLUNG
			and _world.whirls[i].super_spin
		)
		var r := HumanSim.RADIUS * (SUPER_PUSHER_SCALE if spinning else 1.0)
		_human_shapes[i].radius = r
		_human_shapes[i].height = maxf(HumanSim.HEIGHT, r * 2.0)
		_send(_humans[i], _world.humans[i].position + Vector3.UP * HumanSim.HEIGHT * 0.5)
	var k := 0
	for rope in _world.ropes:
		for p in rope.points:
			_send(_rope[k], p)
			k += 1


## Moves the stand-ins to a teleport's (or the start's) spots without
## touching anything on the way: a jump of metres in one step would hit a
## prop at hundreds of meters a second.
func snap() -> void:
	for b in _all():
		b.collision_layer = 0
	_snap_left = SNAP_FRAMES
	update()


## Where update() last sent each stand-in: dogs, then humans, then rope
## points (tests).
func positions() -> PackedVector3Array:
	return _targets


func is_snapping() -> bool:
	return _snap_left > 0


func _physics_process(_delta: float) -> void:
	if _snap_left <= 0:
		return
	_snap_left -= 1
	if _snap_left == 0:
		for b in _all():
			b.collision_layer = GreyboxBuilder.LAYER_PUSHER


func _send(b: AnimatableBody3D, at: Vector3) -> void:
	b.position = at
	_targets.append(at)


func _all() -> Array[AnimatableBody3D]:
	return _dogs + _humans + _rope


func _body(shape: Shape3D) -> AnimatableBody3D:
	var b := AnimatableBody3D.new()
	b.sync_to_physics = true
	b.collision_layer = GreyboxBuilder.LAYER_PUSHER
	b.collision_mask = 0
	var col := CollisionShape3D.new()
	col.shape = shape
	b.add_child(col)
	add_child(b)
	return b


## A capsule no shorter than its own diameter, as Godot requires.
static func _capsule(radius: float, height: float) -> CapsuleShape3D:
	var c := CapsuleShape3D.new()
	c.radius = radius
	c.height = maxf(height, radius * 2.0)
	return c
