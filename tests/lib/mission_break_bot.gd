class_name MissionBreakBot
extends MissionBot
## A mission bot that sets out to break the phone (backlog T13,
## docs/specs/missions.md, Bots): whirls off poles with a solid in fling
## reach, then her human walked into lampposts.

## BREAK mode whirls this many times before it walks into lampposts.
const BREAK_WHIRLS := 6
## Lamppost bonks: her human starts BONK_RUN short of the post, on the
## line to a route point at least BONK_ROOM past it; lined up within
## BONK_LINE, she trails BONK_BEHIND behind them.
const BONK_RUN := 2.0  # m
const BONK_ROOM := 3.0  # m
const BONK_LINE := 0.5  # m
const BONK_BEHIND := 1.0  # m
## A pole she could not lap in time: back to heel so long, then the next.
const BACK_TIME := 6.0  # s
## Poles may be a long way apart: then it is lampposts, whirls or no whirls.
const WHIRLS_FOR := 120.0  # s
const BONK_TIME := 20.0  # s, to get them there and into it

## BREAK mode found no pole left to try.
var _no_pole := false
## BREAK mode's lamppost: where her human starts their walk into it.
var _bonk_at := Vector3.INF
## Spots she could not get them to: something low stands between.
var _bonks_failed: Array[Vector3] = []
var _bumps_was := 0
var _back := 0.0  # s left at heel
var _letting := false
var _whirling := 0.0  # s spent on poles


func _init(p_world: SimWorld, p_layout: Layout, seed_value: int) -> void:
	super(p_world, p_layout, seed_value, Mode.BREAK)


## BREAK mode: whirl her human off a pole into a solid beside it (a hard
## fall) while poles with one in reach are left, then walk them into
## lampposts until the cracks add up.
func _break() -> InputFrame:
	var w := world.whirls[0]
	if w.state != WhirlSim.State.IDLE:
		_lapping = false
		return InputFrame.make(Vector2.ZERO)
	if _unwind_at != Vector3.INF:
		var back := _unwind()
		if back != null:
			return back
	if _back > 0.0:
		_back -= SimClock.DT
		return _heel()
	_whirling += SimClock.DT
	if fling_pole < 0 and not _no_pole and _whirling > WHIRLS_FOR:
		_no_pole = true
		if world.ropes[0].contacts > 0 and _set_unwind():
			return _unwind()
	if not _no_pole and break_tries < (1 if fling_pole >= 0 else BREAK_WHIRLS):
		var f := _fling()
		if f != null:
			return f
	return _bonk()


## A whirl off the nearest untried pole with a solid in fling reach; null
## when none is left.
func _fling() -> InputFrame:
	if _pole >= 0:
		_t += SimClock.DT
	if _pole < 0 or _t > TRY_TIME or world.mission.whirls > break_tries:
		if _pole >= 0:
			_poles_tried.append(_pole)
			if _t > TRY_TIME and world.mission.whirls == break_tries:
				_back = BACK_TIME
		break_tries = world.mission.whirls
		_begin()
		_pole = (
			BotSpots.near_pole(world, layout, nav, _poles_tried, world.dogs[0].position, true)
			if fling_pole < 0
			else fling_pole
		)
		_no_pole = _pole < 0
		if _pole < 0:
			return null
	var obs := world.rope_obstacles
	var c := Vector3(obs.center[_pole].x, world.dogs[0].position.y, obs.center[_pole].y)
	var r := obs.radius[_pole] + DogSim.RADIUS + LAP_OUT
	if not _lapping or absf(_swept) < fling_laps * TAU:
		return _lap(c, r, fling_laps + 1.0)
	return BotWalls.strain(world, fling_turn)


## Drags her human to a spot just short of a lamppost on the way to where
## they are going, then follows slack behind while they walk into it.
func _bonk() -> InputFrame:
	var ap := world.autopilots[0]
	var h := world.humans[0]
	_t += SimClock.DT
	var missed := _letting and BotSpots.flat(h.position - _bonk_at).length() > BONK_RUN + 1.5
	if _bonk_at == Vector3.INF or ap.bumps > _bumps_was or _t > BONK_TIME or missed:
		if ap.bumps == _bumps_was and _bonk_at != Vector3.INF:
			_bonks_failed.append(_bonk_at)
			_set_unwind()  # the leash may be round a corner
		_bumps_was = ap.bumps
		_t = 0.0
		_letting = false
		_bonk_at = BotSpots.bonk_spot(world, nav, _bonks_failed)
		if _bonk_at == Vector3.INF and not _bonks_failed.is_empty():
			_bonks_failed.clear()  # they have walked on: all of them again
			_bonk_at = BotSpots.bonk_spot(world, nav, _bonks_failed)
		if _bonk_at == Vector3.INF:
			return _heel()
	if h.arrived or h.next >= h.route.size():
		return _heel()
	var to_spot := BotSpots.flat(_bonk_at - h.position)
	if not _letting and to_spot.length() > BONK_LINE and not _lined_up(h):
		var past := _bonk_at + Vector3(to_spot.x, 0.0, to_spot.y).normalized() * RopeSim.REST
		return _goto(past, 0.3, InputFrame.Act.SPRINT)
	_letting = true
	var ahead := BotSpots.flat(h.route[h.next] - h.position).normalized()
	var behind := h.position - Vector3(ahead.x, 0.0, ahead.y) * BONK_BEHIND
	var way := BotSpots.flat(behind - world.dogs[0].position)
	if way.length() < 0.3:
		return InputFrame.make(Vector2.ZERO)
	return InputFrame.make(way.normalized() * 0.6)


## Whether the human's direct line to their next waypoint already runs
## head-on into a tall pole within BONK_RUN + 0.5 m.
func _lined_up(h: HumanSim) -> bool:
	var fwd := BotSpots.flat(h.route[h.next] - h.position)
	if fwd.length_squared() < 1e-6:
		return false
	fwd = fwd.normalized()
	var p := BotSpots.flat(h.position)
	var far := BONK_RUN + 0.5
	var obs := world.rope_obstacles
	var tip := p + fwd * far
	for o in obs.near(p.min(tip), p.max(tip), HumanSim.RADIUS):
		if not HumanAutopilot.meets(obs, o, h.position.y):
			continue
		var rel := obs.center[o] - p
		var along := rel.dot(fwd)
		if along <= 0.4 or along > far:
			continue
		if (rel - fwd * along).length() <= obs.radius[o] + HumanSim.RADIUS * 0.6:
			return true
	return false
