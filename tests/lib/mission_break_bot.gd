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

## BREAK mode found no pole left to try.
var _no_pole := false
## BREAK mode's lamppost: where her human starts their walk into it.
var _bonk_at := Vector3.INF
var _bumps_was := 0
var _letting := false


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
	return _strain()


## Drags her human to a spot just short of a lamppost on the way to where
## they are going, then follows slack behind while they walk into it.
func _bonk() -> InputFrame:
	var ap := world.autopilots[0]
	var h := world.humans[0]
	_t += SimClock.DT
	if _bonk_at == Vector3.INF or ap.bumps > _bumps_was or _t > TRY_TIME:
		_bumps_was = ap.bumps
		_t = 0.0
		_letting = false
		_bonk_at = BotSpots.bonk_spot(world, nav)
		if _bonk_at == Vector3.INF:
			return _heel()
	if h.arrived or h.next >= h.route.size():
		return _heel()
	var to_spot := _flat(_bonk_at - h.position)
	if not _letting and to_spot.length() > BONK_LINE:
		var past := _bonk_at + Vector3(to_spot.x, 0.0, to_spot.y).normalized() * RopeSim.REST
		return _goto(past, 0.3, InputFrame.Act.SPRINT)
	_letting = true
	var ahead := _flat(h.route[h.next] - h.position).normalized()
	var behind := h.position - Vector3(ahead.x, 0.0, ahead.y) * BONK_BEHIND
	var way := _flat(behind - world.dogs[0].position)
	if way.length() < 0.3:
		return InputFrame.make(Vector2.ZERO)
	return InputFrame.make(way.normalized() * 0.6)
