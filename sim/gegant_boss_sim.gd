class_name GegantBossSim
extends BossSim
## El Gegant, loose from the parade (docs/specs/bosses.md), in grey box: he
## charges, he twirls, and he asks your human to dance.

enum State {
	WAKE, STALK, AIM, CHARGE, DOWN, REST, WARN, TWIRL, DIZZY, ASK, DANCE, SPENT, BOW, SETTLED
}

const ANCHOR := "gegant_home"
const RADIUS := 0.65  # m, the robe at a leash's height
const BODY := 0.95  # m, the hem
const HEIGHT := 3.8  # m
const WAKE_TIME := 2.0  # s
const STALK_TIME := 2.0  # s between attacks
const STALK_SPEED := 2.0  # m/s
const STALK_NEAR := 3.6  # m, as close as he walks up
const RUN_UP := 3.0  # m he backs off to
const AIM_TIME := 1.0  # s the lane fills
const CHARGE_SPEED := 8.5  # m/s
const PAST := 3.5  # m he runs on past whom he aimed at
const LANE := 0.95  # m, half the drawn lane
const TAUT := 0.97  # of the reel
const ACROSS := 0.5  # m either side of his path the leash must reach
const TRIP_NEAR := 0.7  # m from his middle, a taut leash takes his feet
const BONK := 0.4  # of a step a wall must stop, for him to have run into it
const KNOCK := 1.4  # m
const DOWN_TIME := 1.8  # s
const REST_TIME := 0.7  # s
const WARN_TIME := 0.8  # s
const TWIRL_TIME := 2.2  # s
const TWIRL_R := 2.0  # m the robe flies out to
const TWIRL_SPEED := 0.9  # m/s after them, twirling
const TWIRL_OMEGA := 7.0  # rad/s
const DIZZY_TIME := 1.9  # s
const BOOP := 1.5  # m from his middle
const ASK_TIME := 1.0  # s
const DANCE_TIME := 14.0  # s, one tune
const DANCE_R := 1.3  # m, your human round him
const DANCE_OMEGA := 1.6  # rad/s
const DANCE_HEM := 1.75  # m, no dog gets nearer while he dances
const LEAD := 0.6  # turns ahead of your human that make him dizzy
const LAG := -0.9  # turns behind that wind you in
const DROP := 1.9  # m from him, where the dance leaves your human
const TIE := 0.8  # turns round him
const TIE_KEEPS := 0.5
const BOW_TIME := 3.5  # s his nose is in reach
const BOW_DOWN := 0.4  # s to get there
const NOSE := 1.3  # m ahead of his feet, bowing
const NOSE_BOOP := 0.9  # m

var state: State = State.WAKE
var yaw := 0.0
## Where a charge ends, and where the twirl or the dance is.
var mark := Vector3.ZERO
## The way the dance goes round, 1 or -1, and how many turns the dog is
## ahead of it.
var spin := 1.0
var lead := 0.0
## For the goals and the tests.
var trips := 0
var bonks := 0
var boops := 0
var dances := 0
var tied := false

var _home := Vector3.ZERO
var _attack := 0
var _hit := 0
var _angle := 0.0
var _dog_angle := 0.0


func _init(layout: Layout, pairs: int) -> void:
	_home = layout.anchor(ANCHOR)
	pos = _home
	mark = _home
	timer = WAKE_TIME
	hits.resize(pairs)


func settled() -> bool:
	return state == State.SETTLED


func holds(i: int) -> bool:
	return state == State.DANCE and prey == i


func filmed() -> bool:
	return state == State.SPENT or state == State.BOW


func warning() -> float:
	match state:
		State.AIM:
			return 1.0 - timer / AIM_TIME
		State.WARN:
			return 1.0 - timer / WARN_TIME
		State.ASK:
			return 1.0 - timer / ASK_TIME
	return 0.0


func step(world: SimWorld, dt: float) -> void:
	timer = maxf(0.0, timer - dt)
	if state != State.SETTLED:
		_pace(world)
	match state:
		State.WAKE, State.DOWN, State.REST:
			if timer <= 0.0:
				_stalk()
		State.STALK:
			_step_stalk(world, dt)
		State.AIM:
			if timer <= 0.0:
				_hit = 0
				_go(State.CHARGE, 3.0)
		State.CHARGE:
			_step_charge(world, dt)
		State.WARN:
			if timer <= 0.0:
				_hit = 0
				_go(State.TWIRL, TWIRL_TIME)
		State.TWIRL, State.DIZZY:
			_step_twirl(world, dt)
		State.ASK:
			_step_ask(world)
		State.DANCE:
			_step_dance(world, dt)
		State.SPENT, State.BOW:
			_step_spent(world)
	if state != State.CHARGE:
		_keep_off(world)


func carry(human: HumanSim) -> void:
	var at := _on_ring(_angle, DANCE_R)
	human.position.x = at.x
	human.position.z = at.z


## Where his nose is while he bows.
func nose() -> Vector3:
	return pos + facing * NOSE


func for_camera() -> Array[Vector4]:
	if state == State.SETTLED:
		return []
	return [Vector4(pos.x, pos.y + 1.4, pos.z, maxf(timer, 0.3) if warning() > 0.0 else 1.2)]


func write_state(out: StreamPeerBuffer) -> void:
	super(out)
	out.put_u8(state)
	for f: float in [yaw, mark.x, mark.y, mark.z, spin, lead, _angle, _dog_angle]:
		out.put_double(f)
	for n: int in [trips, bonks, boops, dances, int(tied), _attack, _hit]:
		out.put_32(n)


func _go(s: State, time: float) -> void:
	state = s
	timer = time


func _stalk() -> void:
	if part() == 3:
		tied = false
		_go(State.SPENT, 0.0)
	else:
		_go(State.STALK, STALK_TIME)


## Walks up to them, then does the next thing he does.
func _step_stalk(world: SimWorld, dt: float) -> void:
	var h := world.humans[prey].position
	_face(h)
	if _flat(h, pos) > STALK_NEAR:
		_walk(world, facing * (STALK_SPEED * dt))
	elif minf(_flat(h, pos), _flat(world.dogs[prey].position, pos)) < RUN_UP:
		_walk(world, facing * (-STALK_SPEED * dt))
	if timer > 0.0:
		return
	prey = _attack % world.humans.size()
	var turn := _attack % 3
	_attack += 1
	if part() == 2 and turn != 1:
		mark = world.humans[prey].position
		_go(State.ASK, ASK_TIME)
	elif turn == 2:
		mark = pos
		_go(State.WARN, WARN_TIME)
	else:
		_aim(world, turn == 0)
		_go(State.AIM, AIM_TIME)


## Down a lane through the dog, or through where your human will be.
func _aim(world: SimWorld, at_dog: bool) -> void:
	var p := world.dogs[prey].position
	if not at_dog:
		var h := world.humans[prey]
		p = h.position + h.facing * (HumanSim.WALK_SPEED * AIM_TIME)
	_face(p)
	mark = pos + facing * (_flat(p, pos) + PAST)


func _step_charge(world: SimWorld, dt: float) -> void:
	var before := pos
	var want := facing * (CHARGE_SPEED * dt)
	_walk(world, want)
	var got := (pos - before).dot(facing)
	if _over_a_leash(world):
		trips += 1
		_worn(1)
		return
	if got < want.length() * BONK:
		bonks += 1
		_worn(1)
		return
	for i in world.humans.size():
		if _hit & (1 << (2 * i)) == 0:
			if _flat(world.humans[i].position, pos) < RADIUS + HumanSim.RADIUS:
				_hit |= 1 << (2 * i)
				hits[i] += 1
				world.autopilots[i].stumble_to(world.humans[i], pos + facing * 4.0)
		if _hit & (2 << (2 * i)) == 0:
			if _flat(world.dogs[i].position, pos) < RADIUS + world.dogs[i].radius:
				_hit |= 2 << (2 * i)
				_knock(world.dogs[i], pos, KNOCK, world.solid_grid)
	if (mark - pos).dot(facing) <= 0.0 or timer <= 0.0:
		_go(State.REST, REST_TIME)


## A taut leash across his shins, one end of it either side of his path.
func _over_a_leash(world: SimWorld) -> bool:
	for i in world.ropes.size():
		if world.ropes[i].stretch < TAUT:
			continue
		var a := _beside(world.humans[i].position)
		var b := _beside(world.dogs[i].position)
		if a * b >= 0.0 or minf(absf(a), absf(b)) < ACROSS:
			continue
		for p in world.ropes[i].points:
			if _flat(p, pos) < TRIP_NEAR:
				return true
	return false


## How far to the side of his path `p` is, signed.
func _beside(p: Vector3) -> float:
	return (p.x - pos.x) * -facing.z + (p.z - pos.z) * facing.x


## He is down, and worn by it where `in_part` is what this part asks.
func _worn(in_part: int) -> void:
	if part() == in_part:
		wear += 1
	_go(State.DOWN, DOWN_TIME)


func spin_target() -> Vector3:
	if (
		part() < 3
		and (
			state
			not in [State.WAKE, State.DOWN, State.DANCE, State.SPENT, State.BOW, State.SETTLED]
		)
	):
		return pos
	return Vector3.INF


func _step_twirl(world: SimWorld, dt: float) -> void:
	if state == State.DIZZY:
		for d in world.dogs:
			if _flat(d.position, pos) < BOOP:
				boops += 1
				_worn(1)
				return
		if timer <= 0.0:
			_stalk()
		return
	yaw = SimMath.angle(
		Vector2(SimMath.cos(yaw + TWIRL_OMEGA * dt), SimMath.sin(yaw + TWIRL_OMEGA * dt))
	)
	var h := world.humans[prey].position
	if _flat(h, pos) > 0.2:
		var to := Vector3(h.x - pos.x, 0.0, h.z - pos.z).normalized()
		_walk(world, to * (TWIRL_SPEED * dt))
	mark = pos
	for i in world.humans.size():
		if _hit & (1 << i) == 0 and _flat(world.humans[i].position, pos) < TWIRL_R:
			_hit |= 1 << i
			hits[i] += 1
			world.autopilots[i].stumble_to(world.humans[i], world.humans[i].position * 2.0 - pos)
		if _flat(world.dogs[i].position, pos) < TWIRL_R:
			_knock(world.dogs[i], pos, KNOCK, world.solid_grid)
	if timer <= 0.0:
		_go(State.DIZZY, DIZZY_TIME)


## He bows to your human, who puts out a hand without looking up.
func _step_ask(world: SimWorld) -> void:
	var h := world.humans[prey].position
	_face(h)
	mark = h
	if timer > 0.0:
		return
	var d := world.dogs[prey].position
	_angle = SimMath.atan2(h.z - pos.z, h.x - pos.x)
	_dog_angle = SimMath.atan2(d.z - pos.z, d.x - pos.x)
	# towards the dog's side, so the first step is hers to lose
	spin = 1.0 if _wrap(_dog_angle - _angle) >= 0.0 else -1.0
	lead = 0.0
	world.whirls[prey].reset()
	world.ropes[prey].whirl = false
	_leg = world.rope_obstacles.add_post(pos, RADIUS, HEIGHT)
	_go(State.DANCE, DANCE_TIME)


## Round and round, with your human on his arm and the leash after them. Get
## ahead of the dance and it goes too fast for him; fall behind and it winds
## you in.
func _step_dance(world: SimWorld, dt: float) -> void:
	var h := world.humans[prey]
	var d := world.dogs[prey]
	_angle = _wrap(_angle + spin * DANCE_OMEGA * dt)
	carry(h)
	var now := SimMath.atan2(d.position.z - pos.z, d.position.x - pos.x)
	lead += (_wrap(now - _dog_angle) * spin - DANCE_OMEGA * dt) / TAU
	_dog_angle = now
	yaw = _angle
	h.facing = Vector3(-SimMath.sin(_angle), 0.0, SimMath.cos(_angle)) * spin
	if lead >= LEAD:
		dances += 1
		_end_dance(world)
		_worn(2)
	elif lead <= LAG:
		hits[prey] += 1
		_end_dance(world)
		_knock(d, pos, KNOCK, world.solid_grid)
		_go(State.REST, REST_TIME)
	elif timer <= 0.0:
		_end_dance(world)
		_go(State.REST, REST_TIME)


func _end_dance(world: SimWorld) -> void:
	leave(world)
	var h := world.humans[prey]
	var at := _on_ring(_angle, DROP)
	h.position.x = at.x
	h.position.z = at.z
	h.velocity = Vector3.ZERO
	h.collide(world.solid_grid)
	world.autopilots[prey].stumble_to(h, at * 2.0 - pos)


## Worn out, he sways. Wound up, he bows, and his nose comes down to a dog.
func _step_spent(world: SimWorld) -> void:
	if _leg < 0:
		_leg = world.rope_obstacles.add_post(pos, RADIUS, HEIGHT)
	var who := -1
	for i in world.ropes.size():
		if absf(MissionSim.turns_round(world.ropes[i], pos)) >= (TIE_KEEPS if tied else TIE):
			who = i
	tied = who >= 0
	if state == State.SPENT:
		if tied:
			_face(world.dogs[who].position)
			_go(State.BOW, BOW_TIME)
		return
	if tied and timer < BOW_TIME - BOW_DOWN:
		if _flat(world.dogs[who].position, nose()) < NOSE_BOOP:
			_go(State.SETTLED, 0.0)
			leave(world)
			return
	if timer <= 0.0:
		_go(State.SPENT, 0.0)


## Nobody stands inside his robe.
func _keep_off(world: SimWorld) -> void:
	var hem := DANCE_HEM if state == State.DANCE else BODY
	for d in world.dogs:
		var gap := _flat(d.position, pos)
		if gap < hem:
			_knock(d, pos, hem - gap, world.solid_grid)


func _face(at: Vector3) -> void:
	var to := Vector3(at.x - pos.x, 0.0, at.z - pos.z)
	if to.length_squared() > 1e-6:
		facing = to.normalized()
		yaw = SimMath.atan2(facing.z, facing.x)


func _walk(world: SimWorld, by: Vector3) -> void:
	var to := Collide.push_out_near(world.solid_grid, pos + by, RADIUS, HEIGHT)
	pos = Vector3(to.x, _home.y, to.z)


func _on_ring(angle: float, r: float) -> Vector3:
	return pos + Vector3(SimMath.cos(angle), 0.0, SimMath.sin(angle)) * r


static func _wrap(a: float) -> float:
	return SimMath.angle(Vector2(SimMath.cos(a), SimMath.sin(a)))
