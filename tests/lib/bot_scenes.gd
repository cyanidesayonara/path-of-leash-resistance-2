class_name BotScenes
extends RefCounted
## Where a mission bot stands for a small scene, and what she holds there
## (docs/specs/street-scenes.md).

const OFF := 3.4  # m from the grill while he looks
const AT_GRILL := 0.75  # m from its middle
const BY_LUNCH := 0.7  # m


static func spot(world: SimWorld, g: MissionGoal) -> Vector3:
	var s := world.scenes.all[g.what]
	var hers := (world.humans[0].position - s.at) * Vector3(1.0, 0.0, 1.0)
	match g.what:
		"grill":
			var grill: GrillScene = s
			return s.at + Vector3.FORWARD * (OFF if grill.minds() else AT_GRILL)
		"bury":
			var bury: BuryScene = s
			for k in bury.heaps:
				if k not in bury.on_him:
					var heap := world.business.spots[k]
					return Vector3(heap.center.x, heap.bottom(), heap.center.z)
		"photo":
			return s.at.lerp(s.places["phone"], 0.5)
	return s.at + hers.normalized() * BY_LUNCH


static func holds(g: MissionGoal) -> int:
	return InputFrame.Act.PLANT | (InputFrame.Act.DIG if g.what == "bury" else 0)
