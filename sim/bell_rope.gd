class_name BellRopeSim
extends RefCounted
## The Cathedral Cloister bell-rope in Barri Gòtic: wrap your leash around
## the cloister bell post and pull taut to ring the bronze bell overhead.
## Ringing wakes the human (look_up), startles nearby pigeons, and spooks
## nearby street pests into fleeing. Pure sim; drawn by BellRopeView.

const AT := "bell_0"
const TIGHT := 1.01  # stretch: a leash that pulls on the rope
const PULL_TIME := 0.25  # s of taut pull before the bell tolls
const COOLDOWN := 5.0  # s swing & cooldown between rings
const SCARE_RADIUS := 18.0  # m reach of the bell's peal on pigeons and pests
const FLEE_TIME := 3.5  # s a spooked pest flees

var at := Vector3.ZERO
var rings := 0
var ring_t := 0.0
var pull_t := 0.0
var last_pair := -1
var _post := -1


func _init(p_at: Vector3) -> void:
	at = p_at


## Where the bell post stands: one spot, or none where a layout has no bell.
static func spot_of(layout: Layout) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if layout.anchors.has(AT):
		out.append(layout.anchors[AT])
	return out


## Finds the wrappable pole at the bell anchor.
func find_post(obs: RopeObstacles) -> void:
	for i in obs.size():
		if obs.is_pole(i) and obs.center[i].distance_to(Vector2(at.x, at.z)) < 0.2:
			_post = i
			return


func step(world: SimWorld) -> void:
	if ring_t > 0.0:
		ring_t = maxf(0.0, ring_t - SimClock.DT)
		return
	if _post < 0:
		return
	var who := _pulling_pair(world)
	if who >= 0:
		pull_t += SimClock.DT
		if pull_t >= PULL_TIME:
			_toll(world, who)
	else:
		pull_t = maxf(0.0, pull_t - SimClock.DT)


func write_state(out: StreamPeerBuffer) -> void:
	out.put_32(rings)
	out.put_double(ring_t)
	out.put_double(pull_t)
	out.put_32(last_pair)


func _pulling_pair(world: SimWorld) -> int:
	for i in world.ropes.size():
		var rope := world.ropes[i]
		if rope.stretch >= TIGHT and rope.touch.has(_post):
			return i
	return -1


func _toll(world: SimWorld, who: int) -> void:
	rings += 1
	ring_t = COOLDOWN
	pull_t = 0.0
	last_pair = who
	if who >= 0 and who < world.autopilots.size() and not world.autopilots[who].is_fallen():
		world.autopilots[who].look_up()
	if world.flock != null and not world.flock.spots.is_empty():
		var spot := world.flock.spots[world.flock.spot]
		if _flat(spot, at) <= SCARE_RADIUS:
			world.flock.startle(who, world.dogs, world.humans)
	if world.pests != null:
		_scare_pests(world.pests)


func _scare_pests(pests: PestSim) -> void:
	for i in pests.kinds.size():
		var st := pests.state[i]
		if (
			st == PestSim.State.KO
			or st == PestSim.State.TIED
			or st == PestSim.State.TRIPPED
			or st == PestSim.State.FLEE
		):
			continue
		if _flat(pests.pos[i], at) > SCARE_RADIUS:
			continue
		var away := Vector3(pests.pos[i].x - at.x, 0.0, pests.pos[i].z - at.z)
		pests.flee_dir[i] = away.normalized() if away.length_squared() > 1e-4 else Vector3.RIGHT
		pests.state[i] = PestSim.State.FLEE
		pests.timer[i] = FLEE_TIME


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
