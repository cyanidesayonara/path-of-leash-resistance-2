class_name BotWalls
extends RefCounted
## A mission bot's leash and walls (backlog T21): how she pulls, and how she
## brings her human round the end of one.

const LONG := 3.0  # m, half of it: a wall, not a cannon or a bench
const NEAR_END := 6.0  # m from it
const END := 0.8  # m past a wall's end, where the way round must be open
const PULL_TIME := 4.0  # s
const PAUSE := 8.0  # s before the next
const HELD_MOVE := 0.3  # m
const HELD_TIME := 3.0  # s her human gets nowhere, the leash tight
const ROOM := 1.3  # m beside them

var _way := Vector2.ZERO
var _across := Vector2.ZERO
var _by := Vector2.ZERO
var _t := 0.0  # s left to pull, or to pause
var _held_at := Vector2.INF
var _held_t := 0.0


## Full pull straight away from where the leash leaves her collar, `turn`ed.
static func strain(world: SimWorld, turn := 0.0) -> InputFrame:
	var rope := world.ropes[0]
	var collar := rope.points[0]
	var pull := Vector2.ZERO
	for k in range(1, rope.points.size()):
		pull = BotTraffic.flat(rope.points[k] - collar)
		if pull.length() >= WhirlSim.STRAIN_REACH:
			break
	if pull.length_squared() < 1e-6:
		return InputFrame.make(Vector2.ZERO)
	return InputFrame.make((-pull.normalized()).rotated(turn))


## She is round the end of a wall and her human is not: the way to pull, on
## along the wall, until they have come round it too. Zero when it is not so:
## turning for her goal at once only drags them along the other side. Once she
## pulls she keeps at it, for no longer than PULL_TIME, and then lets it be.
func round_the_end(world: SimWorld, nav: BotNav) -> Vector2:
	_t -= SimClock.DT
	_held_t += SimClock.DT
	if BotTraffic.flat(world.humans[0].position).distance_to(_held_at) > HELD_MOVE:
		_held_at = BotTraffic.flat(world.humans[0].position)
		_held_t = 0.0
	if _t > 0.0 and _way != Vector2.ZERO:
		var human := BotTraffic.flat(world.humans[0].position)
		var dog := BotTraffic.flat(world.dogs[0].position)
		var past := (dog - _by).dot(_across) * (human - _by).dot(_across) > 0.0
		if not past and nav.open_at(world.dogs[0].position + Vector3(_way.x, 0.0, _way.y)):
			return _way
	if _way != Vector2.ZERO:
		_way = Vector2.ZERO
		_t = PAUSE
	if _t <= 0.0:
		_way = _find(world, nav)
		if _way == Vector2.ZERO and _held_t > HELD_TIME and world.ropes[0].stretch > 1.0:
			_way = _out_of_the_corner(world, nav)
		_t = PULL_TIME if _way != Vector2.ZERO else 0.0
	return _way


## Her human is caught on something low in the way she pulls, a planter by a
## wall: the way aside that has room for them, or zero.
func _out_of_the_corner(world: SimWorld, nav: BotNav) -> Vector2:
	if world.solid_grid.has_slopes:
		return Vector2.ZERO
	var human := world.humans[0].position
	var aside := BotTraffic.flat(world.dogs[0].position - human).normalized().orthogonal()
	for way: Vector2 in [aside, -aside]:
		var at := human + Vector3(way.x, 0.0, way.y) * ROOM
		if nav.open_at(at) and nav.straight(human.lerp(at, 0.5), at):
			_by = BotTraffic.flat(human)
			_across = Vector2.ZERO
			_held_t = 0.0
			return way
	return Vector2.ZERO


func _find(world: SimWorld, nav: BotNav) -> Vector2:
	var rope := world.ropes[0]
	if rope.contacts == 0 or rope.stretch < 1.0:
		return Vector2.ZERO
	var dog := world.dogs[0].position
	var obs := world.rope_obstacles
	var human := world.humans[0].position
	for o in rope.touch:
		if o < 0 or obs.is_pole(o) or obs.is_bar(o):
			continue
		var half := obs.half[o]
		var run := maxf(half.x, half.y)
		if run < LONG:
			continue
		var axis := Vector2(obs.cos_yaw[o], -obs.sin_yaw[o])
		if half.y > half.x:
			axis = axis.orthogonal()
		var hers := (BotTraffic.flat(dog) - obs.center[o]).dot(axis)
		var way := axis * (1.0 if hers > 0.0 else -1.0)
		var across := axis.orthogonal()
		var side := (BotTraffic.flat(dog) - obs.center[o]).dot(across)
		if side * (BotTraffic.flat(human) - obs.center[o]).dot(across) > 0.0:
			continue
		var end := obs.center[o] + way * (run + END)
		if absf(hers) > run + 2.0 * END or absf(hers) < run - NEAR_END:
			continue
		if not nav.open_at(Vector3(end.x, dog.y, end.y)):
			continue
		var on := dog + Vector3(way.x, 0.0, way.y)
		if nav.open_at(on):
			_by = obs.center[o]
			_across = across
			return way
	return Vector2.ZERO
