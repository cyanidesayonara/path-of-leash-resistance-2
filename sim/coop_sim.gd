class_name CoopSim
extends RefCounted
## What two leashes do together in couch co-op (docs/specs/coop.md). Null
## with one pair, so a walk alone hashes as it did. Counts six things:
##  - maypole: both leashes wound round the same pole, held a moment
##  - sync_whirl: both humans whirling or flung at the same time
##  - team_save: one pair sees off the pickpocket after the other's human
##  - cross: the two leashes caught on each other, both pulled taut, held
##  - caught: a pickpocket one pair has put down, tied up by the other's leash
##  - bail: a dog comes up to the other pair's human, who is scolding their own
## Each counts once until it is let go: a coil left on a pole or a leash
## left crossed never scores again by itself.

const WOUND := 0.75  # turns each leash needs round the pole, as a whirl's (WhirlSim.ARM_TURNS)
const UNWOUND := 0.5  # turns; either leash under this has let the pole go
const MAYPOLE_HOLD := 0.25  # s
const LOOK_TICKS := 6  # steps between looks at the poles: turns are dear to measure
const MAYPOLE_COOLDOWN := 6.0  # s after one before a pole counts again
const CROSS_TAUT := 1.02  # stretch both leashes need: hanging slack one rests at 1.0
const CROSS_HOLD := 0.5  # s
const BAIL_REACH := 1.2  # m from the other pair's human
const BAIL_HOLD := 0.25  # s there

var maypoles := 0
var sync_whirls := 0
var team_saves := 0
var cross_holds := 0
var catches := 0
var bails := 0

## The pole both leashes are wound round, -1 for none, how long, and whether
## it has been counted.
var _pole := -1
var _pole_t := 0.0
var _pole_counted := false
var _pole_cd := 0.0
var _whirling := false
## Rises while the leashes hold each other taut and falls while they do not,
## so a contact that flickers for a step does not start the hold again.
var _cross_t := 0.0
var _cross_counted := false
var _saves_was := PackedInt32Array()
var _hero_was := PackedInt32Array()
## Per pest, the pair that put the pickpocket lying there down, -1 for none.
var _downed_by := PackedInt32Array()
var _trips_was := PackedInt32Array()
## Per pair, how long the other pair's dog has been by their scolding human.
var _by_t := PackedFloat64Array()


func _init(pairs: int) -> void:
	_saves_was.resize(pairs)
	_hero_was.resize(pairs)
	_trips_was.resize(pairs)
	_by_t.resize(pairs)


func step(world: SimWorld, dt: float) -> void:
	if world.ropes.size() < 2:
		return
	if world.tick % LOOK_TICKS == 0:
		_step_maypole(world, dt * LOOK_TICKS)
	_step_sync_whirl(world)
	_step_team_save(world)
	_step_cross(world, dt)
	_step_caught(world)
	_step_bail(world, dt)


## How many of `what` (MissionGoal.COOP_WHATS) so far; "" for all of them.
func tally(what: String) -> int:
	var each: Dictionary[String, int] = {
		"maypole": maypoles,
		"sync_whirl": sync_whirls,
		"team_save": team_saves,
		"cross": cross_holds,
		"caught": catches,
		"bail": bails,
	}
	if what != "":
		return each.get(what, 0)
	var all := 0
	for n: int in each.values():
		all += n
	return all


## False until the pairs have done something together: until then it is not
## hashed, so a co-op replay from before it still plays back.
func has_activity() -> bool:
	return tally("") > 0 or _pole >= 0 or _whirling or _cross_t > 0.0


func write_state(out: StreamPeerBuffer) -> void:
	out.put_32(maypoles)
	out.put_32(sync_whirls)
	out.put_32(team_saves)
	out.put_32(cross_holds)
	out.put_32(_pole)
	out.put_double(_pole_t)
	out.put_u8(int(_pole_counted))
	out.put_double(_pole_cd)
	out.put_u8(int(_whirling))
	out.put_double(_cross_t)
	out.put_u8(int(_cross_counted))
	for n in _saves_was:
		out.put_32(n)
	for n in _hero_was:
		out.put_32(n)
	if not _has_rescued():
		return  # a walk without them hashes as it did before there were any
	out.put_32(catches)
	out.put_32(bails)
	for n in _downed_by:
		out.put_32(n)
	for s in _by_t:
		out.put_double(s)


func _has_rescued() -> bool:
	if catches > 0 or bails > 0:
		return true
	for n in _downed_by:
		if n >= 0:
			return true
	return _by_t[0] > 0.0 or _by_t[1] > 0.0


func _step_maypole(world: SimWorld, dt: float) -> void:
	_pole_cd = maxf(0.0, _pole_cd - dt)
	if _pole < 0:
		if _pole_cd > 0.0:
			return
		_pole = _shared_pole(world)
	if _pole < 0:
		return
	if _least_turns(world, _pole) < (UNWOUND if _pole_counted else WOUND):
		_pole = -1
		_pole_t = 0.0
		_pole_counted = false
		return
	if _pole_counted:
		return
	_pole_t += dt
	if _pole_t >= MAYPOLE_HOLD:
		maypoles += 1
		_pole_counted = true
		_pole_cd = MAYPOLE_COOLDOWN


func _step_sync_whirl(world: SimWorld) -> void:
	var both := world.whirls[0].is_active() and world.whirls[1].is_active()
	if both and not _whirling:
		sync_whirls += 1
	_whirling = both


func _step_team_save(world: SimWorld) -> void:
	if world.pests == null:
		return
	var rescuer := -1
	var saved := -1
	for i in mini(world.autopilots.size(), world.pests.saves.size()):
		if world.pests.saves[i] > _saves_was[i]:
			rescuer = i
		_saves_was[i] = world.pests.saves[i]
		var hs := world.autopilots[i].mood.hero_saves
		if hs > _hero_was[i]:
			saved = i
		_hero_was[i] = hs
	if rescuer >= 0 and saved >= 0 and rescuer != saved:
		team_saves += 1


func _step_cross(world: SimWorld, dt: float) -> void:
	var tense := (
		world.cross != null
		and world.cross.pairs_close > 0
		and world.ropes[0].stretch >= CROSS_TAUT
		and world.ropes[1].stretch >= CROSS_TAUT
	)
	_cross_t = clampf(_cross_t + (dt if tense else -dt), 0.0, CROSS_HOLD)
	if _cross_t <= 0.0:
		_cross_counted = false
	elif _cross_t >= CROSS_HOLD and not _cross_counted:
		cross_holds += 1
		_cross_counted = true


## A pickpocket one pair's leash (or dog) has put down gets up again and is
## off; the other pair's leash, drawn taut over them while they lie there,
## ties them up.
func _step_caught(world: SimWorld) -> void:
	var pests := world.pests
	if pests == null:
		return
	var by := -1
	for i in 2:
		if pests.trips[i] > _trips_was[i]:
			by = i
		_trips_was[i] = pests.trips[i]
	while _downed_by.size() < pests.size():
		_downed_by.append(-1)
	for k in pests.size():
		var down := pests.state[k] == PestSim.State.TRIPPED
		if not down or pests.kinds[k] != PestSim.Kind.PICKPOCKET:
			_downed_by[k] = -1
			continue
		if _downed_by[k] < 0:
			_downed_by[k] = by
		if _downed_by[k] < 0:
			continue
		if pests.leash_on(world.ropes[1 - _downed_by[k]], k, PestSim.PICK_RADIUS):
			pests.tie_up(k)
			_downed_by[k] = -1
			catches += 1


func _step_bail(world: SimWorld, dt: float) -> void:
	for i in 2:
		var mood := world.autopilots[i].mood
		var at := world.dogs[1 - i].position
		var gap := at - world.humans[i].position
		var there := Vector2(gap.x, gap.z).length() <= BAIL_REACH and absf(gap.y) < BAIL_REACH
		if not mood.is_scolding() or not there:
			_by_t[i] = 0.0
			continue
		_by_t[i] += dt
		if _by_t[i] >= BAIL_HOLD:
			_by_t[i] = 0.0
			bails += 1
			mood.bail_out(world.ropes[i], world.tugs[i], at)


## The pole both leashes are wound round, or -1. One leash touches it; the
## other touches it too, or lies on the first one's coil.
static func _shared_pole(world: SimWorld) -> int:
	var obs := world.rope_obstacles
	var caught := world.cross != null and world.cross.pairs_close > 0
	var on := mini(world.ropes[0].contacts, 1) + mini(world.ropes[1].contacts, 1)
	if on == 0 or (on == 1 and not caught):
		return -1
	var last := -1
	for i in 2:
		var other := world.ropes[1 - i]
		for at in world.ropes[i].touch:
			if at < 0 or at == last or at >= obs.size() or not obs.is_pole(at):
				continue
			last = at
			if (caught or other.touch.has(at)) and _least_turns(world, at) >= WOUND:
				return at
	return -1


## The turns the less wound of the two leashes has round obstacle `at`.
static func _least_turns(world: SimWorld, at: int) -> float:
	var c := world.rope_obstacles.center[at]
	var center := Vector3(c.x, 0.0, c.y)
	return minf(
		absf(MissionSim.turns_round(world.ropes[0], center)),
		absf(MissionSim.turns_round(world.ropes[1], center))
	)
