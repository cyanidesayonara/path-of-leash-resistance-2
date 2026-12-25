class_name WindSim
extends RefCounted
## Gusts (docs/specs/weather.md): one way for the whole walk, calm between
## them, and a warning before each. A gust gives a slack leash its whole reel
## to belly with and carries it downwind; a taut one has none to give. Only a
## walk whose mission asks for wind has one, so no other replay changes.

enum Phase { CALM, COMING, BLOWING }

const CALM_TIME := Vector2(6.0, 10.0)  # s, the least and the most
const COMING_TIME := 1.4  # s: the warning
const BLOW_TIME := 2.8  # s
const RISE_TIME := 0.35  # s to full
const FALL_TIME := 0.9  # s to nothing
const PUSH := 17.0  # m/s^2 on a point of the leash, full on
const LIFT := 1.02  # of gravity: a slack leash floats
const FLUTTER := 5.0  # m/s^2 across the wind, running along the leash
const FLUTTER_RATE := 11.0  # rad/s
const FLUTTER_STEP := 0.55  # rad from point to point
const LIGHT := 0.8  # a dog under this heft drifts
const DRIFT := 0.9  # m/s, one that weighed nothing

## Downwind, 1 m long, on the ground.
var way := Vector3.RIGHT
var phase := Phase.CALM
var timer := 0.0
## 0-1, how hard it blows now.
var strength := 0.0
var gusts := 0
var _wait := 0.0
var _rng: SimRng


func _init(p_way: Vector3, rng: SimRng) -> void:
	way = p_way
	_rng = rng
	_wait = _rng.range_float(CALM_TIME.x, CALM_TIME.y)


## The way a wind blows to, `degrees` clockwise from north.
static func towards(degrees: float) -> Vector3:
	var a := degrees * PI / 180.0
	return Vector3(SimMath.sin(a), 0.0, -SimMath.cos(a))


## 0-1 over the warning: what the leaves, the washing and the sound go by.
func warning() -> float:
	return clampf(timer / COMING_TIME, 0.0, 1.0) if phase == Phase.COMING else 0.0


## Before the ropes step: what a gust gives each is kept as its velocity.
func step(world: SimWorld) -> void:
	timer += SimClock.DT
	match phase:
		Phase.CALM when timer >= _wait:
			_enter(Phase.COMING)
		Phase.COMING when timer >= COMING_TIME:
			_enter(Phase.BLOWING)
			gusts += 1
		Phase.BLOWING when timer >= BLOW_TIME:
			_enter(Phase.CALM)
			_wait = _rng.range_float(CALM_TIME.x, CALM_TIME.y)
	strength = 0.0
	if phase == Phase.BLOWING:
		strength = minf(timer / RISE_TIME, (BLOW_TIME - timer) / FALL_TIME)
		strength = clampf(strength, 0.0, 1.0)
	for rope in world.ropes:
		push(rope, world.tick)
	if strength > 0.0:
		for dog in world.dogs:
			_push_dog(dog, world.solid_grid)


func write_state(out: StreamPeerBuffer) -> void:
	out.put_u8(phase)
	out.put_double(timer)
	out.put_double(strength)
	out.put_double(_wait)
	out.put_32(gusts)
	out.put_64(_rng.get_state())


func _enter(p: Phase) -> void:
	phase = p
	timer = 0.0


## A point held by a pole stays held; the rest take the push.
func push(rope: RopeSim, tick: int) -> void:
	rope.blown = strength
	if strength <= 0.0:
		return
	var share := strength * SimClock.DT * SimClock.DT
	var across := Vector3(-way.z, 0.0, way.x)
	for i in range(1, RopeSim.N - 1):
		if rope.touch[i] >= 0:
			continue
		var wave := SimMath.sin(tick * SimClock.DT * FLUTTER_RATE - i * FLUTTER_STEP)
		var force := way * PUSH + across * FLUTTER * wave + Vector3.UP * RopeSim.GRAVITY * LIFT
		rope.prev[i] -= force * share


func _push_dog(dog: DogSim, grid: SolidGrid) -> void:
	if dog.heft >= LIGHT or dog.planted:
		return
	dog.position += way * DRIFT * (1.0 - dog.heft) * strength * SimClock.DT
	dog.collide(grid)
