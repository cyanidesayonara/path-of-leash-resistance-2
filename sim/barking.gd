class_name Barking
extends RefCounted
## A dog who barks (docs/specs/dog-traits.md, Pep): Mark, pressed where there
## is nothing to mark. The crowd jumps back, pigeons leave, and the human
## looks up from the phone.

const CROWD := 5.0  # m
const BIRDS := 6.0  # m
const HUMANS := 9.0  # m
const PEST := 5.5  # m, any dog can bark at a live pest this close
const AGAIN := 0.7  # s between barks


## Dog `i`, before her business is stepped: a press at a spot is a mark.
static func step(world: SimWorld, i: int, intent: InputFrame, dt: float) -> void:
	var dog := world.dogs[i]
	var near_pest := world.pests != null and world.pests.has_live_near(dog.position, PEST)
	if not dog.barks and not near_pest and dog.breath <= 0.0 and not dog.mouthing:
		return
	dog.breath = maxf(0.0, dog.breath - dt)
	var held := DogBusiness.wanted(intent) == DogBusiness.Act.MARK and not dog.planted
	var pressed := held and not dog.mouthing
	dog.mouthing = held
	if not pressed or dog.breath > 0.0:
		return
	if not dog.barks and not near_pest:
		return
	var b := world.business
	var boar := world.boars != null and world.boars.minds()  # no time for a tree
	if (
		not boar
		and b != null
		and b.bladder[i] > 0.0
		and b.nearest(i, dog.position, DogBusiness.Act.MARK) >= 0
	):
		return
	dog.breath = AGAIN
	dog.woofs += 1
	if not dog.barks:
		return
	if world.crowd != null:
		world.crowd.minds.startle(world.crowd, dog.position, CROWD)
		world.crowd.blankets.startle(world.crowd, dog.position)
	if world.flock != null:
		for bird in world.flock.birds:
			if _near(bird, dog.position, BIRDS):
				world.flock.startle(i, world.dogs, world.humans)
				break
	for h in world.humans.size():
		if _near(world.humans[h].position, dog.position, HUMANS):
			world.autopilots[h].look_up()


static func _near(a: Vector3, b: Vector3, reach: float) -> bool:
	return Vector2(a.x - b.x, a.z - b.z).length() < reach
