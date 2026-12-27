class_name CremadaSim
extends RefCounted
## The night of the Cremada in Badalona (docs/specs/cremada.md): devils who
## shower the street with sparks from a fork, and the Dimoni, who burns on the
## beach once somebody has come to see it and the drones have drawn over the
## sea what they came to draw. The sparks do a dog no harm, and one
## can dance under them. A human under them drops back and the phone takes a
## knock. A taut leash across the shins sits a devil down and the fork goes out.

enum Devil { DANCE, RAISE, SHOWER, SIT }
enum Fire { WAITS, SHOW, BURNS, ASHES }

const KIND := "cremada"  # the festival
const ANCHOR := "diable_%d"
const DIMONI := "dimoni"  # the solid
const RADIUS := 0.27  # m
const TALL := 1.75  # m
const RING := 0.8  # m, what one dances round
const PACE := 1.5  # m/s along it
const NOTICE := 5.6  # m, a human this near has the fork go up
const ASKS := 2.4  # m, or a dog this near
const RAISE_TIME := 1.1  # s, the warning
const SHOWER_TIME := 3.2  # s
const REACH := 2.2  # m, the shower's
const EDGE := 0.45  # m inside it that a human may brush
const DANCED_TIME := 1.0  # s under it, for a dog
const REST := 9.0  # s before the same one lights another
const SIT_TIME := 3.0  # s
const NEAR := 22.0  # m from the Dimoni to a human who sets it off
const SHOW_TIME := 24.0  # s the drones fly before he is lit
const SKY := Vector3(6.0, 16.5, 48.0)  # m from him to the middle of it, over the sea
const BURN_TIME := 9.0  # s until it falls in
const SEEN := 26.0  # m, as far off as a dog can watch it from

var home: Array[Vector3] = []
var at: Array[Vector3] = []
var state := PackedByteArray()
var state_t := PackedFloat64Array()  # s in this state
var rest := PackedFloat64Array()
var fire: Fire = Fire.WAITS
var fire_t := 0.0  # s
var dimoni := Vector3.ZERO
## Whether a dog was there as it fell in.
var watched := false
## Per pair: showers their dog has danced under, devils their leash sat down,
## and showers over their human, a crack each.
var dances := PackedInt32Array()
var tumbles := PackedInt32Array()
var knocks := PackedInt32Array()
var _turn := 0.0
var _under := PackedFloat64Array()  # s each dog has been under this one: devil * pairs + pair
var _struck := PackedByteArray()  # each devil's shower has hit somebody


func _init(layout: Layout, pairs: int) -> void:
	home = spots_of(layout)
	at = home.duplicate()
	state.resize(home.size())
	state_t.resize(home.size())
	rest.resize(home.size())
	_struck.resize(home.size())
	_under.resize(home.size() * pairs)
	dances.resize(pairs)
	tumbles.resize(pairs)
	knocks.resize(pairs)
	var him := layout.solid(DIMONI)
	if him != null:
		dimoni = him.center


## Where its devils dance, or nothing where a layout has none.
static func spots_of(layout: Layout) -> Array[Vector3]:
	var out: Array[Vector3] = []
	while layout.anchors.has(ANCHOR % out.size()):
		out.append(layout.anchors[ANCHOR % out.size()])
	return out


func step(world: SimWorld, dt: float) -> void:
	_turn = fposmod(_turn + PACE / RING * dt, TAU)
	for i in at.size():
		state_t[i] += dt
		rest[i] = maxf(0.0, rest[i] - dt)
		match state[i]:
			Devil.DANCE:
				_dance(world, i, dt)
				if rest[i] <= 0.0 and _noticed(world, at[i]):
					_enter(i, Devil.RAISE)
			Devil.RAISE:
				if state_t[i] >= RAISE_TIME:
					_enter(i, Devil.SHOWER)
			Devil.SHOWER:
				_shower(world, i, dt)
			Devil.SIT:
				if state_t[i] >= SIT_TIME:
					_enter(i, Devil.DANCE)
		if state[i] != Devil.SIT:
			_trip(world, i)
	_burn(world, dt)


## How far through its present state devil `i` is, 0 to 1; 0 while it dances.
func share(i: int) -> float:
	match state[i]:
		Devil.RAISE:
			return minf(state_t[i] / RAISE_TIME, 1.0)
		Devil.SHOWER:
			return minf(state_t[i] / SHOWER_TIME, 1.0)
		Devil.SIT:
			return minf(state_t[i] / SIT_TIME, 1.0)
	return 0.0


## How far the Dimoni has burned, 0 to 1.
func burnt() -> float:
	if fire in [Fire.WAITS, Fire.SHOW]:
		return 0.0
	return 1.0 if fire == Fire.ASHES else minf(fire_t / BURN_TIME, 1.0)


## Seconds since the drones took off, below 0 before that.
func show_t() -> float:
	match fire:
		Fire.WAITS:
			return -1.0
		Fire.SHOW:
			return fire_t
		Fire.BURNS:
			return SHOW_TIME + fire_t
	return SHOW_TIME + BURN_TIME + fire_t


## What there is to look up at just now, INF for nothing.
func sky() -> Vector3:
	return dimoni + SKY if fire in [Fire.SHOW, Fire.BURNS] else Vector3.INF


func append_bodies(out: Array[Vector4]) -> void:
	for i in at.size():
		if state[i] != Devil.SIT:  # the leash that did it runs free over them
			out.append(Vector4(at[i].x, at[i].y + TALL, at[i].z, RADIUS))


func write_state(out: StreamPeerBuffer) -> void:
	out.put_double(_turn)
	for i in at.size():
		out.put_double(at[i].x)
		out.put_double(at[i].z)
		out.put_u8(state[i])
		out.put_double(state_t[i])
		out.put_double(rest[i])
		out.put_u8(_struck[i])
	for t in _under:
		out.put_double(t)
	out.put_u8(fire)
	out.put_double(fire_t)
	out.put_u8(1 if watched else 0)
	for p in dances.size():
		out.put_32(dances[p])
		out.put_32(tumbles[p])
		out.put_32(knocks[p])


## Round the spot, and out of everybody's way.
func _dance(world: SimWorld, i: int, dt: float) -> void:
	var a := _turn + TAU * i / at.size()
	var to := home[i] + Vector3(SimMath.cos(a), 0.0, SimMath.sin(a)) * RING
	var p := at[i].move_toward(Vector3(to.x, at[i].y, to.z), PACE * 1.5 * dt)
	for h in world.humans:
		p = _clear(p, h.position, HumanSim.RADIUS)
	p = Collide.push_out_near(world.solid_grid, p, RADIUS, TALL)
	at[i] = p


func _shower(world: SimWorld, i: int, dt: float) -> void:
	for h in world.humans.size():
		if _struck[i] == 0 and _flat(world.humans[h].position, at[i]) < REACH - EDGE:
			_struck[i] = 1
			knocks[h] += 1
			var human := world.humans[h]
			var back := human.position - at[i]
			back.y = 0.0
			back = -human.facing if back.length_squared() < 1e-6 else back.normalized()
			world.autopilots[h].stumble_to(human, human.position + back * REACH * 2.0)
	for d in dances.size():
		if _flat(world.dogs[d].position, at[i]) > REACH:
			continue
		var k := i * dances.size() + d
		var was := _under[k]
		_under[k] += dt
		if was < DANCED_TIME and _under[k] >= DANCED_TIME:
			dances[d] += 1
	if state_t[i] >= SHOWER_TIME:
		_enter(i, Devil.DANCE)


func _trip(world: SimWorld, i: int) -> void:
	for r in mini(world.ropes.size(), tumbles.size()):
		var rope := world.ropes[r]
		if rope.stretch < CapgrosSim.TAUT:
			continue
		for p in rope.points:
			var low := p.y - at[i].y < CapgrosSim.KNEE
			if low and _flat(p, at[i]) < RADIUS + CapgrosSim.SHIN:
				_enter(i, Devil.SIT)
				tumbles[r] += 1
				return


func _burn(world: SimWorld, dt: float) -> void:
	fire_t += dt
	if fire == Fire.WAITS and _nearest(world, dimoni) < NEAR:
		fire = Fire.SHOW
		fire_t = 0.0
	elif fire == Fire.SHOW and fire_t >= SHOW_TIME:
		fire = Fire.BURNS
		fire_t = 0.0
	elif fire == Fire.BURNS and fire_t >= BURN_TIME:
		fire = Fire.ASHES
		fire_t = 0.0
		for d in world.dogs:
			watched = watched or _flat(d.position, dimoni) < SEEN


func _enter(i: int, s: Devil) -> void:
	if state[i] in [Devil.SHOWER, Devil.SIT] or s == Devil.SIT:
		rest[i] = REST
	state[i] = s
	state_t[i] = 0.0
	if s == Devil.SHOWER:
		_struck[i] = 0
		for d in dances.size():
			_under[i * dances.size() + d] = 0.0


## A human on their way here, or a dog who has come to dance.
func _noticed(world: SimWorld, p: Vector3) -> bool:
	for d in world.dogs:
		if _flat(d.position, p) < ASKS:
			return true
	return _nearest(world, p) < NOTICE


func _nearest(world: SimWorld, p: Vector3) -> float:
	var best := INF
	for h in world.humans:
		best = minf(best, _flat(h.position, p))
	return best


static func _clear(p: Vector3, of: Vector3, wide: float) -> Vector3:
	var off := Vector2(p.x - of.x, p.z - of.z)
	var need := wide + RADIUS
	if off.length_squared() >= need * need:
		return p
	off = off.normalized() * need if off.length_squared() > 1e-9 else Vector2(need, 0.0)
	return Vector3(of.x + off.x, p.y, of.z + off.y)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
