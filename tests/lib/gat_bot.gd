class_name GatBot
extends RefCounted
## Plays El Gat (docs/specs/bosses.md) by reading what he shows: out from
## under the paw and back for the boop, the leash tight behind him and under
## the pounce, round his tail and up to his nose.

const PLANT: int = InputFrame.Act.PLANT
const SPRINT: int = InputFrame.Act.SPRINT
const TAIL_LAP := 1.0  # m
const CLEAR := 0.7  # m past a ring
const REACH := 5.4  # m, a leash and what it gives
const ASIDE := 3.2  # m
const HELD := 1.05  # of the reel, there is no more to be had

var world: SimWorld

var _unhook := false


func _init(w: SimWorld) -> void:
	world = w


func next() -> InputFrame:
	var g: GatSim = world.boss
	var dog := world.dogs[0].position
	var human := world.humans[0].position
	match g.state:
		GatSim.State.SWAT, GatSim.State.CROUCH, GatSim.State.LEAP:
			var r := GatSim.SWAT_R if g.state == GatSim.State.SWAT else GatSim.POUNCE_R
			return _past(g.mark, r, human, dog)
		GatSim.State.SORE, GatSim.State.NOSE:
			var sore := g.state == GatSim.State.SORE
			return _to(
				g.pos + g.facing * GatSim.HEAD if sore else g.nose(), dog, SPRINT if sore else 0
			)
		GatSim.State.BACK, GatSim.State.WARN, GatSim.State.SWEEP:
			return _behind(g, human, dog)
		GatSim.State.SULK:
			return _wind(g, human, dog)
		GatSim.State.HOME, GatSim.State.ROUND, GatSim.State.SETTLED:
			var gap := Vector2(human.x - dog.x, human.z - dog.z)
			return InputFrame.make(gap.normalized() if gap.length() > 1.6 else Vector2.ZERO)
	return _aside(g, human, dog)


## Straight away from the human over the ring, and plant once it is tight.
func _past(ring: Vector3, r: float, human: Vector3, dog: Vector3) -> InputFrame:
	var from := Vector2(ring.x - human.x, ring.z - human.z)
	if from.length() < 0.2:
		from = Vector2(dog.x - human.x, dog.z - human.z)
	if world.ropes[0].stretch > HELD and _far(dog, ring) < r + 0.2:
		return _to(dog, ring, SPRINT)  # a palm has the leash: out, any way
	return _haul(from.normalized(), _far(dog, ring) > r + CLEAR)


## The leash over the ground his tail will cross, and tight.
func _behind(g: GatSim, human: Vector3, dog: Vector3) -> InputFrame:
	var over := g.pos - g.facing * (GatSim.RUMP + 1.6)
	var way := Vector2(over.x - human.x, over.z - human.z).normalized()
	var spot := Vector3(human.x + way.x * REACH, 0.0, human.z + way.y * REACH)
	var to := Vector2(spot.x - dog.x, spot.z - dog.z)
	return _haul(to.normalized() if to.length() > 0.4 else way, to.length() < 1.2)


## Beside your human, well clear of them: what he wants is the dog.
func _aside(g: GatSim, human: Vector3, dog: Vector3) -> InputFrame:
	var from := Vector2(human.x - g.pos.x, human.z - g.pos.z).normalized()
	var side := Vector2(-from.y, from.x)
	if side.dot(Vector2(dog.x - human.x, dog.z - human.z)) < 0.0:
		side = -side
	var to := Vector2(human.x + side.x * ASIDE - dog.x, human.z + side.y * ASIDE - dog.z)
	return InputFrame.make(to.limit_length(1.0) if to.length() > 0.3 else Vector2.ZERO)


## Runs `way`, and plants once the leash is tight and she is clear.
func _haul(way: Vector2, clear: bool) -> InputFrame:
	# a dog that skids brakes sooner, or she slides the human along
	var skids := world.dogs[0].runs
	var stretch := world.ropes[0].stretch
	if clear and stretch >= (0.93 if skids else 0.98):
		return InputFrame.make(Vector2.ZERO, PLANT)
	return InputFrame.make(way, 0 if skids and stretch > 0.6 else SPRINT)


## Round the end of his tail, the way the leash already goes.
func _wind(g: GatSim, human: Vector3, dog: Vector3) -> InputFrame:
	if _hooked(g, human, dog):
		return _round_his_nose(g, dog)
	var turns := MissionSim.turns_round(world.ropes[0], g.tail())
	return _round(g.tail(), dog, TAIL_LAP, -1.0 if turns > 0.0 else 1.0)


func _round_his_nose(g: GatSim, dog: Vector3) -> InputFrame:
	var ahead := g.nose() + g.facing * 1.2
	if (ahead - dog).dot(g.facing) > 1.0:
		ahead.z += 2.6 * signf(dog.z - g.pos.z)
	return _to(ahead, dog, 0)


## Whether the leash lies over his back to the human on his other side: then
## it is round by his nose, not on by his tail.
func _hooked(g: GatSim, human: Vector3, dog: Vector3) -> bool:
	if world.ropes[0].stretch > HELD and (dog.z - g.pos.z) * (human.z - g.pos.z) < 0.0:
		_unhook = true
	elif (dog.z - g.pos.z) * (human.z - g.pos.z) > 0.0:
		_unhook = false
	return _unhook


static func _round(at: Vector3, dog: Vector3, r: float, way: float) -> InputFrame:
	var out := Vector2(dog.x - at.x, dog.z - at.z)
	if out.length() > r * 2.0:
		return _to(at, dog, 0)
	var n := out.normalized()
	var move := Vector2(-n.y, n.x) * way + n * (r - out.length()) * 1.5
	return InputFrame.make(move.normalized())


static func _to(at: Vector3, from: Vector3, bits: int) -> InputFrame:
	return InputFrame.make(Vector2(at.x - from.x, at.z - from.z).normalized(), bits)


static func _far(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
