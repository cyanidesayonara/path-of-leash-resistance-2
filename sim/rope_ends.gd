class_name RopeEnds
extends RefCounted
## Where the rope leaves each end, and the stretch cap's moves along those
## directions (docs/specs/rope.md, The stretch cap). Read by the tug, the
## whirl and SimWorld after a RopeSim step; split from RopeSim for its size.

const TANGENT_RUN := 3  # segments an end tangent looks along
## The stretch cap moves bodies on the ground plane; a steep end needs a
## longer move to take out its overshoot, up to this many times longer.
const CAP_STEEP_MAX := 4.0
## A point this close to the human's body surface is wrapped round it: the
## hand end's direction starts past it (found by the soak, docs/specs/soak.md).
const BODY_WRAP_PAD := 0.02  # m


## Unit directions along the rope at each end: [from the dog, from the hand].
## One segment only when the rope touches something right at that end. Where
## the rope wraps round the human's own body the hand's direction is where it
## leaves the body: moving the human along the wrap only slides it round
## them, so the stretch cap and the tug would never shorten the rope.
static func of(rope: RopeSim) -> Array[Vector3]:
	return [_tangent(rope, 0, 1), _tangent(rope, hand_leave(rope), -1)]


## Moves that bring the rope back to STRETCH_CAP times its reel, split by
## inverse mass: [for the dog, for the hand]. Zero when within it.
static func cap(rope: RopeSim, dog_mass: float, human_mass: float) -> Array[Vector3]:
	var over := over_cap(rope)
	if over <= 0.0:
		return [Vector3.ZERO, Vector3.ZERO]
	var share := cap_share(dog_mass, human_mass)
	return [cap_end(rope, 0, over * share), cap_end(rope, 1, over * (1.0 - share))]


## How far the rope is past STRETCH_CAP times its reel, 0 within it.
static func over_cap(rope: RopeSim) -> float:
	return maxf(0.0, rope.length - rope.rest * RopeSim.STRETCH_CAP)


## The dog's share of the cap's move, by inverse mass.
static func cap_share(dog_mass: float, human_mass: float) -> float:
	var inv_d := 1.0 / dog_mass
	var inv_h := 1.0 / human_mass
	return inv_d / (inv_d + inv_h)


## The move for one end (0 the dog, 1 the hand) that takes `by` off the rope.
static func cap_end(rope: RopeSim, end: int, by: float) -> Vector3:
	return cap_move(of(rope)[end], by)


## A move on the ground plane along the end tangent t that shortens the rope
## by about `by`: the flat part scaled by 1 / |t.xz|^2, at most CAP_STEEP_MAX.
static func cap_move(t: Vector3, by: float) -> Vector3:
	var flat := Vector3(t.x, 0.0, t.z)
	var h2 := maxf(flat.length_squared(), 1.0 / CAP_STEEP_MAX)
	return flat * (by / h2)


## The first point from the hand that is not wrapped round its own body
## (N - 1, the hand itself, when nothing is).
static func hand_leave(rope: RopeSim) -> int:
	var n := RopeSim.N
	var body := rope.hand_body
	if body.w < 0.0 or rope.points.size() != n:
		return n - 1
	var wrap_r := body.w + RopeSim.CLEARANCE + BODY_WRAP_PAD
	var k := n - 2
	while k > TANGENT_RUN:
		var p := rope.points[k]
		var dx := p.x - body.x
		var dz := p.z - body.z
		if p.y >= body.y + RopeSim.CLEARANCE or dx * dx + dz * dz >= wrap_r * wrap_r:
			break
		k -= 1
	return n - 1 if k == n - 2 else k


## How much moving one end (0 the dog, 1 the hand) along its direction can
## take off the rope this step: the distance to the point the direction aims
## at. A longer move runs past that point and folds the rope instead (found
## by the soak: a flung human dragged the dog 0.8 m a tick round two
## bollards and the rope never shortened).
static func reach(rope: RopeSim, end: int) -> float:
	var from := 0 if end == 0 else hand_leave(rope)
	var dir := 1 if end == 0 else -1
	var j := _aim(rope, from, dir)
	return rope.points[j].distance_to(rope.points[from])


## The point an end's direction aims at: TANGENT_RUN segments along, or one
## when the rope touches something right at that end.
static func _aim(rope: RopeSim, end: int, dir: int) -> int:
	for k in range(1, TANGENT_RUN + 1):
		if rope.touch[end + dir * k] >= 0:
			return end + dir
	return end + dir * TANGENT_RUN


static func _tangent(rope: RopeSim, end: int, dir: int) -> Vector3:
	var pts := rope.points
	var j := _aim(rope, end, dir)
	var v := pts[j] - pts[end]
	if v.length() <= 1e-4:
		v = pts[end + dir] - pts[end]
	return v.normalized() if v.length() > 1e-9 else Vector3.ZERO
