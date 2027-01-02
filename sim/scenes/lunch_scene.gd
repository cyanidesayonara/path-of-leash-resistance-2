class_name LunchScene
extends StreetScene
## A fisherman asleep beside his sandwich, and a gull who has seen it
## (docs/specs/street-scenes.md): she comes down, hops up to it and has it,
## unless a dog runs at her or barks. Or the dog has it herself.

enum Phase { AWAY, LAND, HOP, PECK, OFF, GONE, THANKS }

const NEAR := 10.0  # m, a dog for her to try her luck with
const OUT := 3.4  # m from the sandwich, where she comes down
const SIDES: Array[float] = [0.0, 1.2, -1.2]  # rad off the way from him to it
const PAUSE := 1.2  # s between one go and the next
const LANDING := 0.8  # s, seen coming
const HOPS := 1.1  # m/s
const AT_IT := 0.35  # m
const PECK := 1.0  # s to have it
const SCARE := 1.8  # m
const BARK := 6.0  # m
const ANOTHER := 6.0  # s till he has unwrapped the next
const GUARDS := 3
const HERS := 0.9  # m, a dog's nose at it
const EATS := 0.8  # s, Sniff held

## The gull, where she came down, and how often she was seen off since the
## last sandwich.
var gull := Vector3.ZERO
var from := Vector3.ZERO
var guards := 0
var lost := 0
var _side := 0
var _eating := PackedFloat64Array()
var _woofs := PackedInt32Array()


func begin(world: SimWorld) -> void:
	_eating.resize(world.dogs.size())
	_woofs.resize(world.dogs.size())
	for i in world.dogs.size():
		_woofs[i] = world.dogs[i].woofs


func step(world: SimWorld) -> void:
	var barked := _barked(world)
	match phase:
		Phase.AWAY when t >= PAUSE and dog_by(world, at, NEAR) >= 0:
			_come_down()
		Phase.LAND when t >= LANDING:
			enter(Phase.HOP)
		Phase.HOP:
			gull = gull.move_toward(at, HOPS * SimClock.DT)
			if flat(gull, at) <= AT_IT:
				enter(Phase.PECK)
		Phase.PECK when t >= PECK:
			lost += 1
			_gone()
		Phase.OFF when t >= LANDING:
			enter(Phase.AWAY)
		Phase.GONE when t >= ANOTHER:
			enter(Phase.AWAY)
	if phase == Phase.HOP or phase == Phase.PECK:
		var who := dog_by(world, gull, SCARE)
		_see_off(who if who >= 0 else barked)
	if phase != Phase.GONE and phase != Phase.THANKS:
		_eat(world)


func write_state(out: StreamPeerBuffer) -> void:
	super(out)
	for v: float in [gull.x, gull.z, from.x, from.z]:
		out.put_double(v)
	for n: int in [guards, lost, _side]:
		out.put_32(n)
	for s in _eating:
		out.put_double(s)


## Whether the gull is down, and can be run at.
func down() -> bool:
	return phase == Phase.LAND or phase == Phase.HOP or phase == Phase.PECK


func _come_down() -> void:
	_side = (_side + rng.range_int(1, SIDES.size() - 1)) % SIDES.size()
	var way := at - places["fisherman"]
	var v := SimMath.rotated(Vector2(way.x, way.z).normalized(), SIDES[_side]) * OUT
	from = at + Vector3(v.x, 0.0, v.y)
	gull = from
	enter(Phase.LAND)


func _see_off(who: int) -> void:
	if who < 0:
		return
	guards += 1
	if guards >= GUARDS:
		win(who)
		enter(Phase.THANKS)
	else:
		enter(Phase.OFF)


func _eat(world: SimWorld) -> void:
	for i in _eating.size():
		var at_it := world.dogs[i].sniffing and flat(world.dogs[i].position, at) <= HERS
		_eating[i] = _eating[i] + SimClock.DT if at_it else 0.0
		if _eating[i] >= EATS:
			_eating.fill(0.0)
			ate[i] += 1
			_gone()
			return


func _gone() -> void:
	guards = 0
	enter(Phase.GONE)


## The pair whose dog barked this tick where the gull hears it, or -1.
func _barked(world: SimWorld) -> int:
	var who := -1
	for i in _woofs.size():
		if world.dogs[i].woofs > _woofs[i] and flat(world.dogs[i].position, gull) < BARK:
			who = i
		_woofs[i] = world.dogs[i].woofs
	return who
