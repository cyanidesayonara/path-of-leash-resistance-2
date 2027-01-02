class_name HumanMoodSim
extends RefCounted
## Human look-up beats and campaign phone-away arc (docs/specs/human-mood.md):
## Caught Red-Handed scold, Good Dog moments, Heroic Save, and cartoon phone
## juggle, scaled by campaign bond (0.0 -> 1.0). Owned by HumanAutopilot.

enum Beat { NONE, SCOLD_WARN, SCOLD, GOOD_DOG, HERO_SAVE }
enum GoodKind { NONE, MUSICIAN, LANDMARK, BAKERY, FRIENDLY_DOG }

const SCOLD_WARN_TIME := 0.4  # s telegraph before scold braces the leash
const SCOLD_TIME_LO := 2.2  # s scold duration at bond 0.0
const SCOLD_TIME_HI := 1.3  # s scold duration at bond 1.0
const SCOLD_SPOT_RADIUS := 2.6  # m from cafe/stall/flowerbed solid
const SCOLD_HUMAN_RADIUS := 5.5  # m from human to dog
const SCOLD_COOLDOWN := 10.0  # s between scolds
const SCOLD_MASS_LO := 10.0  # braced TugSim human mass at bond 0.0
const SCOLD_MASS_HI := 6.5  # braced TugSim human mass at bond 1.0
const SCOLD_REEL_LO := 0.72  # rope.rest multiplier at bond 0.0
const SCOLD_REEL_HI := 0.84  # rope.rest multiplier at bond 1.0
const SCOLD_MIN_REST := 1.8  # m minimum shortened rest length
const SCOLD_REEL_RATE := 4.5  # m/s reel-in speed during scold
const SCOLD_PLANT_BREAK := 0.45  # s holding PLANT to break scold early

const GOOD_TIME_LO := 4.2  # s at bond 0.0
const GOOD_TIME_HI := 6.5  # s at bond 1.0
const GOOD_PAUSE_TIME := 1.6  # s human pauses to smile/snap/pet
const GOOD_SPOT_RADIUS := 4.5  # m to musician, landmark or bakery
const GOOD_DOG_RADIUS := 2.6  # m to friendly NPC walker dog
const GOOD_BOOST_LO := 1.20  # dog speed multiplier at bond 0.0
const GOOD_BOOST_HI := 1.26  # dog speed multiplier at bond 1.0
const SLACK_MULT := 1.18  # slack leash rest multiplier in TugSim

const HERO_TIME_LO := 3.2  # s at bond 0.0
const HERO_TIME_HI := 4.8  # s at bond 1.0
const HERO_PAUSE_TIME := 1.2  # s brief pat pause
const HERO_EVENT_DELAY := 6.0  # s added to HumanAutopilot.event_timer
const HERO_BOOST_LO := 1.24  # dog speed multiplier at bond 0.0
const HERO_BOOST_HI := 1.30  # dog speed multiplier at bond 1.0

const JUGGLE_TIME := 0.95  # s cartoon phone juggle duration
const JUGGLE_COOLDOWN := 1.6  # s cooldown after juggle ends
const JUGGLE_HAND_UP := 0.55  # m added to human.juggle_up (0.90 -> 1.45 m)

const SCOLD_KINDS: Array[String] = [
	"cafe_table",
	"cafe_chair",
	"menu_board",
	"kiosk",
	"spice_stall",
	"fruit_stand",
	"candy_cart",
	"xiringuito",
	"flower_bed",
]
const LANDMARK_KINDS: Array[String] = [
	"fountain",
	"rambla_fountain",
	"clock_tower",
	"dragon",
	"big_cat",
	"bronze_dog",
	"admiral",
	"lighthouse",
]
const BAKERY_KINDS: Array[String] = ["candy_cart"]

var beat: Beat = Beat.NONE
var good_kind: GoodKind = GoodKind.NONE
var beat_t := 0.0
var pause_t := 0.0
var boost_t := 0.0
var boost_mult := 1.0
var scold_cd := 0.0
var plant_t := 0.0
var juggle_t := 0.0
var juggle_cd := 0.0
var bond := 0.0
var focus := Vector3.ZERO
var scolds := 0
var good_dogs := 0
var hero_saves := 0
var juggles := 0

var _visited: Dictionary[String, bool] = {}
var _musicians: Dictionary[String, Vector3] = {}
var _woofs_was := 0
var _acts_was := 0
var _throws_was := 0
var _scold_active := false
var _good: Array[Solid] = []  # of the street, what is worth stopping for
var _sorted := -1  # how many solids there were when they were picked
var _pending_event_delay := 0.0


## Reads musician anchors from `layout` into every pair's mood sim.
static func bind_world(world: SimWorld, layout: Layout) -> void:
	if layout == null:
		return
	var spots: Dictionary[String, Vector3] = {}
	var ids := layout.anchors.keys()
	ids.sort()
	for id: String in ids:
		var kind: String = layout.anchor_kinds.get(id, "")
		if kind == "musician" or id.begins_with("musician"):
			spots[id] = layout.anchors[id]
	for ap in world.autopilots:
		ap.mood._musicians = spots.duplicate()


## Steps every pair's mood state for one fixed tick.
static func step_all(world: SimWorld, inputs: Array[InputFrame], dt: float) -> void:
	for i in world.autopilots.size():
		if i < world.dogs.size() and i < world.humans.size() and i < world.ropes.size():
			var intent := inputs[i] if i < inputs.size() else InputFrame.new()
			world.autopilots[i].mood.step_pair(world, i, intent, dt)


func add_musician(id: String, at: Vector3) -> void:
	_musicians[id] = at


func reset() -> void:
	beat = Beat.NONE
	good_kind = GoodKind.NONE
	beat_t = 0.0
	pause_t = 0.0
	boost_t = 0.0
	boost_mult = 1.0
	scold_cd = 0.0
	plant_t = 0.0
	juggle_t = 0.0
	juggle_cd = 0.0
	focus = Vector3.ZERO
	_scold_active = false
	_pending_event_delay = 0.0


func reset_all() -> void:
	reset()
	scolds = 0
	good_dogs = 0
	hero_saves = 0
	juggles = 0
	_visited.clear()
	_woofs_was = 0
	_acts_was = 0
	_throws_was = 0


func is_scolding() -> bool:
	return beat == Beat.SCOLD_WARN or beat == Beat.SCOLD


func is_juggling() -> bool:
	return juggle_t > 0.0


func human_paused() -> bool:
	return beat == Beat.SCOLD_WARN or beat == Beat.SCOLD or pause_t > 0.0


func phone_pocketed() -> bool:
	return beat == Beat.GOOD_DOG or beat == Beat.HERO_SAVE


func eyes_off_phone() -> bool:
	return beat != Beat.NONE or juggle_t > 0.0


func _is_slack() -> bool:
	return beat == Beat.GOOD_DOG or beat == Beat.HERO_SAVE


func _speed_boost() -> float:
	return boost_mult if boost_t > 0.0 else 1.0


func scold_duration() -> float:
	return lerpf(SCOLD_TIME_LO, SCOLD_TIME_HI, clampf(bond, 0.0, 1.0))


func scold_mass() -> float:
	return lerpf(SCOLD_MASS_LO, SCOLD_MASS_HI, clampf(bond, 0.0, 1.0))


func scold_rest(base_rest: float) -> float:
	var share := lerpf(SCOLD_REEL_LO, SCOLD_REEL_HI, clampf(bond, 0.0, 1.0))
	return maxf(SCOLD_MIN_REST, base_rest * share)


func good_duration() -> float:
	return lerpf(GOOD_TIME_LO, GOOD_TIME_HI, clampf(bond, 0.0, 1.0))


func good_boost() -> float:
	return lerpf(GOOD_BOOST_LO, GOOD_BOOST_HI, clampf(bond, 0.0, 1.0))


func hero_duration() -> float:
	return lerpf(HERO_TIME_LO, HERO_TIME_HI, clampf(bond, 0.0, 1.0))


func hero_boost() -> float:
	return lerpf(HERO_BOOST_LO, HERO_BOOST_HI, clampf(bond, 0.0, 1.0))


## Triggered externally when the dog saves their human from a threat.
func trigger_hero_save(from: Vector3) -> void:
	beat = Beat.HERO_SAVE
	good_kind = GoodKind.NONE
	beat_t = hero_duration()
	pause_t = HERO_PAUSE_TIME
	boost_t = beat_t
	boost_mult = hero_boost()
	focus = from
	plant_t = 0.0
	hero_saves += 1
	_pending_event_delay += HERO_EVENT_DELAY


func step_pair(world: SimWorld, i: int, intent: InputFrame, dt: float) -> void:
	var ap := world.autopilots[i]
	var human := world.humans[i]
	var dog := world.dogs[i]
	var rope := world.ropes[i]
	var tug := world.tugs[i]
	var whirl := world.whirls[i]
	if _pending_event_delay > 0.0:
		ap.event_timer += _pending_event_delay
		_pending_event_delay = 0.0
	if scold_cd > 0.0:
		scold_cd = maxf(0.0, scold_cd - dt)
	if pause_t > 0.0:
		pause_t = maxf(0.0, pause_t - dt)
	if boost_t > 0.0:
		boost_t = maxf(0.0, boost_t - dt)
		if boost_t <= 0.0:
			boost_mult = 1.0
	if _scold_active and beat != Beat.SCOLD:
		rope.rest = tug.base_rest
		_scold_active = false
		tug.scold_mass = 0.0
	var in_boss := world.boss != null and not world.boss.settled()
	var blocked := ap.is_fallen() or whirl.is_active() or human.water >= SwimSea.DEEP or in_boss
	if blocked:
		if is_scolding():
			_end_scold(rope, tug)
		elif beat != Beat.NONE:
			_clear_beat()
	else:
		_step_beat(dog, rope, tug, intent, dt)
	var acted := _dog_acted(world, i, dog)
	var can_start := not blocked and ap.state != HumanAutopilot.State.STUMBLE
	if beat == Beat.NONE and can_start:
		if scold_cd <= 0.0 and acted and _near_scold(world.solids, dog.position):
			if _dist_xz(human.position, dog.position) <= SCOLD_HUMAN_RADIUS:
				_start_scold(ap, dog.position)
		if beat == Beat.NONE:
			_check_good_dog(world, ap, human, dog)
	_step_juggle(ap, tug, whirl, dt)
	human.juggle_up = JUGGLE_HAND_UP if juggle_t > 0.0 and not whirl.is_active() else 0.0
	dog.boost = _speed_boost()
	tug.slack_mult = SLACK_MULT if _is_slack() else 1.0
	if beat != Beat.SCOLD:
		tug.scold_mass = 0.0


func write_state(out: StreamPeerBuffer) -> void:
	if _pristine():
		return
	out.put_u8(1)
	out.put_u8(beat)
	out.put_u8(good_kind)
	out.put_double(beat_t)
	out.put_double(pause_t)
	out.put_double(boost_t)
	out.put_double(boost_mult)
	out.put_double(scold_cd)
	out.put_double(plant_t)
	out.put_double(juggle_t)
	out.put_double(juggle_cd)
	out.put_double(bond)
	out.put_double(focus.x)
	out.put_double(focus.y)
	out.put_double(focus.z)
	out.put_32(scolds)
	out.put_32(good_dogs)
	out.put_32(hero_saves)
	out.put_32(juggles)
	out.put_32(_woofs_was)
	out.put_32(_acts_was)
	out.put_32(_throws_was)
	out.put_u8(1 if _scold_active else 0)
	out.put_double(_pending_event_delay)
	var keys := _visited.keys()
	keys.sort()
	out.put_32(keys.size())
	for k: String in keys:
		out.put_utf8_string(k)


func _pristine() -> bool:
	return (
		beat == Beat.NONE
		and good_kind == GoodKind.NONE
		and beat_t == 0.0
		and pause_t == 0.0
		and boost_t == 0.0
		and boost_mult == 1.0
		and scold_cd == 0.0
		and plant_t == 0.0
		and juggle_t == 0.0
		and juggle_cd == 0.0
		and bond == 0.0
		and focus == Vector3.ZERO
		and scolds == 0
		and good_dogs == 0
		and hero_saves == 0
		and juggles == 0
		and _visited.is_empty()
		and _woofs_was == 0
		and _acts_was == 0
		and _throws_was == 0
		and not _scold_active
		and _pending_event_delay == 0.0
	)


func _step_beat(dog: DogSim, rope: RopeSim, tug: TugSim, intent: InputFrame, dt: float) -> void:
	match beat:
		Beat.SCOLD_WARN:
			focus = dog.position
			if _scold_broken(dog, rope, intent, dt):
				_end_scold(rope, tug)
				return
			beat_t -= dt
			if beat_t <= 0.0:
				beat = Beat.SCOLD
				beat_t = scold_duration()
				scolds += 1
				_scold_active = true
		Beat.SCOLD:
			focus = dog.position
			if _scold_broken(dog, rope, intent, dt):
				_end_scold(rope, tug)
				return
			beat_t -= dt
			if beat_t <= 0.0:
				_end_scold(rope, tug)
				return
			tug.scold_mass = scold_mass()
			var want := scold_rest(tug.base_rest)
			rope.rest = move_toward(rope.rest, want, SCOLD_REEL_RATE * dt)
		Beat.GOOD_DOG, Beat.HERO_SAVE:
			beat_t -= dt
			if beat_t <= 0.0:
				_clear_beat()


func _scold_broken(dog: DogSim, rope: RopeSim, intent: InputFrame, dt: float) -> bool:
	if rope.contacts > 0 and rope.nearest_pole >= 0:
		return true
	if dog.planted or intent.held(InputFrame.Act.PLANT):
		if dog.immovable():
			return true
		plant_t += dt
		if plant_t >= SCOLD_PLANT_BREAK:
			return true
	else:
		plant_t = 0.0
	return false


func _start_scold(ap: HumanAutopilot, at: Vector3) -> void:
	beat = Beat.SCOLD_WARN
	good_kind = GoodKind.NONE
	beat_t = SCOLD_WARN_TIME
	pause_t = SCOLD_WARN_TIME
	plant_t = 0.0
	focus = at
	_calm_autopilot(ap)


func _end_scold(rope: RopeSim, tug: TugSim) -> void:
	if _scold_active:
		rope.rest = tug.base_rest
		_scold_active = false
	tug.scold_mass = 0.0
	beat = Beat.NONE
	good_kind = GoodKind.NONE
	beat_t = 0.0
	pause_t = 0.0
	plant_t = 0.0
	scold_cd = SCOLD_COOLDOWN


## The other pair's dog has come up to them mid-scold: they let it go, and are
## charmed (docs/specs/coop.md). No Good Dog moment of their own dog's.
func bail_out(rope: RopeSim, tug: TugSim, at: Vector3) -> void:
	_end_scold(rope, tug)
	beat = Beat.GOOD_DOG
	beat_t = good_duration()
	pause_t = GOOD_PAUSE_TIME
	focus = at


func _clear_beat() -> void:
	beat = Beat.NONE
	good_kind = GoodKind.NONE
	beat_t = 0.0
	pause_t = 0.0
	plant_t = 0.0


func _calm_autopilot(ap: HumanAutopilot) -> void:
	ap.cancel_telegraph()
	ap.bump_warn = false
	if ap.state != HumanAutopilot.State.FALLEN and ap.state != HumanAutopilot.State.STUMBLE:
		ap.state = HumanAutopilot.State.WALK
		ap.state_t = 0.0


func _dog_acted(world: SimWorld, i: int, dog: DogSim) -> bool:
	var acted := false
	if dog.woofs > _woofs_was:
		acted = true
	_woofs_was = dog.woofs
	if dog.throws > _throws_was or dog.dug > 0.0:
		acted = true
	_throws_was = dog.throws
	if world.business != null and i < world.business.act.size():
		var cur := world.business.act[i]
		if cur == DogBusiness.Act.MARK or cur == DogBusiness.Act.DIG:
			acted = true
		var total := world.business.naughty[i]
		if total > _acts_was:
			acted = true
		_acts_was = total
	return acted


func _check_good_dog(world: SimWorld, ap: HumanAutopilot, human: HumanSim, dog: DogSim) -> void:
	var m_ids := _musicians.keys()
	m_ids.sort()
	for id: String in m_ids:
		if _visited.has(id):
			continue
		var at := _musicians[id]
		if _dist_xz(human.position, at) <= GOOD_SPOT_RADIUS:
			_start_good_dog(ap, id, GoodKind.MUSICIAN, at)
			return
	if _sorted != world.solids.size():
		_sorted = world.solids.size()
		_good = world.solids.filter(
			func(s: Solid) -> bool: return _good_solid_kind(s) != GoodKind.NONE
		)
	for s in _good:
		if _visited.has(s.id):
			continue
		var kind := _good_solid_kind(s)
		if Collide.gap(s, human.position) <= GOOD_SPOT_RADIUS:
			_start_good_dog(ap, s.id, kind, s.center)
			return
	if world.crowd != null:
		for wi in world.crowd.rope_owner:
			if _dist_xz(human.position, world.crowd.dog_pos[wi]) > GOOD_DOG_RADIUS:
				continue
			var cid := "crowd_dog_%d" % wi
			if _visited.has(cid):
				continue
			var dp := world.crowd.dog_pos[wi]
			if _dist_xz(dog.position, dp) <= GOOD_DOG_RADIUS:
				_start_good_dog(ap, cid, GoodKind.FRIENDLY_DOG, dp)
				return


func _start_good_dog(ap: HumanAutopilot, spot_id: String, kind: GoodKind, at: Vector3) -> void:
	_visited[spot_id] = true
	beat = Beat.GOOD_DOG
	good_kind = kind
	beat_t = good_duration()
	pause_t = GOOD_PAUSE_TIME
	boost_t = beat_t
	boost_mult = good_boost()
	focus = at
	plant_t = 0.0
	good_dogs += 1
	_calm_autopilot(ap)


func _step_juggle(ap: HumanAutopilot, tug: TugSim, whirl: WhirlSim, dt: float) -> void:
	if ap.is_fallen() or phone_pocketed() or whirl.is_active():
		juggle_t = 0.0
		return
	if juggle_t > 0.0:
		juggle_t = maxf(0.0, juggle_t - dt)
		if juggle_t <= 0.0:
			juggle_cd = JUGGLE_COOLDOWN
		return
	if juggle_cd > 0.0:
		juggle_cd = maxf(0.0, juggle_cd - dt)
		return
	var hauled := ap.state == HumanAutopilot.State.STUMBLE and ap.hauled
	if tug.state == TugSim.Conv.YANK or hauled:
		juggle_t = JUGGLE_TIME
		juggles += 1


static func _near_scold(solids: Array[Solid], at: Vector3) -> bool:
	for s in solids:
		if s.kind != null and s.kind.id in SCOLD_KINDS:
			if Collide.gap(s, at) <= SCOLD_SPOT_RADIUS:
				return true
	return false


static func _good_solid_kind(s: Solid) -> GoodKind:
	if s.kind == null:
		return GoodKind.NONE
	var k := s.kind.id
	if k in LANDMARK_KINDS:
		return GoodKind.LANDMARK
	if k in BAKERY_KINDS:
		return GoodKind.BAKERY
	if k == "spice_stall" and (s.variant == "bakery" or "bakery" in s.id.to_lower()):
		return GoodKind.BAKERY
	return GoodKind.NONE


static func _dist_xz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
