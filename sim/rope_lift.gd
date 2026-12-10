class_name RopeLift
extends RefCounted
## A leash pulled the same way from both ends round a low snag box (a cafe
## chair, its table, a bench) has nothing to slide off by: in the PR 24
## playtest a chair held it through the gap to its table, and neither the
## dog nor her human could go on (backlog 19b). A determined pull, the dog
## straining at a hard tension, held HEAVE_TIME while the rope turns
## CAUGHT_TURN or more round a low snag box, lifts it over every low snag
## box for LIFT_TIME (RopeSim.lift). A leash that only brushes a row of
## chairs while the dog drags her human past them bends a little at each and
## keeps their grip. While lifted, the push-out stands the rope's points on
## those boxes' tops, they stop gripping, and the stretch cap moves the
## human first (SimWorld._hold_cap).

const HEAVE_TIME := 0.8  # s
const LIFT_TIME := 0.6  # s
## A snag box is low when its top is at most this far above the rope's
## higher end.
const LIFT_OVER := 0.1  # m
## How far the rope winds round one low snag box to be caught on it: past
## a quarter turn both ends pull on the same side of it (the playtest's
## chair held 0.4 to 0.7 turns).
const CAUGHT_TURN := TAU / 4.0


## Once a step, after the stretch cap: `pulling` is a determined pull this
## step. Letting up or coming free starts the heave again.
static func step(rope: RopeSim, obs: RopeObstacles, pulling: bool) -> void:
	if rope.lift > 0.0:
		rope.lift = maxf(0.0, rope.lift - SimClock.DT)
		rope.heave = 0.0
		return
	if pulling and caught_turn(rope, obs) >= CAUGHT_TURN:
		rope.heave += SimClock.DT
		if rope.heave >= HEAVE_TIME:
			rope.heave = 0.0
			rope.lift = LIFT_TIME
	else:
		rope.heave = 0.0


## The highest top a snag box may have for the rope to ride over it this
## step, between the collar `d` and the hand `h`; -INF when not lifted.
static func ride_top(rope: RopeSim, d: Vector3, h: Vector3) -> float:
	return maxf(d.y, h.y) + LIFT_OVER if rope.lift > 0.0 else -INF


## The most the rope winds (rad, unsigned) round any one low snag box, as
## RopeSim counts a coil: the angle round the box's center from each point
## touching it to the next, when that one touches it too or lies within
## RopeSim.COIL_NEAR of its reach.
static func caught_turn(rope: RopeSim, obs: RopeObstacles) -> float:
	var n := rope.points.size()
	if n < 3:
		return 0.0
	var top := maxf(rope.points[0].y, rope.points[n - 1].y) + LIFT_OVER
	var wound: Dictionary[int, float] = {}
	for i in range(1, n - 1):
		var o := rope.touch[i]
		if o < 0 or not _low_snag(obs, o, top):
			continue
		var c := obs.center[o]
		var p := rope.points[i]
		var q := rope.points[i + 1]
		var near := Vector2(q.x - c.x, q.z - c.y).length() < obs.reach[o] + RopeSim.COIL_NEAR
		var turn := 0.0
		if rope.touch[i + 1] == o or (i + 1 < n - 1 and near):
			turn = SimMath.turn(p.x - c.x, p.z - c.y, q.x - c.x, q.z - c.y)
		wound[o] = wound.get(o, 0.0) + turn
	var most := 0.0
	for o: int in wound:
		var w: float = wound[o]
		most = maxf(most, absf(w))
	return most


static func _low_snag(obs: RopeObstacles, o: int, top: float) -> bool:
	return (
		obs.grip[o] == RopeObstacles.Grip.SNAG
		and not obs.is_pole(o)
		and not obs.is_bar(o)
		and obs.top[o] <= top
	)
