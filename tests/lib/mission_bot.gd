class_name MissionBot
extends RefCounted
## A scripted player for a mission (backlog T13): she takes the nearest goal
## not yet met, walks her human there by the leash and does it as a player
## would, by input only, then heels home. A seed above 0 bends her input a
## little. In BREAK mode she sets out to break the phone instead: she whirls
## her human off a pole into the solid beside it (PR 44's hard fall).
## Used by tests/tools/test_mission_bots.py through tools/mission_bots.gd.

enum Mode { GOALS, BREAK }

## Seconds one try at a goal may take before she counts it failed.
const TRY_TIME := 45.0
## A goal met only after this many tries is flagged for a feel item.
const FEEL_TRIES := 3
## Tries per goal before she gives it up.
const MAX_TRIES := 4
## Input noise: the move turned by up to this, re-rolled this often.
const NOISE_TURN := deg_to_rad(25.0)
const NOISE_EVERY := 0.4  # s
## The chance, per re-roll, of letting go of the stick for one re-roll.
const NOISE_IDLE := 0.06
## Sprint when the next waypoint is farther than this.
const SPRINT_FAR := 6.0  # m
const WAYPOINT_REACH := 0.45  # m
## Replan when the dog has made less than this progress in STUCK_TIME.
const STUCK_MOVE := 0.6  # m
const STUCK_TIME := 2.5  # s
## Dog business: stand this far off the spot's footprint, inside its reach.
const SPOT_GAP := 0.25  # m
## Circling: this far beyond the solid's radius, and laps past the goal.
const LAP_OUT := 0.55  # m
const LAP_EXTRA := 0.6
## An unwinding lap that gains nothing for this long is jammed: turn round.
const JAM_TIME := 4.0  # s
## Dragged this far off the circle, she starts the laps again.
const LAP_LOST := 1.5  # m
## A whirl winds this many laps before the dog strains away.
const WHIRL_LAPS := 1.6
## Poles a whirl may use: tall enough, this near the dog.
const POLE_TOP := 1.5  # m above the ground
const POLE_SEEK := 25.0  # m
const BREAK_SEEK := 400.0  # m
## Pigeons: charge from this near.
const CHARGE_FROM := 3.5  # m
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
var _stuck_at := Vector3.ZERO
## Circling state: the center, sweep so far and last angle.
var _swept := 0.0
var _last := 0.0
var _lapping := false
var _pole := -1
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
	var m := world.mission
	for g in m.done.size():
		if m.done[g] == 1 and met_at[g] < 0:
			met_at[g] = world.tick
	var waiting := goal >= 0 and m.mission.goals[goal].kind == MissionGoal.Kind.NEAR_MISS
	var dodge := BotTraffic.dodge(world, waiting)
	if dodge == null:
		dodge = BotTraffic.hold_back(world, mode != Mode.BREAK)
	if dodge != null:
		return dodge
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
	if goal < 0:
		goal = _pick()
		if goal < 0:
			return _noise(_unwind() if _snagged() else _heel())
		tries[goal] += 1
		_begin()
	_t += SimClock.DT
	# the walk itself has to bring her to a table
	var slow := BotTraffic.takes_long(world.mission.mission.goals[goal].kind, _path.size())
	if _t > TRY_TIME * (2.0 if slow else 1.0):
		if tries[goal] >= MAX_TRIES:
			gave_up[goal] = 1
			goal = -1
			return _noise(_heel())
		tries[goal] += 1
		_begin()
		_set_unwind()  # a try lost to a wound leash: unwind it first
	return _noise(_work(m.mission.goals[goal]))


## What the run came to, one line per goal and one for the mission.
func report() -> Array[String]:
	var out: Array[String] = []
	var m := world.mission
	for g in m.done.size():
		var id := m.mission.goals[g].id
		if m.done[g] == 1:
			out.append(
				"%s met at %.1f s in %d tries" % [id, met_at[g] / float(SimClock.HZ), tries[g]]
			)
			if tries[g] >= FEEL_TRIES:
				out.append("FEEL %s took %d tries: a feel item for its card" % [id, tries[g]])
		else:
			out.append("%s NOT met (%d tries)" % [id, tries[g]])
	var states := ["playing", "finished", "failed"]
	(
		out
		. append(
			(
				"mission %s at %.1f s, %d stars, cracks %s (bumps %d, falls %d, traffic %d)"
				% [
					states[m.state],
					world.tick / float(SimClock.HZ),
					m.stars(),
					m.cracks,
					world.autopilots[0].bumps,
					world.autopilots[0].falls,
					world.hazards.hits if world.hazards != null else 0,
				]
			)
		)
	)
	return out


## One line on what she is doing, for tools/mission_bots.gd --trace.
func status() -> String:
	var id := world.mission.mission.goals[goal].id if goal >= 0 else "-"
	var d := world.dogs[0].position
	var h := world.humans[0].position
	var line := "%6.1f s %s try %d %.0f dog (%.1f, %.2f, %.1f) human (%.1f, %.2f, %.1f) "
	line += "rope %.1f/%d tug %d path %d/%d %s"
	return (
		line
		% [
			world.tick / float(SimClock.HZ),
			id,
			tries[goal] if goal >= 0 else 0,
			_t,
			d.x,
			d.y,
			d.z,
			h.x,
			h.y,
			h.z,
			world.ropes[0].static_winding,
			world.ropes[0].contacts,
			world.tugs[0].state,
			_path_i,
			_path.size(),
			_path_to,
		]
	)


func _begin() -> void:
	_unwind_far = 0.0
	_unwind_still = 0.0
	_t = 0.0
	_path = PackedVector3Array()
	_path_to = Vector3.INF
	_lapping = false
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
		var d := dog.distance_to(_where(m.mission.goals[g]))
		if d < best_d:
			best = g
			best_d = d
	return best


## Where goal g's work is, for picking the next.
func _where(g: MissionGoal) -> Vector3:
	var at := g.at
	match g.kind:
		MissionGoal.Kind.SNIFF, MissionGoal.Kind.MARK, MissionGoal.Kind.DIG:
			var s := _spot(g)
			at = s.center if s != null else world.dogs[0].position
		MissionGoal.Kind.SCATTER:
			at = world.flock.spots[world.flock.spot] if world.flock != null else Vector3.INF
		MissionGoal.Kind.BOOP:
			at = world.petanca.boule if world.petanca != null else Vector3.INF
		MissionGoal.Kind.ROSETTE, MissionGoal.Kind.WRAP_GEGANT:
			at = world.gegant.pos if world.gegant != null else Vector3.INF
		MissionGoal.Kind.DOMINO, MissionGoal.Kind.BOAR, MissionGoal.Kind.OLLIE, MissionGoal.Kind.CHAIRS:
			at = BotTraffic.haunt(world, g)
		MissionGoal.Kind.WHIRL, MissionGoal.Kind.NEAR_MISS:
			at = world.dogs[0].position
	return at


func _work(g: MissionGoal) -> InputFrame:
	var f: InputFrame
	match g.kind:
		MissionGoal.Kind.SNIFF, MissionGoal.Kind.MARK, MissionGoal.Kind.DIG:
			f = _business(g)
		MissionGoal.Kind.WRAP:
			var s := BotSpots.solid_at(layout, g.at)
			var r := (s.radius() if s != null else 0.2) + DogSim.RADIUS + LAP_OUT
			f = _lap(g.at, r, g.amount + LAP_EXTRA)
		MissionGoal.Kind.SCATTER:
			f = _scatter()
		MissionGoal.Kind.WHIRL:
			f = _whirl()
		MissionGoal.Kind.BOOP:
			f = _charge(world.petanca.boule, 0.0)
		MissionGoal.Kind.NEAR_MISS:
			f = _near_miss()
		MissionGoal.Kind.ROSETTE:
			f = _rosette()
		MissionGoal.Kind.WRAP_GEGANT:
			f = _wrap_gegant()
		MissionGoal.Kind.FUNICULAR, MissionGoal.Kind.TRAIN:
			f = _goto(g.at, 1.0)  # and waits there for it
		MissionGoal.Kind.KITE, MissionGoal.Kind.BOAR, MissionGoal.Kind.OLLIE, MissionGoal.Kind.CHAIRS:
			f = BotTraffic.dig_in(g, _goto(BotTraffic.haunt(world, g), 0.4))
		_ when g.kind == MissionGoal.Kind.TRACA or g.kind in BotTraffic.LONG_TRIES:
			f = _heel()  # their human lights it, and she holds them back
		_:
			f = _goto(g.at, g.radius * 0.5)
	return f


## Walks at heel just ahead of her human: no tug, so they keep their route.
func _heel() -> InputFrame:
	var h := world.humans[0]
	if world.autopilots[0].bump_warn:
		var side := Vector2(-h.facing.z, h.facing.x)
		if side.length_squared() > 1e-6:
			return InputFrame.make(side.normalized(), InputFrame.Act.SPRINT)
	var ahead := h.position
	if not h.arrived and h.next < h.route.size():
		ahead += (h.route[h.next] - h.position).normalized() * LEAD
	var to := ahead - world.dogs[0].position
	var flat := Vector2(to.x, to.z)
	if flat.length() < 0.5:
		return InputFrame.make(Vector2.ZERO)
	return InputFrame.make(flat.normalized())


## Along a path to `to`; still once within `arrive` of it.
func _goto(to: Vector3, arrive: float, bits := 0) -> InputFrame:
	var dog := world.dogs[0].position
	if _flat(to - dog).length() <= arrive:
		return InputFrame.make(Vector2.ZERO, bits)
	_stuck_t += SimClock.DT
	if _stuck_t >= STUCK_TIME:
		if _path.is_empty() or _flat(dog - _stuck_at).length() < STUCK_MOVE:
			_path_to = Vector3.INF  # replan from here, or find a way at last
		_stuck_t = 0.0
		_stuck_at = dog
	if _path_to.distance_to(to) > 1.0:
		_path = nav.path(dog, to)
		_path_i = 0
		_path_to = to
	while _path_i < _path.size() - 1 and _flat(_path[_path_i] - dog).length() < WAYPOINT_REACH:
		_path_i += 1
	var aim := _path[_path_i] if _path_i < _path.size() else to
	var way := _flat(aim - dog)
	if way.length_squared() < 1e-6:
		return InputFrame.make(Vector2.ZERO, bits)
	var far := _flat(to - dog).length() > SPRINT_FAR
	return InputFrame.make(way.normalized(), bits | (InputFrame.Act.SPRINT if far else 0))


## Straight at `at`, sprinting, once a path brings her within `from`.
func _charge(at: Vector3, from: float) -> InputFrame:
	var to := _flat(at - world.dogs[0].position)
	if to.length() > maxf(from, CHARGE_FROM):
		return _goto(at, 0.0)
	return InputFrame.make(to.normalized(), InputFrame.Act.SPRINT)


func _business(g: MissionGoal) -> InputFrame:
	var s := _spot(g)
	if s == null:
		return _heel()
	var act: int = MissionGoal.ACTS[g.kind]
	var dog := world.dogs[0].position
	if Collide.gap(s, dog) <= DogBusiness.REACH - 0.1:
		var button := {
			DogBusiness.Act.SNIFF: InputFrame.Act.SNIFF,
			DogBusiness.Act.MARK: InputFrame.Act.MARK,
			DogBusiness.Act.DIG: InputFrame.Act.DIG,
		}
		var bits: int = button[act]
		return InputFrame.make(Vector2.ZERO, bits | InputFrame.Act.PLANT)
	return _goto(BotSpots.beside(s, dog, nav), 0.05)


## The goal's spot: the one it names, else the nearest that offers its act
## and the dog has not done it at.
func _spot(g: MissionGoal) -> Solid:
	if g.solid != null:
		return g.solid
	var act: int = MissionGoal.ACTS[g.kind]
	var b := world.business
	var dog := world.dogs[0].position
	var best: Solid = null
	var best_d := INF
	for k in b.spots.size():
		var s := b.spots[k]
		if s.kind.business & act == 0 or b.done[0][k] & act != 0:
			continue
		var d := dog.distance_to(s.center)
		if d < best_d:
			best = s
			best_d = d
	return best


## Laps `center` at radius `r` until `laps` turns are swept.
func _lap(center: Vector3, r: float, laps: float, bits := 0) -> InputFrame:
	var dog := world.dogs[0].position
	var to := _flat(dog - center)
	if not _lapping:
		var start := center + Vector3(to.x, 0.0, to.y).normalized() * r
		if _flat(dog - start).length() > 0.6:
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
	var moved := _flat(h - _snag_at).length()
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
	_unwind_r = obs.radius[o] + DogSim.RADIUS + LAP_OUT
	_unwind_laps = absf(rope.static_winding) + LAP_EXTRA
	_unwind_from = rope.static_winding
	_spin = 1.0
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
		_unwind_at = Vector3.INF
		_spin = 1.0
		_begin()
		return null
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
	return _strain()


## Full pull straight away from where the leash leaves her collar.
func _strain() -> InputFrame:
	var rope := world.ropes[0]
	var collar := rope.points[0]
	var pull := Vector2.ZERO
	for k in range(1, rope.points.size()):
		var d := rope.points[k] - collar
		pull = Vector2(d.x, d.z)
		if pull.length() >= WhirlSim.STRAIN_REACH:
			break
	if pull.length_squared() < 1e-6:
		return InputFrame.make(Vector2.ZERO)
	return InputFrame.make((-pull.normalized()).rotated(fling_turn if mode == Mode.BREAK else 0.0))


## Waits beside a vehicle's lane, inside the near-miss margin and outside
## its hit radius, until one passes.
func _near_miss() -> InputFrame:
	var hz := world.hazards
	if hz == null:
		return _heel()
	if _lane == Vector3.INF:
		_lane = BotTraffic.lane_spot(world, nav)
	var spot := _lane
	if spot == Vector3.INF:
		return _heel()
	if _flat(spot - world.dogs[0].position).length() > 0.25:
		return _goto(spot, 0.15)
	return InputFrame.make(Vector2.ZERO, InputFrame.Act.PLANT)


func _rosette() -> InputFrame:
	var gg := world.gegant
	if gg == null:
		return _heel()
	if gg.rosette_active:
		return _charge(gg.rosette_pos, 0.0)
	return _keep_off(gg)


## Follows El Gegant at a respectful distance until he drops a rosette.
func _keep_off(gg: GegantSim) -> InputFrame:
	var r := GegantSim.SKIRT_RADIUS + DogSim.RADIUS + GEGANT_AWAY + 1.0
	var to := _flat(world.dogs[0].position - gg.pos)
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


static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)
