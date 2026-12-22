class_name Herding
extends RefCounted
## Bruna's work (docs/specs/dog-traits.md): walking close by her human, she
## leans on them without touching, and they give way as if it had been their
## idea. Beside them turns them, behind them hurries them. In front she
## only leads: braking there, she held up every walk (the bots, seed 1). A
## trot does it; a sprint past or a dog standing about does not.

const REACH := 1.7  # m between the two, where they start to feel her
const FULL := 0.9  # m, where they feel all of it
const PRESS := 0.95  # m/s they give way at most
const RISE := 4.0  # m/s^2 it comes on at
const FADE := 1.1  # m/s^2 it goes at, so weaving behind them works
const AHEAD := 0.5  # of the way to them she may be ahead: 60 degrees off their nose
const POST_AHEAD := 3.0  # m she looks along their new way for a post
const SLOWEST := 0.5  # m/s, her own pace: under it she is only there


## One step for a pair, after the human has walked theirs from `was`.
static func step(
	dog: DogSim, human: HumanSim, ap: HumanAutopilot, world: SimWorld, was: Vector3, dt: float
) -> void:
	if not dog.herds and human.nudge == Vector3.ZERO:
		return
	var off_feet := ap.state in [HumanAutopilot.State.STUMBLE, HumanAutopilot.State.FALLEN]
	if off_feet or human.arrived or human.paused:
		human.nudge = Vector3.ZERO
		return
	var want := Vector3.ZERO if leads(dog, human, was) else press(dog, human)
	human.nudge = human.nudge.move_toward(want, (RISE if want != Vector3.ZERO else FADE) * dt)
	if human.nudge == Vector3.ZERO:
		return
	var give := onward(human.nudge, human, was)
	if _into_a_post(human, give, world.rope_obstacles):
		return
	human.position += give * dt
	human.collide(world.solid_grid)
	if ap.state in [HumanAutopilot.State.WALK, HumanAutopilot.State.TURN]:
		var going := human.facing * HumanSim.WALK_SPEED + give
		if going.length_squared() > 0.04:
			human.facing = going.normalized()


## What they feel of her now: a velocity away from her.
static func press(dog: DogSim, human: HumanSim) -> Vector3:
	if not dog.herds or dog.planted or dog.busy:
		return Vector3.ZERO
	var pace := Vector2(dog.velocity.x, dog.velocity.z).length()
	if pace < SLOWEST or pace > DogSim.SPEED * dog.pace * 1.05:
		return Vector3.ZERO
	var away := Vector3(human.position.x - dog.position.x, 0.0, human.position.z - dog.position.z)
	var d := away.length()
	if d >= REACH or d < 1e-4:
		return Vector3.ZERO
	return away / d * (PRESS * minf(1.0, (REACH - d) / (REACH - FULL)))


## Whether she is out in front, where a dog on a leash mostly is.
static func leads(dog: DogSim, human: HumanSim, was: Vector3) -> bool:
	var to := Vector3(dog.position.x - human.position.x, 0.0, dog.position.z - human.position.z)
	return to.normalized().dot(way_of(human, was)) > AHEAD


## The way they are going: by how they moved from `was`, which along a wall
## is not how they face.
static func way_of(human: HumanSim, was: Vector3) -> Vector3:
	var went := Vector3(human.position.x - was.x, 0.0, human.position.z - was.z)
	return went.normalized() if went.length() > 1e-4 else human.facing


## `give` without what of it would take them back the way they came.
static func onward(give: Vector3, human: HumanSim, was: Vector3) -> Vector3:
	var way := way_of(human, was)
	return give - way * minf(0.0, give.dot(way))


## Whether giving way puts them on a line that meets a lamppost. Her walking
## beside them broke the phone three times as often as Millie's.
static func _into_a_post(human: HumanSim, give: Vector3, obs: RopeObstacles) -> bool:
	var turned := human.facing * HumanSim.WALK_SPEED + give
	return HumanAutopilot.pole_ahead(human.position, turned, obs, POST_AHEAD)
