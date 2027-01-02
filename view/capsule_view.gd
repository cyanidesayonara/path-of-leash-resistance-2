class_name CapsuleView
extends Node3D
## The dogs (DogBody) and their humans (HumanBody). Reads the sim and never
## writes it.
## Positions are interpolated between the last two sim ticks, so motion is
## smooth at any frame rate (SimClock.alpha()).

const BRISTLES := 4.5  # m from a thief or a dog who means it
const BRISTLES_BOSS := 9.0  # m
const BRISTLE_AT: Array[int] = [PestSim.State.STALK, PestSim.State.WARN, PestSim.State.ACT]
const DUCK_FROM := 0.35  # m from a bench, a dog that ducks starts to
const WARN_COLOR := Color("#f5a524")
const YANK_COLOR := Color("#e5484d")
const WHIRL_COLOR := Color("#9b5de5")
const FLUNG_COLOR := Color("#f15bb5")
const FALLEN_COLOR := Color("#c94a57")
const TELEGRAPH_COLOR := Color("#ffd166")
const WHIRL_LEAN := 0.45  # rad outward lean while whirling
const FLUNG_LEAN := 0.55  # rad forward lean while flung
const HERDED := 0.45  # m/s of giving way, enough to see
const IN_THE_WAY := 0.75  # m, near enough to have to ask
const TINT := 0.5  # how far a jacket takes the color of the trouble it is in
const PHONE_COLOR := Color("#e8eef2")
const BUBBLE_HEIGHT := 1.72  # m above the human's feet
const BUBBLE_WARN := Color("#ffd166")
const BUBBLE_HERO := Color("#1fc9b7")
## What each of the autopilot's own moods looks like.
const AP_MOODS: Dictionary[HumanAutopilot.State, HumanBody.Mood] = {
	HumanAutopilot.State.STOP: HumanBody.Mood.STOP,
	HumanAutopilot.State.CALL: HumanBody.Mood.CALL,
	HumanAutopilot.State.SELFIE: HumanBody.Mood.SELFIE,
	HumanAutopilot.State.SIGNAL: HumanBody.Mood.SIGNAL,
}
## What they were doing on land that a swimmer does not.
const DRY_MOODS: Array[HumanBody.Mood] = [
	HumanBody.Mood.WALK, HumanBody.Mood.STOP, HumanBody.Mood.WARN, HumanBody.Mood.YANK
]
## Every so often a swimmer says so: s between, and s it stays up.
const SAYS := Vector2(9.0, 3.0)
## A film's poses that are moods of the walk's (Cutscene.POSES).
const FILM_MOODS: Dictionary[String, HumanBody.Mood] = {
	"film": HumanBody.Mood.SELFIE,
	"call": HumanBody.Mood.CALL,
	"fly": HumanBody.Mood.FLUNG,
	"stumble": HumanBody.Mood.STUMBLE,
	"yank": HumanBody.Mood.YANK,
	"fallen": HumanBody.Mood.FALLEN,
	"stop": HumanBody.Mood.STOP,
}
const BREED_ORDER := DogBreeds.ORDER
## A second dog wears her player's color; the first keeps her own collar.
const COLLARS: Array[Color] = [Color.TRANSPARENT, Color("#1fc9b7")]

var breed_name := "mutt"
var breed_names: Array[String] = []
## What a dog with a nose smells, and what one who digs leaves.
var scents: Scents
var holes: DugHoles
var vfx: DogVfx:
	set(p_vfx):
		vfx = p_vfx
		sea.vfx = p_vfx
var sea := SwimView.new()
var loose: Array[LooseDogs] = []
var sardana := SardanaView.new()
var swimmers := SeaSwimmers.new()
var _world: SimWorld
var _dogs: Array[DogBody] = []
var _dogs_at: PackedVector3Array = []  # where each was last drawn
var _humans: Array[HumanBody] = []
var _humans_at: PackedVector3Array = []
var _seats: Array[FallenSeat] = []  # one a human, for falls
var _human_colors: Array[Color] = []
var _human_bubbles: Array[Speech] = []
var _prev: PackedVector3Array = []
## How far under the sim each body is still drawn, for the stair it has just
## taken: dogs, then humans.
var _stairs: Array[StairEase] = []
var _prev_facing: PackedVector3Array = []
var _noses := PackedVector3Array()
var _keen := PackedByteArray()
var _throws := PackedInt32Array()
var _whirl_aim := WhirlAimView.new()


func bind(world: SimWorld) -> void:
	_world = world
	for i in world.dogs.size():
		_add_dog(BREED_ORDER[0], COLLARS[i % COLLARS.size()])
	for i in world.humans.size():
		_add_human()
	for _k in world.dogs.size() + world.humans.size():
		_stairs.append(StairEase.new())
	for d in world.dogs:
		_noses.append(Vector3.INF)
		_keen.append(0)
		_throws.append(d.throws)
	scents = Scents.new()
	scents.bind(world)
	add_child(scents)
	holes = DugHoles.new()
	add_child(holes)
	if sea.get_parent() == null:
		add_child(sea)
		for place in LooseDogs.PLACES:
			loose.append(LooseDogs.new(place))
			add_child(loose[-1])
		add_child(swimmers)
		add_child(sardana)
		add_child(_whirl_aim)
	sea.bind(world)
	swimmers.sea_view = sea
	swimmers.bind(world)
	_whirl_aim.bind(world)
	before_step()


## Call before each sim step: remembers where everything was.
func before_step() -> void:
	_prev.clear()
	_prev_facing.clear()
	for d in _world.dogs:
		_prev.append(d.position)
		_prev_facing.append(d.facing)
	for h in _world.humans:
		_prev.append(h.position)
		_prev_facing.append(h.facing)


## `dt` is the time since the last draw: poses blend by it.
func draw(alpha: float, dt := SimClock.DT) -> void:
	for k in _world.dogs.size():
		_draw_dog(k, alpha, dt)
	scents.draw(_noses, _keen, dt)
	for k in _world.humans.size():
		_draw_human(k, alpha, dt)
	_whirl_aim.draw(_humans_at)
	sea.draw(_dogs_at + _humans_at, dt)
	for pair in loose:
		pair.draw(dt, _dogs_at + _humans_at)
	sardana.draw(dt, _dogs_at + _humans_at)
	swimmers.draw(dt, _dogs_at + _humans_at)


## Who else is about on the ground: dogs off their leashes, a sardana.
func bind_company(world: SimWorld, layout: Layout) -> void:
	for pair in loose:
		pair.bind(world, layout, breed_names)
	sardana.bind(world, layout)


func _draw_human(k: int, alpha: float, dt: float) -> void:
	var h := _world.humans[k]
	var body := _humans[k]
	var i := _world.dogs.size() + k
	var at := _stairs[i].ease_in(_prev[i].lerp(h.position, alpha), dt)
	_place(body, at, _prev_facing[i].slerp(h.facing, alpha))
	var moved := h.position - _prev[i]
	body.speed = Vector2(moved.x, moved.z).length() / SimClock.DT
	body.mood = HumanBody.Mood.WALK
	body.alert = false
	body.eyes_up = false
	body.strain = 0.0
	if k < _world.dogs.size():
		var to := body.to_local(_dogs[k].position) if body.is_inside_tree() else Vector3.FORWARD
		body.look = atan2(-to.x, -to.z)
	var col := _human_colors[k]
	if k < _world.whirls.size() and _world.whirls[k].is_active():
		var w := _world.whirls[k]
		if w.state == WhirlSim.State.WHIRLING:
			col = WHIRL_COLOR
			body.mood = HumanBody.Mood.WHIRL
			body.basis *= Basis(Vector3.FORWARD, -WHIRL_LEAN * w.spin_dir)
		elif w.super_spin:
			col = FLUNG_COLOR
			body.mood = HumanBody.Mood.WHIRL
			body.basis = Basis(Vector3.UP, w.spin_angle) * body.basis
		else:
			col = FLUNG_COLOR
			body.mood = HumanBody.Mood.FLUNG
			body.basis *= Basis(Vector3.RIGHT, -FLUNG_LEAN)
	elif k < _world.tugs.size():
		body.strain = clampf(_world.tugs[k].tension / TugSim.TENSION_CAP, 0.0, 1.0)
		var st := _world.tugs[k].state
		if st == TugSim.Conv.YANK:
			col = YANK_COLOR
			body.mood = HumanBody.Mood.YANK
		elif st == TugSim.Conv.WARN:
			col = WARN_COLOR
			body.mood = HumanBody.Mood.WARN
	body.screen.albedo_color = PHONE_COLOR
	if k < _world.autopilots.size():
		col = _draw_autopilot(k, _world.autopilots[k], col)
		var seat := _seats[k]
		seat.step(_world.solid_grid, at, h.facing, _world.autopilots[k].is_fallen(), dt)
		body.position += seat.shift
		body.basis = Basis(Vector3.UP, seat.turn) * body.basis
	if _world.boss != null and _world.boss.holds(k):
		body.mood = HumanBody.Mood.STOP
	elif _world.boss != null and _world.boss.filmed():
		body.mood = HumanBody.Mood.SELFIE
	elif _world.boss != null and _world.boss.slides(k):
		var turn := _prev_facing[i].signed_angle_to(h.facing, Vector3.UP) / SimClock.DT
		body.mood = HumanBody.Mood.SLIDE
		body.slide.step(dt, body.speed, turn)
		body.basis = body.basis * Basis(Vector3.UP, body.slide.yaw)
		body.speed = 0.0
	body.water = h.water
	if h.water >= SwimSea.DEEP and body.mood in DRY_MOODS:
		body.mood = HumanBody.Mood.SWIM
	body.jacket = _human_colors[k].lerp(col, TINT)
	# the rope ends at this hand, whatever the body is doing
	var held := at + h.hand_off + Vector3.UP * (HumanSim.HAND_HEIGHT + h.hand_up + h.juggle_up)
	body.leash_hand = body.transform.affine_inverse() * held
	var went := at.distance_to(_humans_at[k])
	_humans_at[k] = at
	body.tick(dt, went if went < 1.0 else 0.0)


func _draw_dog(k: int, alpha: float, dt: float) -> void:
	var d := _world.dogs[k]
	var body := _dogs[k]
	var at := _prev[k].lerp(d.position, alpha)
	at = _stairs[k].ease_in(at, dt, d.air_left > 0.0)
	_place(body, at, _prev_facing[k].slerp(d.facing, alpha))
	body.speed = Vector2(d.velocity.x, d.velocity.z).length()
	body.planted = d.planted
	body.water = d.water
	body.basis *= Basis(Vector3.BACK, sea.roll(k))
	body.low = d.ducks and Headroom.over(_world.solid_grid, body.position, DUCK_FROM) < INF
	body.low = body.low or _is_herding(k)
	body.air = 1.0 - d.air_left / d.air_time if d.air_left > 0.0 else -1.0
	body.turn = _prev_facing[k].signed_angle_to(d.facing, Vector3.UP) / SimClock.DT
	body.pull = 0.0
	if k < _world.tugs.size():
		body.pull = clampf(_world.tugs[k].tension / TugSim.TENSION_CAP, 0.0, 1.0)
	body.act = _world.business.act[k] if _world.business != null else 0
	if body.act == 0 and d.dug > 0.0:
		body.act = DogBusiness.Act.DIG
	var nosy: bool = DogBreeds.breed(body.breed).get("nose", false)
	var scents_it := _world.buried != null and _world.buried.smelled_from(d.position)
	if body.act == 0 and d.sniffing and (nosy or scents_it):
		body.act = DogBusiness.Act.SNIFF
	var ahead := -body.basis.z * Scents.NEAREST
	_keen[k] = int(nosy)
	_noses[k] = Vector3.INF
	if nosy or scents_it:
		_noses[k] = body.position + ahead + Vector3.UP * Scents.NOSE
	body.stirred = _stirs(k)
	body.woof = clampf(d.breath / Barking.AGAIN, 0.0, 1.0)
	if d.throws != _throws[k]:
		_throws[k] = d.throws
		holes.dig(d.position, d.facing)
		if vfx != null:
			vfx.spray(d.position, -d.facing)
	var went := body.position.distance_to(_dogs_at[k])
	_dogs_at[k] = body.position
	# a teleport is not a stride
	body.tick(dt, went if went < 1.0 else 0.0)


## What gets to dog `k`: whom she is up against, what her human thinks of her.
func _stirs(k: int) -> String:
	var at := _world.dogs[k].position
	var foe := _world.boss
	if foe != null and foe.pos.distance_to(at) < BRISTLES_BOSS:
		return "snarl"
	if _world.pests != null:
		for i in _world.pests.pos.size():
			if _world.pests.pos[i].distance_to(at) < BRISTLES:
				if _world.pests.state[i] in BRISTLE_AT:
					return "snarl"
	if k < _world.autopilots.size():
		var m := _world.autopilots[k].mood
		if m.is_scolding():
			return "guilty"
		if m.beat in [HumanMoodSim.Beat.GOOD_DOG, HumanMoodSim.Beat.HERO_SAVE]:
			return "grin"
	return ""


func _add_dog(breed: String, collar: Color) -> DogBody:
	var body := DogBody.new()
	body.build(breed, collar)
	add_child(body)
	_dogs.append(body)
	_dogs_at.append(Vector3.ZERO)
	breed_names.append(breed)
	return body


func _draw_autopilot(k: int, ap: HumanAutopilot, col: Color) -> Color:
	var body := _humans[k]
	var m := ap.mood
	body.expression = ""
	body.temper.witness(ap)
	body.look_up.bond = m.bond
	body.look_up.juggling = m.is_juggling()
	body.look_up.juggle_share = (
		1.0 - m.juggle_t / HumanMoodSim.JUGGLE_TIME if m.is_juggling() else 0.0
	)
	body.look_up.good_kind = m.good_kind
	body.look_up.pausing = m.pause_t > 0.0
	if ap.phone_broken:
		body.screen.albedo_color = YANK_COLOR
	if ap.is_telegraphing() or ap.bump_warn or m.beat == HumanMoodSim.Beat.SCOLD_WARN:
		body.alert = true
		body.screen.albedo_color = TELEGRAPH_COLOR
	match ap.state:
		HumanAutopilot.State.STUMBLE:
			body.mood = HumanBody.Mood.STUMBLE
			col = WARN_COLOR
		HumanAutopilot.State.FALLEN:
			body.mood = HumanBody.Mood.FALLEN
			col = FALLEN_COLOR
		_:
			if body.mood == HumanBody.Mood.WALK:
				if m.beat == HumanMoodSim.Beat.HERO_SAVE:
					body.mood = HumanBody.Mood.HERO_SAVE
				elif m.beat == HumanMoodSim.Beat.GOOD_DOG:
					body.mood = HumanBody.Mood.GOOD_DOG
				elif m.beat == HumanMoodSim.Beat.SCOLD:
					body.mood = HumanBody.Mood.SCOLD
					col = WARN_COLOR
				elif AP_MOODS.has(ap.state):
					body.mood = AP_MOODS[ap.state]
	body.eyes_up = ap.is_looking() or m.eyes_off_phone()
	var hero_save := (
		(m.beat == HumanMoodSim.Beat.HERO_SAVE or ap.look_t > 0.0) and not ap.is_fallen()
	)
	if hero_save:
		body.expression = "grin"
	var bubble := _human_bubbles[k]
	var text := callout_of(ap)
	if text == "" and hero_save:
		text = "My phone! Good dog!"
	elif ap.state == HumanAutopilot.State.STUMBLE and _out_pulled(k):
		text = "Oh, come on."
	elif ap.is_dusted():
		text = "Pff! Pfff."
	elif text == "" and ap.is_looking():
		text = "What? What is it?"
	elif text == "" and _is_boxed_in(k):
		text = "Sorry. Can I just..."
	elif text == "" and _world.humans[k].water >= SwimSea.DEEP:
		text = "Not the phone." if fmod(SimClock.DT * _world.tick, SAYS.x) < SAYS.y else ""
	elif text == "" and _is_herding(k):
		text = "This way, then."
	bubble.visible = text != ""
	if bubble.visible:
		bubble.text = text
		bubble.kind = _way_of_saying(ap)
		var warn := (
			ap.is_telegraphing()
			or ap.bump_warn
			or ap.state == HumanAutopilot.State.STUMBLE
			or m.is_scolding()
			or m.is_juggling()
		)
		if hero_save:
			bubble.tint = BUBBLE_HERO
		elif ap.is_fallen():
			bubble.tint = YANK_COLOR
		else:
			bubble.tint = BUBBLE_WARN if warn else Color.TRANSPARENT
		bubble.position = _humans[k].position + Vector3.UP * BUBBLE_HEIGHT
	return col


## Their yank just met a dog who does not move (DogKind).
func _out_pulled(k: int) -> bool:
	return _world.dogs[k].holds and _world.tugs[k].state == TugSim.Conv.GRACE


## Her human is giving way to her (Herding), and she means it.
func _is_herding(k: int) -> bool:
	return k < _world.humans.size() and _world.humans[k].nudge.length() > HERDED


## People cooing over a dog are in their way (CrowdMinds).
func _is_boxed_in(k: int) -> bool:
	var c := _world.crowd
	return c != null and c.minds.round(c, _world.humans[k].position, IN_THE_WAY) >= 0


## Out loud, in their head, or shouted: the phone's business is their own.
static func _way_of_saying(ap: HumanAutopilot) -> Speech.Kind:
	if ap.mood.beat == HumanMoodSim.Beat.SCOLD or ap.state == HumanAutopilot.State.STUMBLE:
		return Speech.Kind.SHOUT
	if ap.is_fallen() or ap.mood.is_juggling() or ap.bump_warn:
		return Speech.Kind.SHOUT
	if ap.mood.beat != HumanMoodSim.Beat.NONE or ap.is_looking():
		return Speech.Kind.SAY
	var out_loud := [HumanAutopilot.State.WALK, HumanAutopilot.State.CALL]
	return (
		Speech.Kind.SAY
		if (ap.pending if ap.is_telegraphing() else ap.state) in out_loud
		else Speech.Kind.THINK
	)


static func callout_of(ap: HumanAutopilot) -> String:
	if ap.is_fallen():
		return "Phone broken!"
	if ap.mood.is_juggling():
		return "Whoa, my phone!"
	match ap.mood.beat:
		HumanMoodSim.Beat.HERO_SAVE:
			return "You caught them! Good dog!"
		HumanMoodSim.Beat.GOOD_DOG:
			return "Oh! Good dog!"
		HumanMoodSim.Beat.SCOLD_WARN:
			return "Wait..."
		HumanMoodSim.Beat.SCOLD:
			return "Hey, easy, buddy!" if ap.mood.bond >= 0.65 else "Hey! No!"
	if ap.state == HumanAutopilot.State.STUMBLE:
		return "Whoa, whoa." if ap.hauled else "Bonk!"
	if ap.bump_warn:
		return "Watch out!"
	if ap.is_telegraphing():
		match ap.pending:
			HumanAutopilot.State.STOP:
				return "Ring-ring..."
			HumanAutopilot.State.TURN:
				return "Typing..."
			HumanAutopilot.State.SELFIE:
				return "Selfie time..."
			HumanAutopilot.State.DASH:
				return "Ooh..."
			HumanAutopilot.State.SIGNAL:
				return "No signal..."
			HumanAutopilot.State.CALL:
				return "Hello?..."
	match ap.state:
		HumanAutopilot.State.STOP:
			return "Texting"
		HumanAutopilot.State.TURN:
			return "Typing"
		HumanAutopilot.State.SELFIE:
			return "Selfie!"
		HumanAutopilot.State.DASH:
			return "Ooh!"
		HumanAutopilot.State.SIGNAL:
			return "No signal"
		HumanAutopilot.State.CALL:
			return "On a call"
	return ""


## Interpolated position of a dog, for the camera.
## Where the leash is drawn clipped to dog `index` as it pulls toward `to`.
func clip_leash(index: int, to: Vector3) -> Vector3:
	return _dogs[index].clip_leash(to)


## Keeps the drawn leash on dog `index`, not through her.
func wear_leash(index: int, line: PackedVector3Array, radius: float) -> void:
	_dogs[index].wear_leash(line, radius)


func dog_position(index: int) -> Vector3:
	return _dogs[index].position


static func _place(n: Node3D, at: Vector3, facing: Vector3) -> void:
	n.position = at
	var flat := Vector3(facing.x, 0.0, facing.z)
	if flat.length_squared() > 1e-6:
		n.basis = Basis.looking_at(flat.normalized(), Vector3.UP)
		if n is HumanBody:
			n.scale = Vector3.ONE * (n as HumanBody).tall


## The next player's human, in what they wear (HumanLook.worn).
func _add_human() -> HumanBody:
	var body := HumanBody.new()
	var who := _humans.size()
	body.build(HumanLook.worn[who % HumanLook.worn.size()], who)
	add_child(body)
	_humans.append(body)
	_humans_at.append(Vector3.ZERO)
	_seats.append(FallenSeat.new())
	_human_colors.append(body.jacket)
	var bubble := Speech.open(self, Speech.Kind.SAY)
	bubble.yours = true
	_human_bubbles.append(bubble)
	return body


## Sets dog `pair_idx`'s breed (DogBreeds; mutt is Millie): looks only.
func set_breed(bname: String, pair_idx := 0) -> String:
	var key := bname.to_lower()
	if not BREED_ORDER.has(key):
		key = BREED_ORDER[0]
	if pair_idx == 0:
		breed_name = key
	if pair_idx < _dogs.size():
		breed_names[pair_idx] = key
		if _dogs[pair_idx].breed != key:
			_dogs[pair_idx].build(key, COLLARS[pair_idx % COLLARS.size()])
	return key


## Dresses player `who`'s human again, in what HumanLook.worn now says.
func dress_human(who: int) -> void:
	if who < _humans.size():
		_humans[who].build(HumanLook.worn[who % HumanLook.worn.size()], who)
		_human_colors[who] = _humans[who].jacket


## A body for a scene with no sim (a cutscene, docs/specs/cutscenes.md);
## the caller places it and calls `stride` each frame.
func add_body(dog: bool, tint := "") -> Node3D:
	if dog:
		return _add_dog(BREED_ORDER[0], Color.TRANSPARENT)
	var body := _add_human()
	if tint != "":
		_human_colors[-1] = Color(tint)
		body.jacket = Color(tint)
	return body


## Body k in a film's pose (Cutscene.POSES), moving at `speed` m/s.
func play_part(dog: bool, k: int, speed: float, pose: String, dt := SimClock.DT) -> void:
	if dog:
		_dogs[k].speed = speed
		_dogs[k].act = DogBusiness.Act.SNIFF if pose == "sniff" else DogBusiness.Act.NONE
		_dogs[k].planted = pose == "plant" or pose == "pull"
		_dogs[k].sitting = pose == "sit"
		_dogs[k].woof = maxf(0.0, _dogs[k].woof - dt / Barking.AGAIN)
		_dogs[k].tick(dt)
	else:
		_humans[k].speed = speed
		_humans[k].seated = pose == "sit"
		_humans[k].mood = FILM_MOODS.get(pose, HumanBody.Mood.WALK)
		_humans[k].tick(dt)


## The first dog barks, in a film.
func bark() -> void:
	if not _dogs.is_empty():
		_dogs[0].woof = 1.0
