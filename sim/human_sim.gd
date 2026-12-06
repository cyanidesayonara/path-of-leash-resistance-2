class_name HumanSim
extends RefCounted
## Your human on autopilot: walks the route they want, point to point, eyes
## on the phone. No leash yet (M2), so nothing pulls them off it.

const WALK_SPEED := 1.35  # m/s, PoLR 1's 92 px/s at 68 px = 1 m
const RADIUS := 0.3  # m
const HEIGHT := 1.75  # m

var position := Vector3.ZERO
var facing := Vector3.FORWARD
var route: Array[Vector3] = []
var next := 0
var arrived := false


func start(at: Vector3, wanted: Array[Vector3]) -> void:
	position = at
	route = wanted
	next = 0
	arrived = route.is_empty()


func step(dt: float, solids: Array[Solid]) -> void:
	if arrived:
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
	position.y = Collide.floor_y(solids, position, position.y)


func write_state(out: StreamPeerBuffer) -> void:
	for v: Vector3 in [position, facing]:
		out.put_double(v.x)
		out.put_double(v.y)
		out.put_double(v.z)
	out.put_32(next)
	out.put_u8(1 if arrived else 0)
