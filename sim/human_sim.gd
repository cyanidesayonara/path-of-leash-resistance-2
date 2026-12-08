class_name HumanSim
extends RefCounted
## Your human on autopilot: walks the route they want, point to point, eyes
## on the phone. The leash can pull them off it (SimWorld); they walk back.

const WALK_SPEED := 1.35  # m/s, PoLR 1's 92 px/s at 68 px = 1 m
const RADIUS := 0.3  # m
const HEIGHT := 1.75  # m
## Where the leash hand starts: ahead of the body, to the right, at hip
## height. From there it follows the leash (follow_leash).
const HAND_FORWARD := 0.25  # m
const HAND_SIDE := 0.2  # m
const HAND_HEIGHT := 0.9  # m
## The hand is held out this far from the body's axis, clear of the body
## (RopeSim.HUMAN_BODY_RADIUS 0.28 and the rope's clearance): a leash from it
## runs straight out, never round the waist (PR 15 playtest: tangles).
const HAND_OUT := 0.45  # m
## Fastest the hand goes round the body after the leash: a dog circling at
## full speed on a short leash turns about 3 rad/s round her human.
const HAND_TURN := 12.0  # rad/s
## Where the leash has left the body: past this from the axis.
const LEAVE_REACH := 0.6  # m

var position := Vector3.ZERO
var velocity := Vector3.ZERO
var facing := Vector3.FORWARD
## Unit direction on the ground plane from the body's axis to the hand.
var hand_dir := Vector3.FORWARD
## The hand from the body's axis on the ground plane: hand_dir held out,
## then moved out of anything solid at its height (fit_hand).
var hand_off := Vector3.ZERO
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
	reset_hand()


## The hand back ahead and to the right of facing.
func reset_hand() -> void:
	var right := Vector3(-facing.z, 0.0, facing.x)
	hand_dir = (facing * HAND_FORWARD + right * HAND_SIDE).normalized()
	hand_off = hand_dir * HAND_OUT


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


## The leash hand, held out on the side the leash goes.
func hand() -> Vector3:
	return position + hand_off + Vector3(0.0, HAND_HEIGHT, 0.0)


## The hand goes round the body after the leash, as a person turns or passes
## the leash round behind them: from the hand along the rope until it has left
## the body (past LEAVE_REACH, or down past the shoes, which it slides under),
## and by however much the rope swept round the body on the way, so a leash
## wound round the waist unwinds rather than settling a turn short. `points`
## run from the dog's collar to the hand.
func follow_leash(points: PackedVector3Array, dt: float) -> void:
	var n := points.size()
	if n < 2:
		return
	var c := Vector2(position.x, position.z)
	var feet := position.y + RopeSim.CLEARANCE + RopeObstacles.FEET_GAP
	var from := Vector2(hand_dir.x, hand_dir.z)
	var last := from
	var sweep := 0.0
	for k in range(n - 2, -1, -1):
		var p := Vector2(points[k].x, points[k].z) - c
		if p.length_squared() < 1e-8:
			break
		sweep += last.angle_to(p)
		last = p
		if p.length() > LEAVE_REACH or points[k].y < feet:
			break
	var d := from.rotated(clampf(sweep, -HAND_TURN * dt, HAND_TURN * dt))
	hand_dir = Vector3(d.x, 0.0, d.y).normalized()


## The hand held out along hand_dir, and out of whatever the rope wraps or
## snags at its height: a person by a lamppost holds the leash beside it,
## not inside it (found by the soak).
func fit_hand(obs: RopeObstacles) -> void:
	hand_off = hand_dir * HAND_OUT
	var y := position.y + HAND_HEIGHT
	var p := Vector2(position.x + hand_off.x, position.z + hand_off.z)
	for o in obs.near(p, p, RopeSim.CLEARANCE):
		if obs.is_bar(o) or y >= obs.top[o] or y <= obs.bottom[o]:
			continue
		p = obs.push_out(o, p, RopeSim.CLEARANCE)
	hand_off = Vector3(p.x - position.x, 0.0, p.y - position.z)


## Pushed out of what they were pulled into, and stood on the floor.
func collide(solids: Array[Solid]) -> void:
	position = Collide.push_out(solids, position, RADIUS, HEIGHT)
	position.y = Collide.floor_y(solids, position, position.y)


func write_state(out: StreamPeerBuffer) -> void:
	for v: Vector3 in [position, velocity, facing, hand_dir, hand_off]:
		out.put_double(v.x)
		out.put_double(v.y)
		out.put_double(v.z)
	out.put_32(next)
	out.put_u8(1 if arrived else 0)
	out.put_u8(1 if paused else 0)
