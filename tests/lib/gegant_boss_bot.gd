class_name GegantBossBot
extends RefCounted
## Plays El Gegant (docs/specs/bosses.md) by reading what he shows: steps out
## of the lane with the leash taut across it, keeps clear of the robe, runs
## ahead of the dance, winds him up and boops him when he bows.

const PLANT: int = InputFrame.Act.PLANT
const SPRINT: int = InputFrame.Act.SPRINT
const DANCE_R := 2.1  # m
const WIND_R := 1.5

var world: SimWorld


func _init(w: SimWorld) -> void:
	world = w


func next() -> InputFrame:
	var g: GegantBossSim = world.boss
	var dog := world.dogs[0].position
	var human := world.humans[0].position
	match g.state:
		GegantBossSim.State.AIM, GegantBossSim.State.CHARGE:
			return _across(g, human, dog)
		GegantBossSim.State.WARN, GegantBossSim.State.TWIRL:
			return _tow(g.pos, human, dog)
		GegantBossSim.State.DIZZY:
			return _to(g.pos, dog, SPRINT)
		GegantBossSim.State.DANCE:
			return _round(g.pos, dog, DANCE_R, g.spin, SPRINT)
		GegantBossSim.State.SPENT, GegantBossSim.State.BOW:
			return _finish(g, dog)
	return _to(human, dog, 0) if _far(human, dog) > 1.6 else InputFrame.make(Vector2.ZERO)


## To the other side of the lane from the human, then plant.
func _across(g: GegantBossSim, human: Vector3, dog: Vector3) -> InputFrame:
	var side := Vector3(-g.facing.z, 0.0, g.facing.x)
	var human_off := (human - g.pos).dot(side)
	var dog_off := (dog - g.pos).dot(side)
	var way := -signf(human_off) if absf(human_off) > 0.05 else 1.0
	# a dog that skids brakes sooner, or she slides the human into the lane
	var skids := world.dogs[0].runs
	var stretch := world.ropes[0].stretch
	if dog_off * way > 1.4 and stretch >= (0.93 if skids else 0.98):
		return InputFrame.make(Vector2.ZERO, PLANT)
	var bits := 0 if skids and stretch > 0.6 else SPRINT
	return InputFrame.make(Vector2(side.x, side.z) * way, bits)


## Straight away from him, with the human behind.
func _tow(at: Vector3, human: Vector3, dog: Vector3) -> InputFrame:
	var away := Vector2(human.x - at.x, human.z - at.z).normalized()
	var spot := Vector3(human.x + away.x * 8.0, 0.0, human.z + away.y * 8.0)
	return _to(spot, dog, SPRINT)


func _finish(g: GegantBossSim, dog: Vector3) -> InputFrame:
	if g.state == GegantBossSim.State.BOW:
		return _to(g.nose(), dog, 0)
	var turns := MissionSim.turns_round(world.ropes[0], g.pos)
	return _round(g.pos, dog, WIND_R, -1.0 if turns > 0.0 else 1.0, 0)


static func _round(at: Vector3, dog: Vector3, r: float, way: float, bits: int) -> InputFrame:
	var out := Vector2(dog.x - at.x, dog.z - at.z)
	if out.length() > r * 2.0:
		return _to(at, dog, bits)
	var n := out.normalized()
	var move := Vector2(-n.y, n.x) * way + n * (r - out.length()) * 1.5
	return InputFrame.make(move.normalized(), bits)


static func _to(at: Vector3, from: Vector3, bits: int) -> InputFrame:
	return InputFrame.make(Vector2(at.x - from.x, at.z - from.z).normalized(), bits)


static func _far(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
