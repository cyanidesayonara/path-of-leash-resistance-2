class_name MissionSim
extends RefCounted
## A mission being played (docs/specs/missions.md): which goals are done,
## each phone's cracks, and whether it is playing, finished or failed.
## Steps last in SimWorld.step and is in the state hash.

enum State { PLAYING, FINISHED, FAILED }

## s a human stands waiting for a lesson before they walk on without it.
const WAIT_MOST := 150.0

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
## Watching only (a Llista, docs/specs/llista.md): goals are met, but
## cracks are not counted and the walk never ends.
var watch_only := false
## The part a boss is in, 0 without one: where a lost fight starts again.
var boss_part := 0
var _bursts_at_start := 0
var _near_misses_at_start := 0
var _hits_at_start := 0
var _boops_at_start := 0
var _saves_at_start := 0
var _slams_at_start := 0
var _clean_at_start := 0
var _dry_at_start := 0
var _ollies_at_start := 0
var _chairs_at_start := 0
var _bells_at_start := 0
var _letters_at_start := 0
var _castells_at_start := 0
var _kites_at_start := 0
var _boars_at_start := 0
var _rosettes_at_start := 0
var _gegant_wraps_at_start := 0
var _gegant_bumps_was := 0
var _pest_pick_at_start := 0
var _pest_dog_at_start := 0
var _pest_ko_at_start := 0
## Per pair, the knocks already counted: the unicycle's, the firecrackers'.
var _knocks_was := PackedInt32Array()
## Per pair, the boss's hits already counted.
var _boss_hits := PackedInt32Array()
## The sniffs, marks and digs at the start.
var _acts_at_start := PackedInt32Array([0, 0, 0])
## Per pair, last step's tug and whirl states: a yank or a whirl counts
## when it begins.
var _tug_was := PackedByteArray()
var _whirl_was := PackedByteArray()
var _bumps_was := PackedInt32Array()
var _falls_was := PackedInt32Array()
## Per goal, 1 once a dog has been off its area: a walk that starts on a
## plaza has not arrived there (MissionGoal.area).
var _off_area := PackedByteArray()
## Per human, the ticks they have waited for lessons, and 1 while they do.
var _waited := PackedInt32Array()
var _waiting := PackedByteArray()
## The ticks a dog and her human have both been afloat.
var _swum := 0


func _init(m: Mission, world: SimWorld) -> void:
	mission = m.for_players(world.dogs.size())
	done.resize(mission.goals.size())
	_off_area.resize(mission.goals.size())
	cracks.resize(world.humans.size())
	_waited.resize(world.humans.size())
	_waiting.resize(world.humans.size())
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
	for i in cracks.size():
		_knocks_was.append(_knocks(world, i))
	_saves_at_start = world.traca.saves if world.traca != null else 0
	_clean_at_start = world.spray.clean if world.spray != null else 0
	_ollies_at_start = world.skater.jumped if world.skater != null else 0
	_chairs_at_start = world.chairs.saves if world.chairs != null else 0
	_bells_at_start = world.bell.rings if world.bell != null else 0
	_letters_at_start = world.letters.found if world.letters != null else 0
	_dry_at_start = world.wave.clean if world.wave != null else 0
	_kites_at_start = world.kite.caught if world.kite != null else 0
	_boars_at_start = world.boars.seen_off if world.boars != null else 0
	_castells_at_start = world.pinya.clean if world.pinya != null else 0
	_slams_at_start = world.domino.saves if world.domino != null else 0
	_boops_at_start = world.petanca.boops if world.petanca != null else 0
	if world.gegant != null:
		_rosettes_at_start = world.gegant.rosettes
		_gegant_wraps_at_start = world.gegant.wraps
		_gegant_bumps_was = world.gegant.bumps
	if world.pests != null:
		_pest_pick_at_start = world.pests.cleared_pickpockets
		_pest_dog_at_start = world.pests.cleared_dogs
		_pest_ko_at_start = world.pests.cleared_kos
	if world.business != null:
		_acts_at_start = PackedInt32Array(
			[world.business.sniffs, world.business.marks, world.business.digs]
		)


func step(world: SimWorld) -> void:
	if state != State.PLAYING:
		return
	if world.solid_grid.sea != null:
		_swum += _swimming(world)
	if watch_only:
		_step_watch(world)
		return
	if mission.waits():
		_step_waits(world)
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
	for i in cracks.size():
		var knocks := _knocks(world, i)
		cracks[i] += knocks - _knocks_was[i]
		_knocks_was[i] = knocks
	if world.gegant != null and world.gegant.bumps > _gegant_bumps_was:
		var bump_p := clampi(world.gegant.last_bump_pair, 0, cracks.size() - 1)
		cracks[bump_p] += world.gegant.bumps - _gegant_bumps_was
		_gegant_bumps_was = world.gegant.bumps
	if world.boss != null:
		boss_part = world.boss.part()
		_boss_hits.resize(cracks.size())
		for i in cracks.size():
			cracks[i] += world.boss.hits[i] - _boss_hits[i]
			_boss_hits[i] = world.boss.hits[i]
	if mission.lessons:  # the whirl it asks for can end in a kiosk
		for i in cracks.size():
			cracks[i] = mini(cracks[i], mission.cracks - 1)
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


func _step_watch(world: SimWorld) -> void:
	for i in world.whirls.size():
		var whirl := world.whirls[i].state
		if whirl == WhirlSim.State.WHIRLING and _whirl_was[i] != WhirlSim.State.WHIRLING:
			whirls += 1
		_whirl_was[i] = whirl
	for g in mission.goals.size():
		if done[g] == 0 and _met(g, world):
			done[g] = 1


## The goal a walk of lessons is at: the first not met, -1 when all are.
func lesson() -> int:
	return done.find(0)


## A human stands at a goal's route point (`waits`) until it is met, quietly: an
## event of the autopilot's would walk them into the lamp they wait by.
func _step_waits(world: SimWorld) -> void:
	for i in world.humans.size():
		var h := world.humans[i]
		var wait := false
		for g in mission.goals.size():
			var at := mission.goals[g].waits
			wait = wait or (at >= 0 and done[g] == 0 and h.next == at + 1)
		wait = wait and _waited[i] < WAIT_MOST * SimClock.HZ
		if wait:
			_waited[i] += 1
		if wait == (_waiting[i] == 1):
			continue
		_waiting[i] = 1 if wait else 0
		h.waiting = wait
		world.autopilots[i].enabled = not wait


func all_done() -> bool:
	return goals_done() == mission.core_goals()


## The mission's own goals done, without the co-op extras (Mission.bonus).
func goals_done() -> int:
	return done.slice(0, mission.core_goals()).count(1)


## One star for finishing, two with at least half the goals done (rounded
## up), three with all of them; none unless finished.
func stars() -> int:
	if state != State.FINISHED:
		return 0
	var n := goals_done()
	var total := mission.core_goals()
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
	for n in _boss_hits:
		out.put_32(n)
	out.put_data(_tug_was)
	out.put_data(_whirl_was)
	for n in _bumps_was:
		out.put_32(n)
	for n in _falls_was:
		out.put_32(n)
	out.put_data(_off_area)
	if mission.waits():
		for n in _waited:
			out.put_32(n)
		out.put_data(_waiting)
	if _swum > 0:
		out.put_32(_swum)


func _end(s: State, tick: int) -> void:
	state = s
	ended = tick


func _met(index: int, world: SimWorld) -> bool:
	var g := mission.goals[index]
	var ok := false
	match g.kind:
		MissionGoal.Kind.VISIT when g.area != null:
			ok = _arrived(index, world)
		MissionGoal.Kind.VISIT:
			for d in world.dogs:
				var off := d.position - g.at
				if Vector2(off.x, off.z).length() <= g.radius and _on_floor(world, off.y):
					ok = true
					break
		MissionGoal.Kind.WRAP:
			for i in world.ropes.size():
				var up := world.dogs[i].position.y - g.foot
				if absf(turns_round(world.ropes[i], g.at)) >= g.amount and _on_floor(world, up):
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
		MissionGoal.Kind.BOSS:
			ok = world.boss != null and world.boss.parts_done() >= g.amount
		MissionGoal.Kind.CHASE:
			var chase := world.boss as SweeperSim
			ok = chase != null and chase.tally(g.what) >= g.amount
		MissionGoal.Kind.FUNICULAR:
			for d in world.dogs:
				ok = ok or world.funicular.passes(d.position, g.radius, world.tick)
		MissionGoal.Kind.TRACA:
			ok = world.traca.saves - _saves_at_start >= g.amount
		MissionGoal.Kind.SPARKS when world.cremada != null:
			for n in world.cremada.dances:
				ok = ok or n >= g.amount
		MissionGoal.Kind.CREMADA when world.cremada != null:
			ok = world.cremada.watched
		MissionGoal.Kind.DOMINO:
			ok = world.domino.saves - _slams_at_start >= g.amount
		MissionGoal.Kind.SPRAY:
			ok = world.spray.clean - _clean_at_start >= g.amount
		MissionGoal.Kind.OLLIE when world.skater != null:
			ok = world.skater.jumped - _ollies_at_start >= g.amount
		MissionGoal.Kind.CHAIRS:
			ok = world.chairs.saves - _chairs_at_start >= g.amount
		MissionGoal.Kind.BELL when world.bell != null:
			ok = world.bell.rings - _bells_at_start >= g.amount
		MissionGoal.Kind.LETTERS when world.letters != null:
			ok = world.letters.found - _letters_at_start >= g.amount
		MissionGoal.Kind.FIND when world.buried != null:
			ok = world.buried.found_by >= 0
		MissionGoal.Kind.SCENE when world.scenes != null:
			ok = world.scenes.tally(g.what) >= g.amount
		MissionGoal.Kind.COOP when world.coop != null:
			ok = world.coop.tally(g.what) >= g.amount
		MissionGoal.Kind.WAVE:
			ok = world.wave.clean - _dry_at_start >= g.amount
		MissionGoal.Kind.KITE:
			ok = world.kite.caught - _kites_at_start >= g.amount
		MissionGoal.Kind.BOAR:
			ok = world.boars.seen_off - _boars_at_start >= g.amount
		MissionGoal.Kind.CASTELL:
			ok = world.pinya.clean - _castells_at_start >= g.amount
		MissionGoal.Kind.TRAIN:
			for d in world.dogs:
				var off := d.position - g.at
				var under := Vector2(off.x, off.z).length() <= g.radius
				ok = ok or (under and world.train.over(d.position, world.tick))
		MissionGoal.Kind.SWIM:
			ok = _swum >= g.amount * SimClock.HZ
		MissionGoal.Kind.COMBO:
			for c in world.combos:
				ok = ok or c.last_banked >= g.amount
		MissionGoal.Kind.PEST when world.pests != null:
			ok = _pest_progress(g.what, world.pests) >= g.amount
	return ok


func _pest_progress(what: String, p: PestSim) -> int:
	match what:
		"pickpocket":
			return p.cleared_pickpockets - _pest_pick_at_start
		"dog":
			return p.cleared_dogs - _pest_dog_at_start
		"ko":
			return p.cleared_kos - _pest_ko_at_start
	return (p.cleared_pickpockets - _pest_pick_at_start) + (p.cleared_dogs - _pest_dog_at_start)


## 1 when a dog and her own human are both off their feet.
static func _swimming(world: SimWorld) -> int:
	for i in mini(world.dogs.size(), world.humans.size()):
		if minf(world.dogs[i].water, world.humans[i].water) >= SwimSea.DEEP:
			return 1
	return 0


static func _knocks(world: SimWorld, pair: int) -> int:
	var n := world.hazards.knocks[pair] if world.hazards != null else 0
	n += world.spray.hits[pair] if world.spray != null else 0
	n += world.skater.hits[pair] if world.skater != null else 0
	n += world.chairs.hits[pair] if world.chairs != null else 0
	n += world.wave.hits[pair] if world.wave != null else 0
	n += world.kite.hits[pair] if world.kite != null else 0
	n += world.cremada.knocks[pair] if world.cremada != null else 0
	n += world.boars.hits[pair] if world.boars != null else 0
	n += world.pests.hits[pair] if world.pests != null else 0
	n += world.pilones.hits[pair] if world.pilones != null else 0
	n += world.pinya.hits[pair] if world.pinya != null else 0
	n += world.domino.knocks[pair] if world.domino != null else 0
	return n + (world.traca.knocks[pair] if world.traca != null else 0)


## A dog is on goal `index`'s area, having been off it this walk.
func _arrived(index: int, world: SimWorld) -> bool:
	var on := false
	for d in world.dogs:
		on = on or Collide.gap(mission.goals[index].area, d.position) <= 0.0
	if not on:
		_off_area[index] = 1
	return on and _off_area[index] == 1


func _business_met(g: MissionGoal, b: DogBusiness) -> bool:
	if b == null:
		return false
	var a: DogBusiness.Act = MissionGoal.ACTS[g.kind]
	if g.solid != null:
		return b.done_at(g.solid, a)
	return b.count(a) - _acts_at_start[a >> 1] >= g.amount  # acts 1, 2, 4 index 0, 1, 2


## In a house of floors, whether a dog `up` above a goal's foot is on its floor.
static func _on_floor(world: SimWorld, up: float) -> bool:
	return not world.solid_grid.has_slopes or absf(up) < HumanSim.STOREY_OFF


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
