class_name MissionSim
extends RefCounted
## A mission being played (docs/specs/missions.md): which goals are done,
## each phone's cracks, and whether it is playing, finished or failed.
## Steps last in SimWorld.step and is in the state hash.

enum State { PLAYING, FINISHED, FAILED }

var mission: Mission
var state: State = State.PLAYING
## Per goal, 1 once done.
var done := PackedByteArray()
## Per human, the cracks their phone has taken.
var cracks := PackedInt32Array()
## The tick it finished or failed on, -1 while playing.
var ended := -1
## Whirls begun since the start, over every pair.
var whirls := 0
## A barri's Llista (docs/specs/llista.md) runs as a mission that never
## ends: no phone breaks it and no arrival finishes it.
var endless := false
var _bursts_at_start := 0
var _near_misses_at_start := 0
var _hits_at_start := 0
var _boops_at_start := 0
var _rosettes_at_start := 0
var _gegant_wraps_at_start := 0
var _gegant_bumps_was := 0
## The sniffs, marks and digs at the start.
var _acts_at_start := PackedInt32Array([0, 0, 0])
## Per pair, last step's tug and whirl states: a yank or a whirl counts
## when it begins.
var _tug_was := PackedByteArray()
var _whirl_was := PackedByteArray()
var _bumps_was := PackedInt32Array()
var _falls_was := PackedInt32Array()
## Per area visit and dog: 1 once she has been seen off the area, so a walk
## that starts on it is not an arrival (MissionGoal.area).
var _off_area := PackedByteArray()


func _init(m: Mission, world: SimWorld) -> void:
	mission = m
	done.resize(m.goals.size())
	_off_area.resize(m.goals.size() * world.dogs.size())
	cracks.resize(world.humans.size())
	_tug_was.resize(world.tugs.size())
	_whirl_was.resize(world.whirls.size())
	_bumps_was.resize(world.autopilots.size())
	_falls_was.resize(world.autopilots.size())
	for i in world.tugs.size():
		_tug_was[i] = world.tugs[i].state
		_whirl_was[i] = world.whirls[i].state
	for i in world.autopilots.size():
		_bumps_was[i] = world.autopilots[i].bumps
		_falls_was[i] = world.autopilots[i].falls
	_bursts_at_start = world.flock.bursts if world.flock != null else 0
	if world.hazards != null:
		_near_misses_at_start = world.hazards.near_misses
		_hits_at_start = world.hazards.hits
	_boops_at_start = world.petanca.boops if world.petanca != null else 0
	if world.gegant != null:
		_rosettes_at_start = world.gegant.rosettes
		_gegant_wraps_at_start = world.gegant.wraps
		_gegant_bumps_was = world.gegant.bumps
	if world.business != null:
		_acts_at_start = PackedInt32Array(
			[world.business.sniffs, world.business.marks, world.business.digs]
		)


func step(world: SimWorld) -> void:
	if state != State.PLAYING:
		return
	for i in world.tugs.size():
		# Normal leash yanks reel the dog back without cracking the human's
		# phone; cracks come from actual impacts (lamppost bumps, Gegant hits,
		# hard fling falls, and traffic hazards).
		_tug_was[i] = world.tugs[i].state
		var whirl := world.whirls[i].state
		if whirl == WhirlSim.State.WHIRLING and _whirl_was[i] != WhirlSim.State.WHIRLING:
			whirls += 1
		_whirl_was[i] = whirl
	for i in world.autopilots.size():
		var ap := world.autopilots[i]
		if ap.bumps > _bumps_was[i]:
			cracks[i] += ap.bumps - _bumps_was[i]
			_bumps_was[i] = ap.bumps
		if ap.falls > _falls_was[i]:
			cracks[i] = maxi(cracks[i], mission.cracks)
			_falls_was[i] = ap.falls
	for g in mission.goals.size():
		if done[g] == 0 and _met(g, world):
			done[g] = 1
	if world.hazards != null and world.hazards.hits > _hits_at_start:
		var hit_p := clampi(world.hazards.last_hit_pair, 0, cracks.size() - 1)
		cracks[hit_p] = maxi(cracks[hit_p], mission.cracks)
		_hits_at_start = world.hazards.hits
	if world.gegant != null and world.gegant.bumps > _gegant_bumps_was:
		var bump_p := clampi(world.gegant.last_bump_pair, 0, cracks.size() - 1)
		cracks[bump_p] += world.gegant.bumps - _gegant_bumps_was
		_gegant_bumps_was = world.gegant.bumps
	if endless:
		return
	for c in cracks:
		if c >= mission.cracks:
			_end(State.FAILED, world.tick)
			return
	# Arrived with a route: a human told to stand still (an empty route, as
	# a drive's teleport does) has not walked home.
	var home := true
	for h in world.humans:
		home = home and h.arrived and not h.route.is_empty()
	if home:
		_end(State.FINISHED, world.tick)


func goals_done() -> int:
	return done.count(1)


## One star for finishing, two with at least half the goals done (rounded
## up), three with all of them; none unless finished.
func stars() -> int:
	if state != State.FINISHED:
		return 0
	var n := goals_done()
	var total := done.size()
	if n >= total:
		return 3
	# At least half, rounded up: 3 of 5, 2 of 4.
	return 2 if n * 2 >= total else 1


func write_state(out: StreamPeerBuffer) -> void:
	out.put_u8(state)
	out.put_data(done)
	for c in cracks:
		out.put_32(c)
	out.put_64(ended)
	out.put_32(whirls)
	out.put_32(_bursts_at_start)
	out.put_32(_near_misses_at_start)
	out.put_32(_hits_at_start)
	out.put_32(_boops_at_start)
	out.put_32(_rosettes_at_start)
	out.put_32(_gegant_wraps_at_start)
	out.put_32(_gegant_bumps_was)
	for n in _acts_at_start:
		out.put_32(n)
	out.put_data(_tug_was)
	out.put_data(_whirl_was)
	for n in _bumps_was:
		out.put_32(n)
	for n in _falls_was:
		out.put_32(n)


func _end(s: State, tick: int) -> void:
	state = s
	ended = tick


func _met(index: int, world: SimWorld) -> bool:
	var g := mission.goals[index]
	var ok := false
	match g.kind:
		MissionGoal.Kind.VISIT when g.area != null:
			ok = _entered(index, world)
		MissionGoal.Kind.VISIT:
			for d in world.dogs:
				var off := d.position - g.at
				if Vector2(off.x, off.z).length() <= g.radius:
					ok = true
					break
		MissionGoal.Kind.WRAP:
			for rope in world.ropes:
				if absf(turns_round(rope, g.at)) >= g.amount:
					ok = true
					break
		MissionGoal.Kind.SCATTER:
			var bursts := world.flock.bursts if world.flock != null else 0
			ok = bursts - _bursts_at_start >= g.amount
		MissionGoal.Kind.WHIRL:
			ok = whirls >= g.amount
		MissionGoal.Kind.SNIFF, MissionGoal.Kind.MARK, MissionGoal.Kind.DIG:
			ok = _business_met(g, world.business)
		MissionGoal.Kind.NEAR_MISS:
			var nm := world.hazards.near_misses if world.hazards != null else 0
			ok = nm - _near_misses_at_start >= g.amount
		MissionGoal.Kind.BOOP:
			var bp := world.petanca.boops if world.petanca != null else 0
			ok = bp - _boops_at_start >= g.amount
		MissionGoal.Kind.ROSETTE:
			var r_cnt := world.gegant.rosettes if world.gegant != null else 0
			ok = r_cnt - _rosettes_at_start >= g.amount
		MissionGoal.Kind.WRAP_GEGANT:
			var w_cnt := world.gegant.wraps if world.gegant != null else 0
			ok = w_cnt - _gegant_wraps_at_start >= g.amount
	return ok


## A dog the player steers crossed onto goal `index`'s area this step: off
## it the step before, on it now. Dragged on, or already on, does not count.
func _entered(index: int, world: SimWorld) -> bool:
	var area := mission.goals[index].area
	var base := index * world.dogs.size()
	var met := false
	for i in world.dogs.size():
		var d := world.dogs[i]
		var on := Collide.gap(area, d.position) <= 0.0
		if on and d.steering and _off_area[base + i] == 1:
			met = true
		_off_area[base + i] = 0 if on else 1
	return met


func _business_met(g: MissionGoal, b: DogBusiness) -> bool:
	if b == null:
		return false
	var a: DogBusiness.Act = MissionGoal.ACTS[g.kind]
	if g.solid != null:
		return b.done_at(g.solid, a)
	return b.count(a) - _acts_at_start[a >> 1] >= g.amount  # acts 1, 2, 4 index 0, 1, 2


## Turns the leash makes round `center` on the ground plane, dog to hand.
static func turns_round(rope: RopeSim, center: Vector3) -> float:
	var total := 0.0
	var p := rope.points
	for i in RopeSim.N - 1:
		var ax := p[i].x - center.x
		var az := p[i].z - center.z
		var bx := p[i + 1].x - center.x
		var bz := p[i + 1].z - center.z
		total += SimMath.turn(ax, az, bx, bz)
	return total / TAU
