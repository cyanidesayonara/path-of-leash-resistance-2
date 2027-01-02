class_name ComboSim
extends RefCounted
## One pair's combo (docs/specs/combos.md): the leash's verbs scored as
## tricks, chained inside a window into a multiplier, banked when the window
## runs out and lost when the pair's phone takes a knock. Reads what the sim
## already does and changes none of it.

enum Trick {
	WRAP,
	WHIRL,
	FLING,
	SUPER_WHIRL,
	SCATTER,
	SNACK,
	TUMBLE,
	DUNK,
	GOOD_DOG,
	HERO_SAVE,
	KNOCKOUT,
	LEASH_WORD,
	TEAM_SAVE,
	MAYPOLE,
	SYNC_WHIRL,
	ARREST,
	PUPPY_EYES,
	TREASURE,
	SARDINE,
	SAND_NAP,
	GUARD_DOG,
	PHOTOBOMB
}

const NAMES: Array[String] = [
	"WRAP",
	"WHIRL",
	"FLING",
	"SUPER WHIRL",
	"SCATTER",
	"SNACK",
	"TUMBLE",
	"DUNK",
	"GOOD DOG",
	"HEROIC SAVE",
	"KNOCKOUT",
	"L-E-A-S-H",
	"TEAM SAVE",
	"MAYPOLE",
	"SYNC WHIRL",
	"BUSTED",
	"PUPPY EYES",
	"TREASURE",
	"SARDINE",
	"SAND NAP",
	"GUARD DOG",
	"PHOTOBOMB",
]
const POINTS: Array[int] = [
	100,
	250,
	400,
	600,
	150,
	50,
	200,
	300,
	150,
	500,
	500,
	500,
	600,
	450,
	550,
	700,
	350,
	400,
	300,
	300,
	300,
	300,
]
## The trick in each small scene (StreetScenes).
const SCENES: Dictionary[String, Trick] = {
	"grill": Trick.SARDINE,
	"bury": Trick.SAND_NAP,
	"lunch": Trick.GUARD_DOG,
	"photo": Trick.PHOTOBOMB,
}
## A repeat in the same chain is worth half the last of its kind, never less.
const REPEAT_MIN := 10
## Seconds a chain stays open after its last trick (PoLR 1's combo window).
const WINDOW := 4.0  # s
## The first wrap: the coil a whirl arms at, measured as the whirl does.
const WRAP_START := WhirlSim.ARM_TURNS
## Each further wrap is one more whole turn round the same pole.
const WRAP_EACH := 1.0  # turns
## A coil under this has come undone: the next wrap starts over.
const WRAP_RESET := 0.25  # turns

var pair := 0
var score := 0
## The open chain: its points, its multiplier (one per trick), its tricks.
var points := 0
var multiplier := 0
var tricks := PackedInt32Array()
## Seconds the open chain has left.
var window := 0.0
## Chains banked and lost so far, and the last of each, for the HUD.
var banks := 0
var losses := 0
var last_banked := 0
var last_lost := 0
var _wraps := 0
var _wrap_pole := -1
var _whirl_was := 0
var _bumps_was := 0
var _falls_was := 0
var _bursts_was := 0
var _hits_was := 0
var _snacks_was := 0
var _tumbles_was := 0
var _gegant_was := 0
var _mission_was := 0
var _good_was := 0
var _hero_was := 0
var _pest_kos_was := 0
var _pest_hits_was := 0
var _letters_done := false
var _find_done := false
var _maypoles_was := 0
var _sync_whirls_was := 0
var _team_saves_was := 0
var _catches_was := 0
var _bails_was := 0
var _scenes_was: Dictionary[String, int] = {}
## Their human has been afloat since they were last dry (SwimSea).
var _dunked := false


func _init(p_pair: int, world: SimWorld) -> void:
	pair = p_pair
	_whirl_was = world.whirls[pair].state
	_bumps_was = world.autopilots[pair].bumps
	_falls_was = world.autopilots[pair].falls
	_bursts_was = world.flock.bursts if world.flock != null else 0
	_hits_was = world.hazards.hits if world.hazards != null else 0
	_snacks_was = _snacks(world)
	_tumbles_was = _tumbles(world)
	_gegant_was = world.gegant.bumps if world.gegant != null else 0
	_mission_was = world.mission.state if world.mission != null else 0
	_good_was = world.autopilots[pair].mood.good_dogs
	_hero_was = world.autopilots[pair].mood.hero_saves
	_pest_kos_was = _pest_kos(world)
	_pest_hits_was = _pest_hits(world)
	_letters_done = world.letters != null and world.letters.completed
	_find_done = world.buried != null and world.buried.found_by >= 0
	if world.scenes != null:
		for what in world.scenes.all:
			_scenes_was[what] = world.scenes.all[what].won[pair]
	if world.coop != null:
		_maypoles_was = world.coop.maypoles
		_sync_whirls_was = world.coop.sync_whirls
		_team_saves_was = world.coop.team_saves
		_catches_was = world.coop.catches
		_bails_was = world.coop.bails


## After the world's step: knocks first (a fling that lands hard cracks the
## phone, which loses the chain), then the tricks, then the window.
func step(world: SimWorld, dt: float) -> void:
	# a walk that has ended scores nothing more behind its results card
	if world.mission != null and _mission_was != MissionSim.State.PLAYING:
		return
	if _cracked(world):
		lose()
	var whirl := world.whirls[pair]
	_step_wrap(world.ropes[pair], world.rope_obstacles, whirl.state != WhirlSim.State.IDLE)
	if whirl.state == WhirlSim.State.WHIRLING and _whirl_was != WhirlSim.State.WHIRLING:
		add(Trick.WHIRL)
	var landed := whirl.state == WhirlSim.State.COOLDOWN and not whirl.hard_hit
	if _whirl_was == WhirlSim.State.FLUNG and landed:
		add(Trick.SUPER_WHIRL if whirl.super_spin else Trick.FLING)
	_whirl_was = whirl.state
	if world.flock != null and world.flock.bursts > _bursts_was:
		_bursts_was = world.flock.bursts
		if world.flock.burst_by == pair:
			add(Trick.SCATTER)
	if _snacks(world) > _snacks_was:
		_snacks_was = _snacks(world)
		add(Trick.SNACK)
	if world.letters != null and world.letters.completed and not _letters_done:
		_letters_done = true
		if world.letters.completed_by == pair:
			add(Trick.LEASH_WORD)
	if world.buried != null and world.buried.found_by >= 0 and not _find_done:
		_find_done = true
		if world.buried.found_by == pair:
			add(Trick.TREASURE)
	if world.scenes != null:
		for what in world.scenes.all:
			while world.scenes.all[what].won[pair] > _scenes_was[what]:
				_scenes_was[what] += 1
				add(SCENES[what])
	if world.coop != null:
		while world.coop.maypoles > _maypoles_was:
			_maypoles_was += 1
			add(Trick.MAYPOLE)
		while world.coop.sync_whirls > _sync_whirls_was:
			_sync_whirls_was += 1
			add(Trick.SYNC_WHIRL)
		while world.coop.team_saves > _team_saves_was:
			_team_saves_was += 1
			add(Trick.TEAM_SAVE)
		while world.coop.catches > _catches_was:
			_catches_was += 1
			add(Trick.ARREST)
		while world.coop.bails > _bails_was:
			_bails_was += 1
			add(Trick.PUPPY_EYES)
	if _tumbles(world) != _tumbles_was:
		if _tumbles(world) > _tumbles_was:
			add(Trick.TUMBLE)
		_tumbles_was = _tumbles(world)
	var pk := _pest_kos(world)
	if pk > _pest_kos_was:
		_pest_kos_was = pk
		add(Trick.KNOCKOUT)
	var wet := world.humans[pair].water
	if wet >= SwimSea.DEEP and not _dunked:
		_dunked = true
		add(Trick.DUNK)
	_dunked = _dunked and wet > 0.0
	var mood := world.autopilots[pair].mood
	while mood.good_dogs > _good_was:
		_good_was += 1
		add(Trick.GOOD_DOG)
	while mood.hero_saves > _hero_was:
		_hero_was += 1
		add(Trick.HERO_SAVE)
	if multiplier > 0 and not whirl.is_active():
		window -= dt
		if window <= 0.0:
			bank()
	if world.mission != null and world.mission.state != _mission_was:
		_mission_was = world.mission.state
		if world.mission.state == MissionSim.State.FINISHED:
			bank()
		elif world.mission.state == MissionSim.State.FAILED:
			lose()


## What `trick` is worth now: half the last of its kind already in the chain.
func worth(trick: Trick) -> int:
	var repeats := 0
	for t in tricks:
		if t == trick:
			repeats += 1
	return maxi(REPEAT_MIN, POINTS[trick] >> repeats)


func add(trick: Trick) -> void:
	points += worth(trick)
	multiplier += 1
	tricks.append(trick)
	window = WINDOW


## The open chain's points times its multiplier go to the score.
func bank() -> void:
	if multiplier == 0:
		return
	last_banked = points * multiplier
	score += last_banked
	banks += 1
	_clear()


## The open chain is dropped unbanked.
func lose() -> void:
	if multiplier == 0:
		return
	last_lost = points * multiplier
	losses += 1
	_clear()


## The open chain's worth if it banked now.
func open_worth() -> int:
	return points * multiplier


func write_state(out: StreamPeerBuffer) -> void:
	out.put_64(score)
	out.put_64(points)
	out.put_32(multiplier)
	out.put_32(tricks.size())
	for t in tricks:
		out.put_u8(t)
	out.put_double(window)
	out.put_32(banks)
	out.put_32(losses)
	out.put_64(last_banked)
	out.put_64(last_lost)
	out.put_32(_wraps)
	out.put_32(_wrap_pole)
	out.put_u8(_whirl_was)
	for n: int in [_bumps_was, _falls_was, _bursts_was, _hits_was, _gegant_was, _mission_was]:
		out.put_32(n)
	if _dunked:
		out.put_u8(1)
	if _good_was > 0:
		out.put_32(_good_was)
	if _hero_was > 0:
		out.put_32(_hero_was)
	if _pest_kos_was > 0 or _pest_hits_was > 0:
		out.put_32(_pest_kos_was)
		out.put_32(_pest_hits_was)
	if _letters_done:
		out.put_u8(1)
	if _find_done:
		out.put_u8(2)
	if _maypoles_was > 0 or _sync_whirls_was > 0 or _team_saves_was > 0:
		out.put_32(_maypoles_was)
		out.put_32(_sync_whirls_was)
		out.put_32(_team_saves_was)
	if _catches_was > 0 or _bails_was > 0:
		out.put_32(_catches_was)
		out.put_32(_bails_was)


func _clear() -> void:
	points = 0
	multiplier = 0
	tricks.clear()
	window = 0.0


## What this pair's dog has eaten off the street, or out of a sleeping man's lap.
func _snacks(world: SimWorld) -> int:
	var n := world.scenes.ate(pair) if world.scenes != null else 0
	return (
		n
		+ (world.snacks.had[pair] if world.snacks != null and pair < world.snacks.had.size() else 0)
	)


## The big-heads and street pests this pair's leash or pole-dodge sat down.
func _tumbles(world: SimWorld) -> int:
	var n := world.capgrossos.tumbles[pair] if world.capgrossos != null else 0
	n += world.cremada.tumbles[pair] if world.cremada != null else 0
	if world.pests != null and pair < world.pests.trips.size():
		n += world.pests.trips[pair] + world.pests.dodges[pair]
	return n


func _pest_kos(world: SimWorld) -> int:
	return world.pests.kos[pair] if world.pests != null and pair < world.pests.kos.size() else 0


func _pest_hits(world: SimWorld) -> int:
	return world.pests.hits[pair] if world.pests != null and pair < world.pests.hits.size() else 0


## Any knock to this pair's phone since the last step.
func _cracked(world: SimWorld) -> bool:
	var hit := false
	var ap := world.autopilots[pair]
	if ap.bumps > _bumps_was or ap.falls > _falls_was:
		hit = true
	_bumps_was = ap.bumps
	_falls_was = ap.falls
	if world.hazards != null and world.hazards.hits > _hits_was:
		hit = hit or world.hazards.last_hit_pair == pair
		_hits_was = world.hazards.hits
	if world.gegant != null and world.gegant.bumps > _gegant_was:
		hit = hit or world.gegant.last_bump_pair == pair
		_gegant_was = world.gegant.bumps
	var ph := _pest_hits(world)
	if ph > _pest_hits_was:
		hit = true
		_pest_hits_was = ph
	return hit


## WRAP at a whirl-ready coil round a pole, and at each whole turn more.
## The coil is measured as the whirl measures it. Only a coil wound while a
## pole is the rope's nearest contact and no whirl runs (`whirling`: the
## human whirls, flies or settles) scores; otherwise the count follows the
## coil without scoring, so a contact that flickers between a pole, a bench
## and nothing, or a whirl that unwinds and winds the coil, adds nothing.
func _step_wrap(rope: RopeSim, obs: RopeObstacles, whirling: bool) -> void:
	var pole := rope.nearest_pole
	var on_pole := pole >= 0 and pole < obs.size() and obs.is_pole(pole)
	var coil := absf(rope.nearest_pole_coil) / TAU if on_pole else 0.0
	var turns := maxf(coil, absf(rope.static_winding))
	if turns < WRAP_RESET:
		_wraps = 0
	if whirling or not on_pole or pole != _wrap_pole:
		_wrap_pole = pole if on_pole else -1
		_wraps = maxi(_wraps, wraps_in(turns)) if turns >= WRAP_RESET else 0
		return
	while turns >= WRAP_START + WRAP_EACH * _wraps:
		_wraps += 1
		add(Trick.WRAP)


## Whole wraps a coil of `turns` holds: none under WRAP_START.
static func wraps_in(turns: float) -> int:
	if turns < WRAP_START:
		return 0
	return 1 + floori((turns - WRAP_START) / WRAP_EACH)
