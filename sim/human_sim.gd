class_name HumanSim
extends RefCounted
## Your human on autopilot: walks the route they want, point to point, eyes
## on the phone. The leash can pull them off it (SimWorld); they walk back.

const WALK_SPEED := 1.35  # m/s, PoLR 1's 92 px/s at 68 px = 1 m
const RADIUS := 0.3  # m
const HEIGHT := 1.75  # m
## Where the leash hand is: ahead of the body, to the right, at hip height.
const HAND_FORWARD := 0.25  # m
const HAND_SIDE := 0.2  # m
const HAND_HEIGHT := 0.9  # m

var position := Vector3.ZERO
var velocity := Vector3.ZERO
var facing := Vector3.FORWARD
var route: Array[Vector3] = []
var next := 0
var arrived := false
var paused := false


func start(at: Vector3, wanted: Array[Vector3]) -> void:
	position = at
	velocity = Vector3.ZERO
	route = wanted
	next = 0
	arrived = route.is_empty()
	paused = false


func step(dt: float, solids: Array[Solid]) -> void:
	if arrived or paused:
		return
	var budget := WALK_SPEED * dt
	while budget > 0.0 and not arrived:
		var target := route[next]
		var to := Vector3(target.x - position.x, 0.0, target.z - position.z)
		var dist := to.length()
		if dist <= budget:
			position.x = target.x
			position.z = target.z
			budget -= dist
			next += 1
			arrived = next >= route.size()
		else:
			facing = to / dist
			position += facing * budget
			budget = 0.0
	# A human pulled off their route walks straight back to it, so the walk
	# goes round what is in the way (found by the soak: through a bollard).
	collide(solids)


## The leash hand. Facing (x, z) turned a quarter right is (-z, x).
func hand() -> Vector3:
	var right := Vector3(-facing.z, 0.0, facing.x)
	return position + facing * HAND_FORWARD + right * HAND_SIDE + Vector3(0.0, HAND_HEIGHT, 0.0)


## Pushed out of what they were pulled into, and stood on the floor.
func collide(solids: Array[Solid]) -> void:
	position = Collide.push_out(solids, position, RADIUS, HEIGHT)
	position.y = Collide.floor_y(solids, position, position.y)


func write_state(out: StreamPeerBuffer) -> void:
	for v: Vector3 in [position, velocity, facing]:
		out.put_double(v.x)
		out.put_double(v.y)
		out.put_double(v.z)
	out.put_32(next)
	out.put_u8(1 if arrived else 0)
	out.put_u8(1 if paused else 0)
