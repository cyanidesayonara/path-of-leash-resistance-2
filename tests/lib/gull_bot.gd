class_name GullBot
extends RefCounted
## Plays La Gavina (docs/specs/bosses.md) by reading what she shows: runs the
## leash taut across her ring, plants in the wind and under the lift, boops
## her when she is out of breath and winds her leg up at the end.

const PLANT: int = InputFrame.Act.PLANT
const SPRINT: int = InputFrame.Act.SPRINT
const LAP_R := 0.95  # m round her leg

var world: SimWorld


func _init(w: SimWorld) -> void:
	world = w


func next() -> InputFrame:
	var g: GullSim = world.boss
	var dog := world.dogs[0].position
	var human := world.humans[0].position
	match g.state:
		GullSim.State.MARK, GullSim.State.DIVE:
			return _pull_across(g.ring, human, dog)
		GullSim.State.WARN, GullSim.State.BEAT, GullSim.State.LIFT:
			return InputFrame.make(Vector2.ZERO, PLANT)
		GullSim.State.WINDED:
			return _to(g.pos, dog, SPRINT)
		GullSim.State.SPENT:
			return _finish(g, dog)
	return _to(human, dog, 0) if _far(human, dog) > 1.6 else InputFrame.make(Vector2.ZERO)


## Straight away from the human, past the ring, and plant once it is taut.
func _pull_across(ring: Vector3, human: Vector3, dog: Vector3) -> InputFrame:
	var clear := _far(dog, ring) > GullSim.RING + 0.25
	# a dog that skids brakes sooner, or she slides the human into the ring
	var skids := world.dogs[0].runs
	var stretch := world.ropes[0].stretch
	if clear and stretch >= (0.93 if skids else 0.98):
		return InputFrame.make(Vector2.ZERO, PLANT)
	var from := Vector2(ring.x - human.x, ring.z - human.z)
	if from.length() < 0.2:
		from = Vector2(dog.x - human.x, dog.z - human.z)
	return InputFrame.make(from.normalized(), 0 if skids and stretch > 0.6 else SPRINT)


## Round her leg until it is tied, then the beak.
func _finish(g: GullSim, dog: Vector3) -> InputFrame:
	if g.tied:
		return _to(g.pos + g.facing * GullSim.BEAK, dog, 0)
	return _round(g.pos, dog)


func _round(at: Vector3, dog: Vector3) -> InputFrame:
	var out := Vector2(dog.x - at.x, dog.z - at.z)
	if out.length() > LAP_R * 2.0:
		return _to(at, dog, 0)
	var n := out.normalized()
	return InputFrame.make((Vector2(-n.y, n.x) + n * (LAP_R - out.length())).normalized())


static func _to(at: Vector3, from: Vector3, bits: int) -> InputFrame:
	return InputFrame.make(Vector2(at.x - from.x, at.z - from.z).normalized(), bits)


static func _far(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
