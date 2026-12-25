class_name Digging
extends RefCounted
## A dog who digs anywhere (docs/specs/dog-traits.md, Perla): Dig held in the
## open fills as it does at a flower bed, and each time it is full the dirt
## goes out behind her. Birds in the way of it leave, and her human stops to
## wipe their phone.

const THROW := 3.0  # m, how far the dirt reaches
const HALF_COS := 0.8  # within about 37 degrees of straight back


## After the dogs and leashes have moved: dog `i`, having moved at `speed`.
static func step(world: SimWorld, i: int, intent: InputFrame, speed: float, dt: float) -> void:
	var dog := world.dogs[i]
	if dog.digs <= 1.0:
		return
	var at_it := DogBusiness.wanted(intent) == DogBusiness.Act.DIG and not dog.planted
	if not at_it or dog.air_left > 0.0 or speed > DogBusiness.STILL:
		dog.dug = 0.0
		return
	dog.dug += dog.digs * dt
	if dog.dug < DogBusiness.DIG_TIME:
		return
	dog.dug = 0.0
	dog.throws += 1
	if world.flock != null:
		for b in world.flock.birds:
			if hits(dog, b):
				world.flock.startle(i, world.dogs, world.humans)
				break
	for h in world.humans.size():
		if hits(dog, world.humans[h].position) and not _held(world, h):
			world.autopilots[h].dust(world.humans[h])


## Whether dirt she throws now lands on `p`.
static func hits(dog: DogSim, p: Vector3) -> bool:
	var to := Vector2(p.x - dog.position.x, p.z - dog.position.z)
	var gap := to.length()
	if gap > THROW or absf(p.y - dog.position.y) > DogSim.HEIGHT * 2.0:
		return false
	var back := -Vector2(dog.facing.x, dog.facing.z).normalized()
	return gap < DogSim.RADIUS or to.dot(back) >= gap * HALF_COS


## On the end of a yank, a whirl or a giant's arm, they have other worries.
static func _held(world: SimWorld, h: int) -> bool:
	if world.whirls[h].is_active() or world.tugs[h].state == TugSim.Conv.YANK:
		return true
	return world.boss != null and (world.boss.holds(h) or world.boss.filmed())
