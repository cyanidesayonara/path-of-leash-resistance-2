class_name HumanSim
extends RefCounted
## Your human on autopilot: walks the route they want, point to point, eyes
## on the phone. The leash can pull them off it (SimWorld); they walk back.

## Two things this far apart in height are on different storeys (3.2 m).
const STOREY_OFF := 2.0  # m
## This far off the height their walk has here, they have fallen off it: the
## stairs keep within half a meter of it, and the lowest fall is 1.6 m.
const OFF_WALK := 1.0  # m
const SAME_FLOOR := 0.6  # m
const WALK_SPEED := 1.35  # m/s, PoLR 1's 92 px/s at 68 px = 1 m
const RADIUS := 0.3  # m
const HEIGHT := 1.75  # m
## Where the leash hand starts: ahead of the body, to the right, at hip
## height. From there it follows the leash (follow_leash).
const HAND_FORWARD := 0.25  # m
const HAND_SIDE := 0.2  # m
const HAND_HEIGHT := 0.9  # m
const HAND_OVER := 0.12  # m over the sea, swimming
## The hand is held out this far from the body's axis, clear of the body
## (RopeSim.HUMAN_BODY_RADIUS 0.28 and the rope's clearance): a leash from it
## runs straight out, never round the waist (PR 15 playtest: tangles).
const HAND_OUT := 0.45  # m
## Fastest the hand goes round the body after the leash. A dog circling at
## full speed on a short leash turns about 3 rad/s round her human, but a
## whirl orbits at up to 12 rad/s and a coil leaving the post mid-whirl
## swings the leash's side by half a turn at once (review of PR 15): the
## hand catches up within about a tenth of a second.
const HAND_TURN := 30.0  # rad/s
## Where the leash has left the body: past this from the axis.
const LEAVE_REACH := 0.6  # m

var position := Vector3.ZERO
var velocity := Vector3.ZERO
var facing := Vector3.FORWARD
## Unit direction on the ground plane from the body's axis to the hand.
var hand_dir := Vector3.FORWARD
## The hand from the body's axis on the ground plane: hand_dir held out,
## stopped short of anything solid at its height (fit_hand).
var hand_off := Vector3.ZERO
var route: Array[Vector3] = []
var next := 0
var arrived := false
var paused := false
## Standing for a goal (MissionSim): the leash neither starts nor ends it.
var waiting := false
## A place to go to before `route[next]`, for one who lost sight of it
## (WayRound); INF when there is none.
var detour := Vector3.INF
## A velocity they give way with to a dog who herds (Herding).
var nudge := Vector3.ZERO
## How deep in the sea they are (SwimSea), 0 dry and 1 afloat, and how far over
## its usual height that has them hold the leash, out of the water.
var water := 0.0
var hand_up := 0.0
## Downward speed (m/s) while dropping off a ledge; 0 on solid footing.
var fall_vel := 0.0
## Extra hand height during a cartoon phone-juggle (HumanMoodSim), 0 normally.
var juggle_up := 0.0


func start(at: Vector3, wanted: Array[Vector3]) -> void:
	position = at
	velocity = Vector3.ZERO
	route = wanted
	next = 0
	arrived = route.is_empty()
	paused = false
	waiting = false
	detour = Vector3.INF
	nudge = Vector3.ZERO
	water = 0.0
	hand_up = 0.0
	fall_vel = 0.0
	juggle_up = 0.0
	reset_hand()


## The hand back ahead and to the right of facing.
func reset_hand() -> void:
	var right := Vector3(-facing.z, 0.0, facing.x)
	hand_dir = (facing * HAND_FORWARD + right * HAND_SIDE).normalized()
	hand_off = hand_dir * HAND_OUT


func heading_for() -> Vector3:
	return detour if detour.is_finite() else route[next]


func stands() -> bool:
	return arrived or paused or waiting


func step(dt: float, grid: SolidGrid) -> void:
	if stands():
		if (
			fall_vel != 0.0
			or grid.has_slopes
			or Collide.floor_near(grid, position, position.y) < position.y - Collide.STEP_UP
		):
			collide(grid, dt)
		return
	if grid.has_slopes and fall_vel == 0.0:
		_rejoin()
	var budget := WALK_SPEED * dt
	if water > 0.0:
		budget *= lerpf(1.0, SwimSea.HUMAN_PACE, water)
	while budget > 0.0 and not arrived:
		var target := heading_for()
		var to := Vector3(target.x - position.x, 0.0, target.z - position.z)
		var dist := to.length()
		if dist <= budget:
			position.x = target.x
			position.z = target.z
			budget -= dist
			if detour.is_finite():
				detour = Vector3.INF
				continue
			next += 1
			arrived = next >= route.size()
		else:
			facing = to / dist
			position += facing * budget
			budget = 0.0
	# A human pulled off their route walks straight back to it, so the walk
	# goes round what is in the way (found by the soak: through a bollard).
	collide(grid, dt)


## In a house of floors (docs/specs/dollhouse.md): fallen a storey, they take
## up their walk again on the floor they are on and climb back by its stairs,
## and do not tick off the floor above from underneath.
func _rejoin() -> void:
	var from := route[maxi(next - 1, 0)]
	var leg := Vector2(route[next].x - from.x, route[next].z - from.z)
	var gone := Vector2(position.x - from.x, position.z - from.z)
	var along := clampf(gone.dot(leg) / maxf(leg.length_squared(), 1e-6), 0.0, 1.0)
	if absf(lerpf(from.y, route[next].y, along) - position.y) <= OFF_WALK:
		return
	var best := -1
	for i in route.size():
		if absf(route[i].y - position.y) > SAME_FLOOR:
			continue
		if best < 0 or absi(i - next) <= absi(best - next):
			best = i
	if best >= 0:
		next = best
		detour = Vector3.INF


## The leash hand, held out on the side the leash goes.
func hand() -> Vector3:
	return position + hand_off + Vector3(0.0, HAND_HEIGHT + hand_up + juggle_up, 0.0)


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
		sweep += SimMath.angle_to(last, p)
		last = p
		if p.length() > LEAVE_REACH or points[k].y < feet:
			break
	var d := SimMath.rotated(from, clampf(sweep, -HAND_TURN * dt, HAND_TURN * dt))
	hand_dir = Vector3(d.x, 0.0, d.y).normalized()


## The hand held out along hand_dir, stopped short of whatever the rope
## wraps or snags at its height: a person by a lamppost holds the leash on
## their side of it, not inside or beyond it (found by the soak and review
## of PR 15: a radial push out of a post put the hand on its far side, and
## a fence thinner than the reach let it straight through).
func fit_hand(obs: RopeObstacles) -> void:
	var y := position.y + HAND_HEIGHT + hand_up + juggle_up
	var from := Vector2(position.x, position.z)
	var dir := Vector2(hand_dir.x, hand_dir.z)
	var reach := HAND_OUT
	var tip := from + dir * HAND_OUT
	for o in obs.near(from.min(tip), from.max(tip), RopeSim.CLEARANCE):
		if obs.is_bar(o) or y >= obs.top[o] or y <= obs.bottom[o]:
			continue
		reach = minf(reach, _entry(obs, o, from, dir, reach))
	hand_off = Vector3(dir.x, 0.0, dir.y) * reach


## The hand pointed at `at` on the ground plane (after a teleport: the leash
## is laid straight from the hand, so it must start on the leash's side).
func aim_hand(at: Vector3) -> void:
	var d := Vector3(at.x - position.x, 0.0, at.z - position.z)
	if d.length_squared() > 1e-8:
		hand_dir = d.normalized()


## How far along the ray from `from` (a unit `dir`) obstacle o begins, with
## the rope's clearance round it; `most` when it does not within that.
static func _entry(obs: RopeObstacles, o: int, from: Vector2, dir: Vector2, most: float) -> float:
	var clear := RopeSim.CLEARANCE
	if obs.shape[o] == RopeObstacles.Shape.POLE:
		var d := from - obs.center[o]
		var r := obs.radius[o] + clear
		var b := d.dot(dir)
		var c := d.dot(d) - r * r
		if c <= 0.0:
			return 0.0
		var disc := b * b - c
		if disc < 0.0:
			return most
		var t := -b - sqrt(disc)
		return t if t >= 0.0 and t < most else most
	# A box: the slab test in its own frame (RopeObstacles._local's turn).
	var cy := obs.cos_yaw[o]
	var sy := obs.sin_yaw[o]
	var rel := from - obs.center[o]
	var p := Vector2(rel.x * cy - rel.y * sy, rel.x * sy + rel.y * cy)
	var v := Vector2(dir.x * cy - dir.y * sy, dir.x * sy + dir.y * cy)
	var h := obs.half[o] + Vector2(clear, clear)
	var near_t := -INF
	var far_t := INF
	for axis in 2:
		if absf(v[axis]) < 1e-9:
			if absf(p[axis]) >= h[axis]:
				return most
			continue
		var t0 := (-h[axis] - p[axis]) / v[axis]
		var t1 := (h[axis] - p[axis]) / v[axis]
		near_t = maxf(near_t, minf(t0, t1))
		far_t = minf(far_t, maxf(t0, t1))
	if near_t > far_t or far_t < 0.0:
		return most
	return clampf(near_t, 0.0, most)


## Pushed out of what they were pulled into, and stood on the floor.
func collide(grid: SolidGrid, dt := 0.0) -> void:
	if dt > 0.0:
		var slide := Collide.slide_near(grid, position)
		if slide != Vector3.ZERO:
			position += slide * dt
	position = grid.keep_in(Collide.push_out_near(grid, position, RADIUS, HEIGHT), RADIUS)
	var floor_h := Collide.floor_near(grid, position, position.y)
	if floor_h < position.y - Collide.STEP_UP:
		if dt > 0.0:
			fall_vel += RopeSim.GRAVITY * dt
			position.y = maxf(floor_h, position.y - fall_vel * dt)
			if position.y <= floor_h:
				fall_vel = 0.0
	else:
		position.y = floor_h
		fall_vel = 0.0
	if grid.sea != null:
		position = grid.sea.hold(position, RADIUS)
		position.y = grid.sea.stand(position, SwimSea.HUMAN_DRAUGHT)
		water = grid.sea.depth(position, SwimSea.HUMAN_DRAUGHT)
		hand_up = maxf(0.0, grid.sea.level + HAND_OVER - position.y - HAND_HEIGHT) * ceilf(water)


func write_state(out: StreamPeerBuffer) -> void:
	for v: Vector3 in [position, velocity, facing, hand_dir, hand_off]:
		out.put_double(v.x)
		out.put_double(v.y)
		out.put_double(v.z)
	out.put_32(next)
	out.put_u8(1 if arrived else 0)
	out.put_u8((1 if paused else 0) + (2 if waiting else 0))
	if detour.is_finite():
		out.put_double(detour.x)
		out.put_double(detour.z)
	if nudge != Vector3.ZERO:
		out.put_double(nudge.x)
		out.put_double(nudge.z)
	if water > 0.0:
		out.put_double(water)
	if fall_vel != 0.0:
		out.put_double(fall_vel)
	if juggle_up > 0.0:
		out.put_double(juggle_up)
