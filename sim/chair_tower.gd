class_name ChairTower
extends RefCounted
## The chair seller's tower at Els Encants (docs/specs/poblenou.md), after
## PoLR 1's walk 50: every chair they own, one on another. When somebody is
## near, one more goes on and it leans toward whoever is on a phone. A leash
## round it, tight and pulling the other way, holds it up. It is a post to
## the leash and to people, standing or not.

enum Phase { STAND, LEAN, FALL, STACK }

const AT := "chairs_0"
const NEAR := 6.0  # m, somebody to sell a chair to, and a leash from here
const QUIET := 5.0  # s between one more chair and the next
const THANKS := 9.0  # s, after it was saved
const LEAN_FROM := 0.08  # of the way down a second, to begin with
const LEAN_MORE := 0.3  # and this much faster the further it leans
const RIGHTED := 0.55  # of the way back up a second, held well
const DRAGGED := 0.7  # of the way down a second, pulled with the lean
const TIGHT := 1.01  # stretch: a leash that pulls
const DOG := 2.0  # her end counts double: she leans back, they only stand there
const PULL := 0.35  # of one end's pull, what counts as one way or the other
const SAVED_FROM := 0.15  # of the way down: less was never in danger
const FALL_TIME := 0.6  # s, on its way down
const LONG := 3.6  # m of ground it lands on
const WIDE := 1.0  # m either side of its middle
const STACK_TIME := 8.0  # s
const WARN := 0.5  # of the way down: the strip turns amber

var at := Vector3.ZERO
var phase := Phase.STAND
var timer := 0.0
## 0 upright, 1 past saving, and which way it goes.
var lean := 0.0
var way := Vector3.RIGHT
## Times a leash saved it, and times it came down, since the start.
var saves := 0
var falls := 0
## Per pair, the knocks its human has taken.
var hits := PackedInt32Array()
var _most := 0.0
var _quiet := QUIET
var _post := -1


func _init(p_at: Vector3, pairs: int) -> void:
	at = p_at
	hits.resize(pairs)


## Where the tower stands: one spot, or none where a layout has no seller.
static func spot_of(layout: Layout) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if layout.anchors.has(AT):
		out.append(layout.anchors[AT])
	return out


## Which of the leash's posts it is: the pole that stands on its spot.
func find_post(obs: RopeObstacles) -> void:
	for i in obs.size():
		if obs.is_pole(i) and obs.center[i].distance_to(Vector2(at.x, at.z)) < 0.1:
			_post = i


## Whether the ground on its way down is no place to be.
func warns() -> bool:
	return phase == Phase.LEAN or phase == Phase.FALL


## Whether `p` is on the ground it lands on.
func under(p: Vector3, spare := 0.0) -> bool:
	var off := Vector3(p.x - at.x, 0.0, p.z - at.z)
	var along := off.dot(way)
	return along > -spare and along < LONG + spare and (off - way * along).length() < WIDE + spare


func step(world: SimWorld) -> void:
	timer += SimClock.DT
	match phase:
		Phase.STAND when timer >= _quiet:
			_one_more(world)
		Phase.LEAN:
			_sway(_pull(world))
		Phase.FALL when timer >= FALL_TIME:
			_land(world)
		Phase.STACK when timer >= STACK_TIME:
			_stand(QUIET)


func write_state(out: StreamPeerBuffer) -> void:
	out.put_u8(phase)
	for v: float in [timer, lean, way.x, way.z, _most, _quiet]:
		out.put_double(v)
	out.put_32(saves)
	out.put_32(falls)
	for k in hits:
		out.put_32(k)


func _enter(p: Phase) -> void:
	phase = p
	timer = 0.0


func _stand(quiet: float) -> void:
	lean = 0.0
	_quiet = quiet
	_enter(Phase.STAND)


## Somebody is here: up goes one more chair, and it starts to go, toward the
## nearest phone.
func _one_more(world: SimWorld) -> void:
	var best := NEAR
	for h in world.humans:
		var off := Vector3(h.position.x - at.x, 0.0, h.position.z - at.z)
		var far := off.length()
		if far < best and far > 0.01:
			best = far
			way = off / far
	if best < NEAR:
		_most = 0.0
		_enter(Phase.LEAN)


## How the leashes round it pull, against the lean (under 0) or with it. Each
## end pulls toward whoever is on it.
func _pull(world: SimWorld) -> float:
	var sum := 0.0
	for i in world.ropes.size():
		var rope := world.ropes[i]
		if rope.stretch < TIGHT or not rope.touch.has(_post):
			continue
		sum += DOG * _toward(world.dogs[i].position) + _toward(world.humans[i].position)
	return sum


## How far toward the lean somebody at `p` is, from -1 to 1.
func _toward(p: Vector3) -> float:
	return Vector3(p.x - at.x, 0.0, p.z - at.z).normalized().dot(way)


func _sway(pull: float) -> void:
	var rate := LEAN_FROM + LEAN_MORE * lean
	if pull < -PULL:
		rate = -RIGHTED
	elif pull > PULL:
		rate = maxf(rate, DRAGGED)
	lean = clampf(lean + rate * SimClock.DT, 0.0, 1.0)
	_most = maxf(_most, lean)
	if lean >= 1.0:
		falls += 1
		_enter(Phase.FALL)
	elif lean <= 0.0:
		if _most >= SAVED_FROM:
			saves += 1
			_stand(THANKS)
		else:
			_stand(QUIET)


## Chairs land round a dog and on a human.
func _land(world: SimWorld) -> void:
	_enter(Phase.STACK)
	for i in world.humans.size():
		var h := world.humans[i]
		if under(h.position):
			hits[i] += 1
			world.autopilots[i].stumble_to(h, h.position + way * 1.2)
