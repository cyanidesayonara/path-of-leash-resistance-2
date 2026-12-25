class_name PigeonSim
extends RefCounted
## A flock of pigeons, the first temptation (docs/specs/pigeons.md): it pecks
## on one of the layout's flock spots, bursts when a dog charges it or a
## human walks into it, and flies to the spot farthest from everyone.

enum State { PECKING, FLYING }

const BIRDS := 7
const SPREAD := 1.4  # m, birds stand within this of their spot
const HOP := 0.15  # m, one pecking step
const HOP_MIN := 0.6  # s between steps
const HOP_MAX := 2.0  # s
const STARTLE_RADIUS := 3.0  # m, a dog this close and fast bursts the flock
const STARTLE_SPEED := 2.0  # m/s, under half her trot
const PANIC_RADIUS := 1.0  # m, a dog this close bursts it at any speed
const HUMAN_PANIC_RADIUS := 1.2  # m
const LAUNCH_SPREAD := 0.25  # s, birds leave within this of the burst
const FLY_SPEED := 7.0  # m/s
const FLY_MIN := 1.2  # s
const PEAK_BASE := 2.0  # m above the straight line
const PEAK_PER_M := 0.12  # m of peak per meter flown
const PEAK_MAX := 5.0  # m
## How far every spot stands from the human's route (the layout test).
const ROUTE_CLEAR := 5.0  # m
const PLACE_TRIES := 16

var state: State = State.PECKING
## Where the flock may land, sorted by anchor id; it starts on the first.
var spots: Array[Vector3] = []
var spot := 0
## Every burst so far, for goals.
var bursts := 0
## Who burst the flock last: a dog's index, or -1 for a human (ComboSim).
var burst_by := -1
## Where each bird is this tick, on the ground or in the air.
var birds := PackedVector3Array()
## Which way each bird faces on the ground plane.
var facing := PackedVector2Array()
var _from := PackedVector3Array()
var _to := PackedVector3Array()
var _delay := PackedFloat64Array()
var _hop_in := PackedFloat64Array()
var _flight := 0.0
var _peak := 0.0
var _clock := 0.0
var _rng: SimRng


func _init(p_spots: Array[Vector3], rng: SimRng) -> void:
	spots = p_spots
	_rng = rng
	for i in BIRDS:
		birds.append(_place(spots[0]))
		facing.append(_direction())
		_hop_in.append(_rng.range_float(HOP_MIN, HOP_MAX))
	_from.resize(BIRDS)
	_to.resize(BIRDS)
	_delay.resize(BIRDS)


## The layout's flock spots (anchors of kind `flock`), sorted by id; empty
## when it has none.
static func spots_of(layout: Layout) -> Array[Vector3]:
	var ids: Array[String] = []
	for id: String in layout.anchor_kinds:
		if layout.anchor_kinds[id] == "flock":
			ids.append(id)
	ids.sort()
	var out: Array[Vector3] = []
	for id in ids:
		out.append(layout.anchor(id))
	return out


func step(dogs: Array[DogSim], humans: Array[HumanSim], dt: float) -> void:
	if state == State.PECKING:
		if _startled(dogs, humans):
			_burst(dogs, humans)
		else:
			_peck(dt)
	if state == State.FLYING:
		_fly(dt)


## Dog `by` has sent them up without going near (Digging).
func startle(by: int, dogs: Array[DogSim], humans: Array[HumanSim]) -> void:
	if state == State.PECKING:
		burst_by = by
		_burst(dogs, humans)


## True while bird i is off the ground.
func airborne(i: int) -> bool:
	return state == State.FLYING and _clock > _delay[i] and _clock < _delay[i] + _flight


func write_state(out: StreamPeerBuffer) -> void:
	out.put_u8(state)
	out.put_32(spot)
	out.put_32(bursts)
	out.put_32(burst_by)
	out.put_double(_clock)
	out.put_double(_flight)
	out.put_double(_peak)
	out.put_64(_rng.get_state())
	for i in BIRDS:
		for v: Vector3 in [birds[i], _from[i], _to[i]]:
			out.put_double(v.x)
			out.put_double(v.y)
			out.put_double(v.z)
		out.put_double(facing[i].x)
		out.put_double(facing[i].y)
		out.put_double(_delay[i])
		out.put_double(_hop_in[i])


func _startled(dogs: Array[DogSim], humans: Array[HumanSim]) -> bool:
	for i in dogs.size():
		var d := dogs[i]
		var near := _nearest_bird(d.position)
		var speed := Vector2(d.velocity.x, d.velocity.z).length()
		if near < PANIC_RADIUS or (near < STARTLE_RADIUS and speed > STARTLE_SPEED):
			burst_by = i
			return true
	for h in humans:
		if _nearest_bird(h.position) < HUMAN_PANIC_RADIUS:
			burst_by = -1
			return true
	return false


func _nearest_bird(p: Vector3) -> float:
	var best := INF
	for b in birds:
		best = minf(best, Vector2(b.x - p.x, b.z - p.z).length())
	return best


func _burst(dogs: Array[DogSim], humans: Array[HumanSim]) -> void:
	var next := _farthest_spot(dogs, humans)
	var span := Vector2(spots[next].x - spots[spot].x, spots[next].z - spots[spot].z).length()
	_flight = maxf(FLY_MIN, span / FLY_SPEED)
	_peak = minf(PEAK_MAX, PEAK_BASE + PEAK_PER_M * span)
	for i in BIRDS:
		_from[i] = birds[i]
		_to[i] = _place(spots[next])
		_delay[i] = _rng.range_float(0.0, LAUNCH_SPREAD)
		var way := Vector2(_to[i].x - _from[i].x, _to[i].z - _from[i].z)
		if way.length_squared() > 1e-6:
			facing[i] = way.normalized()
	spot = next
	_clock = 0.0
	bursts += 1
	state = State.FLYING


## Of the other spots, the one whose nearest dog or human is farthest; ties
## go to the lower id. With one spot, that spot.
func _farthest_spot(dogs: Array[DogSim], humans: Array[HumanSim]) -> int:
	var best := spot
	var best_clear := -1.0
	for k in spots.size():
		if k == spot:
			continue
		var clear := INF
		for d in dogs:
			clear = minf(clear, _flat(spots[k], d.position))
		for h in humans:
			clear = minf(clear, _flat(spots[k], h.position))
		if clear > best_clear:
			best_clear = clear
			best = k
	return best


func _peck(dt: float) -> void:
	var at := spots[spot]
	for i in BIRDS:
		_hop_in[i] -= dt
		if _hop_in[i] > 0.0:
			continue
		_hop_in[i] = _rng.range_float(HOP_MIN, HOP_MAX)
		var dir := _direction()
		var p := birds[i] + Vector3(dir.x, 0.0, dir.y) * HOP
		if _flat(p, at) > SPREAD:
			# Back towards the middle instead of out of the spread.
			dir = Vector2(at.x - birds[i].x, at.z - birds[i].z).normalized()
			p = birds[i] + Vector3(dir.x, 0.0, dir.y) * HOP
		birds[i] = p
		facing[i] = dir


func _fly(dt: float) -> void:
	_clock += dt
	var landed := true
	for i in BIRDS:
		var s := clampf((_clock - _delay[i]) / _flight, 0.0, 1.0)
		var p := _from[i].lerp(_to[i], s)
		p.y += 4.0 * _peak * s * (1.0 - s)
		birds[i] = p
		if s < 1.0:
			landed = false
	if landed:
		state = State.PECKING
		for i in BIRDS:
			_hop_in[i] = _rng.range_float(HOP_MIN, HOP_MAX)


## A place inside the spread round `at`, drawn from the flock's stream.
func _place(at: Vector3) -> Vector3:
	for _t in PLACE_TRIES:
		var x := _rng.range_float(-1.0, 1.0)
		var z := _rng.range_float(-1.0, 1.0)
		if x * x + z * z <= 1.0:
			return at + Vector3(x, 0.0, z) * SPREAD
	return at


## A direction on the ground plane drawn from the flock's stream, without
## trigonometry (docs/specs/determinism.md).
func _direction() -> Vector2:
	for _t in PLACE_TRIES:
		var v := Vector2(_rng.range_float(-1.0, 1.0), _rng.range_float(-1.0, 1.0))
		var l2 := v.length_squared()
		if l2 > 0.01 and l2 <= 1.0:
			return v / sqrt(l2)
	return Vector2(0.0, 1.0)  # coord-ok: a direction, not a place


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
