class_name GullSim
extends RefCounted
## La Gavina, the gull of Barceloneta (docs/specs/bosses.md), in grey box:
## her attacks, what wears her out and what she costs the phone. She takes
## no luck: the same walk meets the same gull.

enum State { WAKE, CIRCLE, MARK, DIVE, DOWN, LAND, WARN, BEAT, WINDED, GRAB, LIFT, SPENT, SETTLED }

const ANCHOR := "gull_home"
const SEA_ANCHOR := "gull_sea"
## Wear that ends part one, and part two.
const PARTS: Array[int] = [3, 5]
const WAKE_TIME := 2.0  # s
const CIRCLE_TIME := 2.2  # s between attacks
const CIRCLE_R := 5.0  # m
const CIRCLE_TURN := 1.1  # rad/s
const CIRCLE_Y := 4.5  # m
const FLY_RATE := 3.5  # 1/s, how fast she closes on where she wants to be
const MARK_TIME := 0.9  # s the ring fills
const DIVE_TIME := 0.2  # s
const RING := 1.0  # m, who stands in it is hit
const TRIP_NEAR := 0.6  # m, a taut leash this near the ring's center trips her
const TAUT := 0.97  # of the reel
const DOWN_TIME := 1.6  # s
const LAND_TIME := 0.7  # s
const KNOCK := 1.4  # m, what a hit moves a dog
const BEAT_FROM := 3.4  # m inland of the pair
const WARN_TIME := 0.8  # s
const BEAT_TIME := 1.7  # s
const BEAT_REACH := 7.5  # m
const BEAT_PUSH := 2.6  # m/s
const WINDED_TIME := 1.8  # s
const BOOP := 1.1  # m
const GRAB_TIME := 1.0  # s
const LIFT_TIME := 14.0  # s before she gives up
const LIFT_Y := 1.1  # m under your human's feet
const LIFT_RATE := 1.4  # m/s
const LIFT_PULL := 2.0  # m/s, out to sea
const STALLED := 0.5  # of LIFT_PULL, slower than this she is being held
const TIRE := 2.0  # s of strain that wears her out
const WOUND := 0.5  # turns round a post that count as made fast
const SPLASH_CD := 3.0  # s
const DROP := 1.6  # m inland of your human, where a lift lost puts her
const LEG_R := 0.12  # m
const HEIGHT := 2.2  # m
const BEAK := 0.6  # m ahead of her legs
const TIE := 1.5  # turns round her leg
const TIE_KEEPS := 0.9

var state: State = State.WAKE
var timer := WAKE_TIME
var pos := Vector3.ZERO
var facing := Vector3.BACK
var wear := 0
## The ring on the sand, or where the wind blows from.
var ring := Vector3.ZERO
## Whom she is after, and holds in LIFT.
var prey := 0
## Seconds of strain in this lift, and how high it is.
var tired := 0.0
var lift := 0.0
## Trips, boops and lifts won, for the goals and the tests.
var trips := 0
var boops := 0
var lifts := 0
var tied := false
## Per pair: what she has cost the phone.
var hits := PackedInt32Array()

var _home := Vector3.ZERO
var _sea_z := 0.0
var _angle := 0.0
## Where your human was a step ago, out towards the sea.
var _out := 0.0
var _attack := 0
var _splash_cd := 0.0
## Her leg among the leash's obstacles while she stands on it, or -1.
var _leg := -1


static func in_layout(layout: Layout) -> bool:
	return layout.anchors.has(ANCHOR) and layout.anchors.has(SEA_ANCHOR)


func _init(layout: Layout, pairs: int) -> void:
	_home = layout.anchor(ANCHOR)
	ring = _home
	_sea_z = layout.anchor(SEA_ANCHOR).z
	pos = _home
	hits.resize(pairs)


## 1 to 3.
func part() -> int:
	return 1 + int(wear >= PARTS[0]) + int(wear >= PARTS[1])


func parts_done() -> int:
	return 3 if state == State.SETTLED else part() - 1


## Whether she has pair i's human off the ground.
func holds(i: int) -> bool:
	return state == State.LIFT and prey == i


## Whether the humans have stopped to film her: the one time they look up.
func filmed() -> bool:
	return state == State.SPENT


## The seconds her telegraph has run, 0 to 1; 0 when there is none.
func warning() -> float:
	match state:
		State.MARK:
			return 1.0 - timer / MARK_TIME
		State.WARN:
			return 1.0 - timer / WARN_TIME
		State.GRAB:
			return 1.0 - timer / GRAB_TIME
	return 0.0


func step(world: SimWorld, dt: float) -> void:
	_splash_cd = maxf(0.0, _splash_cd - dt)
	timer = maxf(0.0, timer - dt)
	if state != State.SETTLED:
		_pace(world)
	match state:
		State.WAKE:
			if timer <= 0.0:
				_circle()
		State.CIRCLE:
			_step_circle(world, dt)
		State.MARK:
			_fly(ring + Vector3.UP * CIRCLE_Y, dt)
			if timer <= 0.0:
				_go(State.DIVE, DIVE_TIME)
		State.DIVE:
			pos = pos.lerp(ring, clampf(dt / maxf(timer, dt), 0.0, 1.0))
			if timer <= 0.0:
				_strike(world)
		State.DOWN, State.LAND:
			if timer <= 0.0:
				_circle()
		State.WARN:
			_fly(ring, dt * 2.0)
			if timer <= 0.0:
				pos = ring
				_go(State.BEAT, BEAT_TIME)
		State.BEAT:
			_blow(world, dt)
			if timer <= 0.0:
				_go(State.WINDED, WINDED_TIME)
		State.WINDED:
			_step_winded(world)
		State.GRAB:
			_step_grab(world, dt)
		State.LIFT:
			_step_lift(world, dt)
		State.SPENT:
			_step_spent(world)
	_check_sea(world)


## Keeps a held human's feet off the ground: the leash's cap sets a body
## back on its floor.
func carry(human: HumanSim) -> void:
	human.position.y = _home.y + lift


## Takes her leg out of the leash's way, when she is settled or gone.
func leave(world: SimWorld) -> void:
	if _leg >= 0:
		world.rope_obstacles.clear_post(_leg)
	_leg = -1


## Where to look, as HazardSim.for_camera: Vector4(x, y, z, seconds).
func for_camera() -> Array[Vector4]:
	if state == State.SETTLED or state == State.SPENT:
		return []
	if state == State.LIFT or state == State.GRAB:
		return [Vector4(pos.x, pos.y + HEIGHT, pos.z, 0.5)]
	var soon := timer if warning() > 0.0 else 1.5
	return [Vector4(ring.x, ring.y + 1.0, ring.z, maxf(soon, 0.3))]


func write_state(out: StreamPeerBuffer) -> void:
	out.put_u8(state)
	for v: Vector3 in [pos, facing, ring]:
		out.put_double(v.x)
		out.put_double(v.y)
		out.put_double(v.z)
	for f: float in [timer, tired, lift, _angle, _splash_cd, _out]:
		out.put_double(f)
	for n: int in [wear, prey, trips, boops, lifts, _attack, int(tied), _leg]:
		out.put_32(n)
	for h in hits:
		out.put_32(h)


func _go(s: State, time: float) -> void:
	state = s
	timer = time


func _circle() -> void:
	tied = false
	if wear >= PARTS[1]:
		facing = Vector3.BACK
		_go(State.SPENT, 0.0)
	else:
		_go(State.CIRCLE, CIRCLE_TIME)


## The walk goes round and round the sand until she is settled; the last two
## points of the route lead home.
func _pace(world: SimWorld) -> void:
	for h in world.humans:
		if h.route.size() > 2 and h.next >= h.route.size() - 2:
			h.next = 0
			h.arrived = false


func _step_circle(world: SimWorld, dt: float) -> void:
	_angle = SimMath.angle(
		Vector2(SimMath.cos(_angle + CIRCLE_TURN * dt), SimMath.sin(_angle + CIRCLE_TURN * dt))
	)
	var c := world.humans[prey].position
	var off := Vector3(SimMath.cos(_angle), 0.0, SimMath.sin(_angle)) * CIRCLE_R
	_fly(Vector3(c.x, _home.y + CIRCLE_Y, c.z) + off, dt)
	if timer > 0.0:
		return
	prey = _attack % world.humans.size()
	var turn := _attack % 3
	_attack += 1
	if part() == 2 and turn != 1:
		_go(State.GRAB, GRAB_TIME)
	elif turn == 2:
		var mid := (world.humans[prey].position + world.dogs[prey].position) * 0.5
		ring = Vector3(mid.x, _home.y, mid.z - BEAT_FROM)
		_go(State.WARN, WARN_TIME)
	else:
		ring = _aim(world, turn == 0)
		_go(State.MARK, MARK_TIME)


## Where the dog is, or where the human will be if nothing stops them.
func _aim(world: SimWorld, at_dog: bool) -> Vector3:
	var p := world.dogs[prey].position
	if not at_dog:
		var h := world.humans[prey]
		p = h.position + h.facing * (HumanSim.WALK_SPEED * (MARK_TIME + DIVE_TIME))
	return Vector3(p.x, _home.y, p.z)


func _fly(to: Vector3, dt: float) -> void:
	var move := (to - pos) * minf(1.0, FLY_RATE * dt)
	var flat := Vector3(move.x, 0.0, move.z)
	if flat.length_squared() > 1e-8:
		facing = flat.normalized()
	pos += move


## She lands in the ring: on whoever is in it, or over a taut leash.
func _strike(world: SimWorld) -> void:
	pos = ring
	var hit := false
	for i in world.humans.size():
		if _flat(world.humans[i].position, ring) < RING:
			hits[i] += 1
			hit = true
		var d := world.dogs[i]
		if _flat(d.position, ring) < RING:
			var away := Vector3(d.position.x - ring.x, 0.0, d.position.z - ring.z)
			away = away.normalized() if away.length() > 0.05 else -facing
			d.position += away * KNOCK
			d.velocity = Vector3.ZERO
			d.collide(world.solid_grid)
			hit = true
	if not hit and _over_a_leash(world):
		trips += 1
		_worn(1)
		return
	_go(State.LAND, LAND_TIME)


func _over_a_leash(world: SimWorld) -> bool:
	for rope in world.ropes:
		if rope.stretch < TAUT:
			continue
		for p in rope.points:
			if _flat(p, ring) < TRIP_NEAR:
				return true
	return false


## She is down, and worn by it where `in_part` is what this part asks.
func _worn(in_part: int) -> void:
	if part() == in_part:
		wear += 1
	_go(State.DOWN, DOWN_TIME)


func _blow(world: SimWorld, dt: float) -> void:
	facing = Vector3.BACK
	for i in world.humans.size():
		var h := world.humans[i]
		if _in_wind(h.position):
			h.position.z += BEAT_PUSH * dt
			h.collide(world.solid_grid)
		var d := world.dogs[i]
		if _in_wind(d.position) and not d.planted:
			d.position.z += BEAT_PUSH * dt
			d.collide(world.solid_grid)


## A quarter of the ground in front of her, out to her reach.
func _in_wind(p: Vector3) -> bool:
	var out := p.z - pos.z
	return out > 0.0 and out < BEAT_REACH and absf(p.x - pos.x) < maxf(1.0, out)


func _step_winded(world: SimWorld) -> void:
	for d in world.dogs:
		if _flat(d.position, pos) < BOOP:
			boops += 1
			_worn(1)
			return
	if timer <= 0.0:
		_circle()


func _step_grab(world: SimWorld, dt: float) -> void:
	var h := world.humans[prey].position
	_fly(h + Vector3.UP * (HumanSim.HEIGHT + timer * 2.0), dt * 2.0)
	ring = Vector3(h.x, _home.y, h.z)
	if timer <= 0.0:
		tired = 0.0
		lift = 0.0
		_out = h.z
		world.whirls[prey].reset()
		world.ropes[prey].whirl = false
		_go(State.LIFT, LIFT_TIME)


## Your human goes up and out to sea, and whoever holds the other end of the
## leash decides how far.
func _step_lift(world: SimWorld, dt: float) -> void:
	var h := world.humans[prey]
	var rope := world.ropes[prey]
	# the leash has had its say since: a plant, a post or the net
	var held := h.position.z - _out < LIFT_PULL * STALLED * dt
	_out = h.position.z
	lift = minf(LIFT_Y, lift + LIFT_RATE * dt)
	h.position.z += LIFT_PULL * dt
	h.collide(world.solid_grid)
	carry(h)
	pos = h.position + Vector3.UP * HumanSim.HEIGHT
	facing = Vector3.BACK
	var fast := absf(rope.static_winding) >= WOUND
	if held and rope.stretch >= 1.0:
		tired += dt * (2.0 if fast else 1.0)
	if tired >= TIRE:
		_let_down(world)
		pos = Vector3(h.position.x, _home.y, h.position.z - DROP)
		lifts += 1
		_worn(2)
	elif timer <= 0.0:
		_let_down(world)
		_circle()


func _let_down(world: SimWorld) -> void:
	lift = 0.0
	var h := world.humans[prey]
	h.position.y = _home.y
	h.velocity = Vector3.ZERO
	h.collide(world.solid_grid)
	world.autopilots[prey].stumble_to(h, world.dogs[prey].position)


func _step_spent(world: SimWorld) -> void:
	if _leg < 0:
		_leg = world.rope_obstacles.add_post(pos, LEG_R, HEIGHT)
	for i in world.ropes.size():
		var turns := absf(MissionSim.turns_round(world.ropes[i], pos))
		tied = turns >= (TIE_KEEPS if tied else TIE)
		if tied and _flat(world.dogs[i].position, pos + facing * BEAK) < BOOP:
			_go(State.SETTLED, 0.0)
			leave(world)
			return


## Your human in the sea is a wet phone. They wade back up the sand.
func _check_sea(world: SimWorld) -> void:
	for i in world.humans.size():
		var h := world.humans[i]
		if h.position.z < _sea_z or _splash_cd > 0.0:
			continue
		hits[i] += 1
		_splash_cd = SPLASH_CD
		if holds(i):
			_let_down(world)
			_circle()


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
