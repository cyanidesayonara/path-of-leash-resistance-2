class_name ChaseRig
extends RefCounted
## The camera of a chase (docs/specs/chases.md): it backs away up the street in
## front of the pair and looks back past them at what is coming. It keeps to the
## middle of the way, so no house ever comes between. Toward it is always
## onward, round every corner.

const AHEAD := 11.0  # m along, in front of the middle of the pair
const HIGH := 6.6  # m
const LOOK_ON := 1.6  # m onward of the pair's middle it looks
const LOOK_HIGH := 0.6  # m
const HUMAN_SHARE := 0.62  # of the aim; the rest is the dog's
const PAST := 1.7  # m to the left of them it aims, clear of the panel up there
const ROUND := 5.0  # m either side it takes a corner by
const FOV := 58.0
const HALF_LIFE := 0.16  # s

var position := Vector3.ZERO
var look := Vector3.ZERO
var _s := 0.0


func snap(world: SimWorld) -> void:
	_s = _middle(world)
	_aim(world, 1.0)


func step(world: SimWorld, dt: float) -> void:
	var k := 1.0 - pow(0.5, dt / HALF_LIFE)
	_s = lerpf(_s, _middle(world), k)
	_aim(world, k)


func _middle(world: SimWorld) -> float:
	var sim: SweeperSim = world.boss
	var s := 0.0
	for i in world.humans.size():
		s += sim.went[i]
		s += sim.track.along(world.dogs[i].position, sim.went[i])
	return s / (world.humans.size() * 2.0)


func _aim(world: SimWorld, k: float) -> void:
	var sim: SweeperSim = world.boss
	var mid := Vector3.ZERO
	for i in world.humans.size():
		mid += world.dogs[i].position.lerp(world.humans[i].position, HUMAN_SHARE)
	mid /= float(world.humans.size())
	var on := sim.track.heading(_s, ROUND) * LOOK_ON
	position = sim.track.rounded(_s + AHEAD, ROUND) + Vector3.UP * HIGH
	var left := Vector3.UP.cross(mid - position).normalized() * PAST
	look = look.lerp(mid + on + left + Vector3.UP * LOOK_HIGH, k)
