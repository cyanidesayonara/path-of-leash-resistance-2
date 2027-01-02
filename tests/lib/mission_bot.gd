class_name MissionBot
extends RefCounted
## A scripted player for a mission (backlog T13): she takes the nearest goal
## not yet met, walks her human there by the leash and does it as a player
## would, by input only, then heels home. A seed above 0 bends her input a
## little. In BREAK mode she sets out to break the phone instead: she whirls
## her human off a pole into the solid beside it (PR 44's hard fall).
## Used by tests/tools/test_mission_bots.py through tools/mission_bots.gd.

enum Mode { GOALS, BREAK }

const TRY_TIME := 45.0  # s one try at a goal may take before it has failed
const FEEL_TRIES := 3  # a goal met only after this many is flagged for a feel item
const UNWINDS := 6  # with no step gained: then she takes the risk
const MAX_TRIES := 4  # per goal before she gives it up
## Input noise: the move turned by up to this, re-rolled this often.
const NOISE_TURN := deg_to_rad(25.0)
const NOISE_EVERY := 0.4  # s
const NOISE_IDLE := 0.06  # the chance, per re-roll, of letting go of the stick
const SPRINT_FAR := 6.0  # m to go
const WAYPOINT_REACH := 0.45  # m
const FELL := 1.2  # m
const STOREY := 1.4  # m: a slide's middle belongs to its top
const OTHER_FLOOR := 50.0  # m: what is on her human's floor comes first
const STOREY_LEFT := 2.2  # m, and is given up only from further than this
## Replan when the dog has made less than this progress in STUCK_TIME.
const STUCK_MOVE := 0.6  # m
const STUCK_TIME := 2.5  # s
## So many times over, her human is held by something she cannot see from
## where she pulls: back to them, and slack, so that they walk on.
const STUCKS := 3
const BACK_OFF := 5.0  # s
const HOME := Vector2(1.3, 8.0)  # m from her human is back with them, and s to get there
const NO_GAIN := 8.0  # s with no step further along her path: the same
const FARTHER := 6  # cells
const SPOT_GAP := 0.25  # m off a spot's footprint, for its business
## Circling: this far beyond the solid's radius, and laps past the goal.
const LAP_OUT := 0.55  # m
const LAP_EXTRA := 0.6
const JAM_TIME := 4.0  # s an unwinding lap may gain nothing before she turns round
const WALL := 4.0  # m: what the leash is round is too big to lap
const ROUND_WALL := 60  # cells
const LAP_LOST := 1.5  # m off the circle, and she starts the laps again
const WHIRL_LAPS := 1.6  # before she strains away
const POLE_TOP := 1.5  # m above the ground, for a whirl
const POLE_SEEK := 25.0  # m from the dog
const BREAK_SEEK := 400.0  # m
const CHARGE_FROM := 3.5  # m, at pigeons
## El Gegant: lap him this far beyond his skirt, farther while he twirls.
const GEGANT_LAP := 0.5  # m
const GEGANT_AWAY := 1.6  # m
## Heel: keep this far ahead of the human along the route.
const LEAD := 1.5  # m
## BREAK mode: a pole with a blocking solid this near its edge, and at
## least LAP_ROOM off it so she can lap between.
const LAP_ROOM := 0.6  # m
const WALL_NEAR := 2.4  # m
## A whirl for a goal wants nothing within this of its pole: a fling
## stumbles about two meters past the orbit (docs/specs/whirl.md).
const FLING_REACH := 3.2  # m
## Heel: her human held to under SNAG_MOVE in SNAG_TIME with the rope on
## something is a snag, which she unwinds.
const SNAG_TIME := 3.0  # s
const SNAG_MOVE := 0.5  # m
## BREAK mode winds bollards too: anything above the leash hand.
const BOLLARD_TOP := 0.9  # m

var world: SimWorld
var layout: Layout
var mode: Mode = Mode.GOALS
var nav: BotNav
var walls := BotWalls.new()
## Per goal: tries begun and the tick it was met (-1 not yet).
var tries := PackedInt32Array()
var met_at := PackedInt32Array()
## Per goal, 1 once given up.
var gave_up := PackedByteArray()
## Whirls a BREAK run tried before the phone broke.
var break_tries := 0
var goal := -1
## BREAK mode's fling, when set: the pole to whirl off, the way round to
## lap it (1 or -1), the laps and the strain turned off straight away.
var fling_pole := -1
var fling_spin := 1.0
var fling_laps := WHIRL_LAPS
var fling_turn := 0.0
## A wrap met, or a snag on the way home, leaves the leash wound round a
## solid, holding her human: she laps back round it, _unwind_laps, until
## the rope is free, the other way if the winding grows.
var _unwind_at := Vector3.INF
var _unwind_r := 0.0
var _unwind_laps := 0.0
var _spin := 1.0
var _unwind_from := 0.0
var _unwind_far := 0.0
var _unwind_still := 0.0
var _snag_t := 0.0
var _snag_at := Vector3.ZERO
var _unwound := Vector3.INF  # the last thing; caught on it again, she goes back first
var _back_t := 0.0

var _rng: SimRng
var _noisy := false
var _turn := 0.0
var _idle := false
var _noise_t := 0.0
var _t := 0.0
var _path := PackedVector3Array()
var _path_i := 0
var _path_to := Vector3.INF
var _stuck_t := 0.0
var _stucks := 0
var _rest_t := 0.0
## The fewest cells she has had left to go, and how long since she gained one.
var _left := 0
var _left_t := 0.0
var _stuck_at := Vector3.ZERO
## Circling state: the center, sweep so far and last angle.
var _swept := 0.0
var _last := 0.0
var _lapping := false
var _pole := -1
var _found := 0  # letters
var _unwinds := 0  # to save the phone
var _poles_tried: Array[int] = []
var _lane := Vector3.INF


func _init(p_world: SimWorld, p_layout: Layout, seed_value: int, p_mode := Mode.GOALS) -> void:
	world = p_world
	layout = p_layout
	mode = p_mode
	nav = BotNav.new(layout, world.solid_grid)
	_rng = SimRng.for_system(maxi(seed_value, 1), "mission_bot")
	_noisy = seed_value > 0
	var n := world.mission.mission.goals.size()
	tries.resize(n)
	met_at.resize(n)
	met_at.fill(-1)
	gave_up.resize(n)


## This tick's input for player 0.
func next() -> InputFrame:
	var f := _next()
	return f if mode == Mode.BREAK else BotPests.warned(world, f, _lapping)


func _next() -> InputFrame:
	var m := world.mission
	for g in m.done.size():
		if m.done[g] == 1 and met_at[g] < 0:
			met_at[g] = world.tick
	var waiting := goal >= 0 and m.mission.goals[goal].kind == MissionGoal.Kind.NEAR_MISS
	var dodge := BotTraffic.dodge(world, waiting)
	if dodge == null:
		dodge = BotTraffic.hold_back(world, mode != Mode.BREAK)
	if mode != Mode.BREAK and _unwind_at == Vector3.INF and _unwinds < UNWINDS:
		if BotTraffic.winds_them_in(world) and _set_unwind():
			_unwinds += 1
			dodge = _unwind()
	if dodge == null and mode != Mode.BREAK and nav.slides(world.dogs[0].position):
		if goal < 0 or not nav.slides(BotSpots.where(world, m.mission.goals[goal])):
			dodge = nav.off_the_slide(world.dogs[0].position, world.humans[0].position)
	if dodge != null:
		return nav.kept_on(world.dogs[0].position, dodge)
	if mode == Mode.BREAK:
		return _noise(_break())
	if goal >= 0 and m.done[goal] == 1:
		var met := m.mission.goals[goal]
		if met.kind == MissionGoal.Kind.WRAP:
			var s := BotSpots.solid_at(layout, met.at)
			_unwind_at = met.at
			_unwind_r = (s.radius() if s != null else 0.2) + DogSim.RADIUS + LAP_OUT
			_unwind_laps = absf(_swept) / TAU + LAP_EXTRA
			_unwind_from = world.ropes[0].static_winding
			_spin = -1.0
			_begin()
		goal = -1
	if _unwind_at != Vector3.INF:
		var f := _unwind()
		if f != null:
			return _noise(f)
	_back_t -= SimClock.DT
	var human := world.humans[0].position
	if _back_t > 0.0 and world.dogs[0].position.distance_to(human) > HOME.x:
		return _noise(_goto(human, 0.6))
	var found := world.letters.found if world.letters != null else 0
	if goal >= 0 and (found > _found or _later(m.mission.goals[goal], STOREY_LEFT)):
		tries[goal] -= 1  # the walk went on without it, or the next letter is far
		goal = -1
	_found = found
	if goal < 0:
		goal = _pick()
		if goal < 0:
			return _noise(
				(
					_unwind()
					if not nav.under(world.dogs[0].position.y, world.humans[0]) and _snagged()
					else _heel()
				)
			)
		tries[goal] += 1
		_begin()
	return _noise(_try())


## At the goal she has picked, or resting from it, for as long as a try lasts.
func _try() -> InputFrame:
	if _rest_t > 0.0:
		_rest_t -= SimClock.DT
		return _heel()
	_t += SimClock.DT
	# the walk itself has to bring her to a table
	var slow := BotTraffic.takes_long(world.mission.mission.goals[goal].kind, _path.size())
	var nearing := _left_t < STUCK_TIME and _left > FARTHER and _left < FARTHER * 1000
	if _t > TRY_TIME * (2.0 if slow else 1.0) and not nearing:
		if tries[goal] >= MAX_TRIES:
			gave_up[goal] = 1
			goal = -1
			return _heel()
		tries[goal] += 1
		_begin()
		_set_unwind()  # a try lost to a wound leash: unwind it first
	return _work(world.mission.mission.goals[goal])


## What the run came to, one line per goal and one for the mission.
func report() -> Array[String]:
	return BotReport.lines(self)


func status() -> String:
	return BotReport.status(self)


func _begin() -> void:
	_unwind_far = 0.0
	_unwind_still = 0.0
	_t = 0.0
	_path = PackedVector3Array()
	_path_to = Vector3.INF
	_lapping = false
	_left = FARTHER * 1000
	_left_t = 0.0
	_swept = 0.0
	_pole = -1
	_lane = Vector3.INF


## The nearest goal not met nor given up, by where its work is now.
func _pick() -> int:
	var best := -1
	var best_d := INF
	var dog := world.dogs[0].position
	var m := world.mission
	for g in m.done.size():
		if m.done[g] == 1 or gave_up[g] == 1:
			continue
		if _later(m.mission.goals[g]):
			continue
		var at := BotSpots.where(world, m.mission.goals[g])
		var d := dog.distance_to(at) + (100.0 if nav.slides(at) else 0.0)
		if nav.stacked() and absf(at.y - world.humans[0].position.y) > STOREY:
			d += OTHER_FLOOR
		if d < best_d:
			best = g
			best_d = d
	return best


## Whether her human's walk has yet to come to goal g: to its floor, in a
## house of them, or to a far-off flock.
func _later(g: MissionGoal, off := STOREY) -> bool:
	var h := world.humans[0]
	var waits := g.kind == MissionGoal.Kind.LETTERS and nav.stacked()
	waits = waits or g.kind == MissionGoal.Kind.SCATTER
	if waits and nav.passes(h, BotSpots.where(world, g)):
		return true
	if g.kind == MissionGoal.Kind.WHIRL and nav.stacked() and not h.arrived and _pole < 0:
		return BotSpots.no_pole(world, layout, nav)
	var y := nav.reached_from(BotSpots.where(world, g))
	if not nav.stacked() or h.arrived or absf(y - h.position.y) <= off:
		return false
	return nav.comes_to(h, y)


func _work(g: MissionGoal) -> InputFrame:
	var f: InputFrame
	match g.kind:
		MissionGoal.Kind.SNIFF, MissionGoal.Kind.MARK, MissionGoal.Kind.DIG, MissionGoal.Kind.FIND:
			f = _business(g)
		MissionGoal.Kind.WRAP:
			var s := BotSpots.solid_at(layout, g.at)
			var r := (s.radius() if s != null else 0.2) + DogSim.RADIUS + LAP_OUT
			f = _lap(g.at, r, g.amount + LAP_EXTRA)
		MissionGoal.Kind.BELL:
			f = _ring()
		MissionGoal.Kind.SCATTER:
			f = _scatter()
		MissionGoal.Kind.WHIRL:
			f = nav.kept_on(world.dogs[0].position, _whirl())
		MissionGoal.Kind.BOOP:
			f = _charge(world.petanca.boule, 0.0)
		MissionGoal.Kind.NEAR_MISS:
			f = _near_miss()
		MissionGoal.Kind.ROSETTE:
			f = _rosette()
		MissionGoal.Kind.WRAP_GEGANT:
			f = _wrap_gegant()
		MissionGoal.Kind.PEST:
			var pest := BotPests.nearest(world, g)
			var there := pest == Vector3.INF or BotPests.in_reach(world, pest)
			f = BotPests.bark(world) if there else _goto(pest, 1.0)
		MissionGoal.Kind.FUNICULAR, MissionGoal.Kind.TRAIN:
			f = _goto(g.at, 1.0)  # and waits there for it
		_ when g.kind in BotTraffic.HAUNTS:
			f = BotTraffic.dig_in(g, _goto(BotTraffic.haunt(world, g), 0.4))
		_ when g.kind == MissionGoal.Kind.TRACA or g.kind in BotTraffic.LONG_TRIES:
			f = _heel()  # their human lights it, and she holds them back
		_:
			f = _goto(g.at, g.radius * 0.5)
	return f


## Walks at heel just ahead of her human: no tug, so they keep their route.
func _heel() -> InputFrame:
	var h := world.humans[0]
	var under := nav.under(world.dogs[0].position.y, world.humans[0])
	if absf(h.position.y - world.dogs[0].position.y) > FELL and not under:
		return _goto(h.position, 0.5)  # by the stairs, not under them
	var past := BotTraffic.off_the_post(world, true) if nav.stacked() and not under else null
	if past != null:
		return nav.kept_on(world.dogs[0].position, past)
	if world.autopilots[0].bump_warn:
		var side := Vector2(-h.facing.z, h.facing.x)
		if side.length_squared() > 1e-6:
			return InputFrame.make(side.normalized(), InputFrame.Act.SPRINT)
	var ahead := h.position
	if not h.arrived and h.next < h.route.size():
		ahead += (h.route[h.next] - h.position).normalized() * LEAD
	var flat := BotSpots.flat(ahead - world.dogs[0].position)
	return InputFrame.make(Vector2.ZERO if flat.length() < 0.5 else flat.normalized())


## Along a path to `to`; still once within `arrive` of it.
func _goto(to: Vector3, arrive: float, bits := 0) -> InputFrame:
	var dog := world.dogs[0].position
	if BotSpots.flat(to - dog).length() <= arrive and nav.same_floor(dog, to):
		return InputFrame.make(Vector2.ZERO, bits)
	_stuck_t += SimClock.DT
	var on := walls.round_the_end(world, nav)
	if on != Vector2.ZERO:
		return InputFrame.make(on, bits | InputFrame.Act.SPRINT)
	if _stuck_t >= STUCK_TIME:
		var stuck := _path.is_empty() or BotSpots.flat(dog - _stuck_at).length() < STUCK_MOVE
		_stucks = _stucks + 1 if stuck else 0
		if stuck:
			_path_to = Vector3.INF  # replan from here, or find a way at last
		if _stucks >= STUCKS:
			_stucks = 0
			_rest_t = BACK_OFF
			_left_t = 0.0
		_stuck_t = 0.0
		_stuck_at = dog
	if _path_to.distance_to(to) > 1.0:
		_path = nav.path(dog, to)
		_path_i = 0
		_path_to = to
		if _path.size() > _left + FARTHER:
			_left = _path.size()  # it has moved off
	while (
		_path_i < _path.size() - 1 and BotSpots.flat(_path[_path_i] - dog).length() < WAYPOINT_REACH
	):
		_path_i += 1
	_left_t += SimClock.DT
	if _path.size() - _path_i < _left:
		_left_t = 0.0
		_unwinds = 0
	_left = mini(_left, _path.size() - _path_i)
	if world.dogs[0].water > 0.0:  # nothing to be caught on, and a swimmer is slow
		_left_t = 0.0
		_stucks = 0
	if _left_t > NO_GAIN and _left > 0:  # straining at it, wound or her human held
		_rest_t = BACK_OFF
		_left = FARTHER * 1000
		_path_to = Vector3.INF
	var aim := _path[_path_i] if _path_i < _path.size() else to
	if absf(aim.y - dog.y) > FELL and _stuck_t > NOISE_EVERY and _path_i < _path.size():
		_path_to = Vector3.INF  # fallen, or pulled, off the floor the path is on
	if nav.slides(dog) and nav.slides(to):
		aim = to  # down the middle of it: a path along its edge tips her off
	var way := BotSpots.flat(aim - dog)
	if way.length_squared() < 1e-6:
		return InputFrame.make(Vector2.ZERO, bits)
	var far := BotSpots.flat(to - dog).length() > SPRINT_FAR
	return InputFrame.make(way.normalized(), bits | (InputFrame.Act.SPRINT if far else 0))


## Straight at `at`, sprinting, once a path brings her within `from`.
func _charge(at: Vector3, from: float) -> InputFrame:
	var to := BotSpots.flat(at - world.dogs[0].position)
	if to.length() > maxf(from, CHARGE_FROM):
		return _goto(at, 0.0)
	return InputFrame.make(to.normalized(), InputFrame.Act.SPRINT)


func _business(g: MissionGoal) -> InputFrame:
	var s := BotSpots.business(world, g)
	if s == null:
		return _heel()
	var act: int = MissionGoal.ACTS.get(g.kind, DogBusiness.Act.DIG)
	var dog := world.dogs[0].position
	if Collide.gap(s, dog) <= DogBusiness.REACH - 0.1 and nav.same_floor(dog, s.center):
		var button := {
			DogBusiness.Act.SNIFF: InputFrame.Act.SNIFF,
			DogBusiness.Act.MARK: InputFrame.Act.MARK,
			DogBusiness.Act.DIG: InputFrame.Act.DIG,
		}
		var bits: int = button[act]
		return InputFrame.make(Vector2.ZERO, bits | InputFrame.Act.PLANT)
	return _goto(BotSpots.beside(s, dog, nav), 0.05)


## Laps `center` at radius `r` until `laps` turns are swept.
func _lap(center: Vector3, r: float, laps: float, bits := 0) -> InputFrame:
	var dog := world.dogs[0].position
	var to := BotSpots.flat(dog - center)
	if not _lapping:
		var start := center + Vector3(to.x, 0.0, to.y).normalized() * r
		if BotSpots.flat(dog - start).length() > 0.6 or not nav.same_floor(dog, center):
			return _goto(start, 0.3)
		_lapping = true
		_swept = 0.0
		_last = atan2(to.y, to.x)
	if to.length() > r + LAP_LOST:
		_lapping = false  # dragged off the circle: back to it
		return _goto(center, r)
	var now := atan2(to.y, to.x)
	_swept += wrapf(now - _last, -PI, PI)
	_last = now
	if absf(_swept) >= laps * TAU:
		_lapping = false  # a lap more did not meet it: start again from here
		return InputFrame.make(Vector2.ZERO, bits)
	var tangent := Vector2(-to.y, to.x).normalized() * (fling_spin if mode == Mode.BREAK else _spin)
	var radial := to.normalized() * (r - to.length())
	return InputFrame.make((tangent + radial * 2.0).limit_length(1.0), bits)


## Heeling, whether her human is held by a snag; if so, sets the unwind.
func _snagged() -> bool:
	_snag_t += SimClock.DT
	if _snag_t < SNAG_TIME:
		return false
	var h := world.humans[0].position
	var moved := BotSpots.flat(h - _snag_at).length()
	_snag_t = 0.0
	_snag_at = h
	return moved < SNAG_MOVE and _set_unwind()


## Sets the unwind off what the leash is caught on; false when nothing.
func _set_unwind() -> bool:
	var rope := world.ropes[0]
	var o := rope.nearest_pole
	for i in range(rope.touch.size() - 1, -1, -1):
		if o < 0 and rope.touch[i] >= 0:
			o = rope.touch[i]
	if rope.contacts == 0 or o < 0:
		return false
	var obs := world.rope_obstacles
	_unwind_at = Vector3(obs.center[o].x, world.dogs[0].position.y, obs.center[o].y)
	_unwind_r = obs.reach[o] + DogSim.RADIUS + LAP_OUT
	_unwind_laps = absf(rope.static_winding) + LAP_EXTRA
	_unwind_from = rope.static_winding
	_spin = -1.0 if rope.static_winding < 0.0 else 1.0  # a lap forward winds it down
	_begin()
	return true


## Laps back round the last wrap until the rope touches nothing or the
## laps are done; null once it is.
func _unwind() -> InputFrame:
	var wound := absf(world.ropes[0].static_winding)
	if absf(_swept) > _unwind_far + 0.2:
		_unwind_far = absf(_swept)
		_unwind_still = 0.0
	_unwind_still += SimClock.DT
	var jammed := _lapping and _unwind_still > JAM_TIME
	var spent := _t
	if jammed or (_lapping and wound > absf(_unwind_from) + 0.3):
		_spin = -_spin  # winding it on: the other way round
		_unwind_from = world.ropes[0].static_winding
		_begin()
		_t = spent if jammed else 0.0
	var lap_done := _lapping and absf(_swept) >= _unwind_laps * TAU
	# off the rope's contacts, or out of time to reach the lap, it is done
	_t += SimClock.DT
	var free := world.ropes[0].contacts == 0 or _t > TRY_TIME
	if lap_done or free:
		_back_t = HOME.y if _unwind_at.distance_to(_unwound) < HOME.x else 0.0
		_unwound = _unwind_at
		_unwind_at = Vector3.INF
		_spin = 1.0
		_begin()
		return null
	if _unwind_r > WALL:  # no lapping a wall: round its end, or if that is far, slack
		var round_it := _goto(world.humans[0].position, 0.6)
		var near := _path.size() < ROUND_WALL and round_it.move != Vector2.ZERO
		return round_it if near else _heel()
	return _lap(_unwind_at, _unwind_r, _unwind_laps + 1.0)


func _scatter() -> InputFrame:
	var f := world.flock
	if f == null or f.state == PigeonSim.State.FLYING:
		return InputFrame.make(Vector2.ZERO)
	return _charge(f.spots[f.spot], 0.0)


## Winds the leash round the nearest tall pole, then strains away from it.
func _whirl() -> InputFrame:
	var w := world.whirls[0]
	if w.state != WhirlSim.State.IDLE:
		return InputFrame.make(Vector2.ZERO)
	if _pole < 0:
		_pole = BotSpots.near_pole(world, layout, nav, _poles_tried, world.dogs[0].position, false)
		if _pole < 0:
			return _heel()
	var obs := world.rope_obstacles
	var c2 := obs.center[_pole]
	var c := Vector3(c2.x, world.dogs[0].position.y, c2.y)
	var r := obs.radius[_pole] + DogSim.RADIUS + LAP_OUT
	if not _lapping or absf(_swept) < WHIRL_LAPS * TAU:
		return _lap(c, r, WHIRL_LAPS + 1.0)
	return BotWalls.strain(world, fling_turn)


## Once round the bell's post, and pulls.
func _ring() -> InputFrame:
	if not _lapping or absf(_swept) < TAU:
		return _lap(world.bell.at, DogSim.RADIUS + LAP_OUT + 0.1, 2.0)
	return BotWalls.strain(world, fling_turn)


## Waits beside a vehicle's lane, as near as does not hit, until one passes.
func _near_miss() -> InputFrame:
	var hz := world.hazards
	if hz == null:
		return _heel()
	if _lane == Vector3.INF:
		_lane = BotTraffic.lane_spot(world, nav)
	var spot := _lane
	if spot == Vector3.INF:
		return _heel()
	if BotSpots.flat(spot - world.dogs[0].position).length() > 0.25:
		return _goto(spot, 0.15)
	return InputFrame.make(Vector2.ZERO, InputFrame.Act.PLANT)


## Follows El Gegant at a respectful distance until he drops a rosette.
func _rosette() -> InputFrame:
	var gg := world.gegant
	if gg == null or gg.rosette_active:
		return _heel() if gg == null else _charge(gg.rosette_pos, 0.0)
	var r := GegantSim.SKIRT_RADIUS + DogSim.RADIUS + GEGANT_AWAY + 1.0
	var to := BotSpots.flat(world.dogs[0].position - gg.pos)
	if to.length() < r - 0.5:
		return InputFrame.make(to.normalized(), InputFrame.Act.SPRINT)
	return _goto(gg.pos, r)


func _wrap_gegant() -> InputFrame:
	var gg := world.gegant
	if gg == null:
		return _heel()
	var twirls := gg.state != GegantSim.State.WALK
	var out := GEGANT_AWAY if twirls else GEGANT_LAP
	return _lap(gg.pos, GegantSim.SKIRT_RADIUS + DogSim.RADIUS + out, 3.0)


## What BREAK mode does each tick; MissionBreakBot says.
func _break() -> InputFrame:
	return _heel()


## Bends the input by the seed's noise: a turn, now and then a let-go.
func _noise(f: InputFrame) -> InputFrame:
	if not _noisy:
		return f
	_noise_t -= SimClock.DT
	if _noise_t <= 0.0:
		_noise_t = NOISE_EVERY
		_turn = _rng.range_float(-NOISE_TURN, NOISE_TURN)
		_idle = _rng.range_float(0.0, 1.0) < NOISE_IDLE
	if f.move.length_squared() < 1e-6:
		return f
	if _idle:
		return InputFrame.make(Vector2.ZERO, f.buttons)
	return InputFrame.make(f.move.rotated(_turn), f.buttons)
