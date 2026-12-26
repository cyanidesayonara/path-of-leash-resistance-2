class_name WalkingBossSim
extends BossSim
## A boss on its own feet (docs/specs/bosses.md): it turns as it goes, and
## nobody stands inside it.

const TAUT := 0.97  # of the reel, a leash with something to say

var yaw := 0.0


func _look(angle: float) -> void:
	facing = Vector3(SimMath.cos(angle), 0.0, SimMath.sin(angle))
	yaw = SimMath.atan2(facing.z, facing.x)


## Comes round towards `angle`; how far there still is to go.
func _turn(angle: float, rate: float, dt: float) -> float:
	var off := SimMath.angle(Vector2(SimMath.cos(angle - yaw), SimMath.sin(angle - yaw)))
	var most := rate * dt
	_look(yaw + clampf(off, -most, most))
	return maxf(0.0, absf(off) - most)


func _bearing(at: Vector3) -> float:
	return SimMath.atan2(at.z - pos.z, at.x - pos.x)


func _way(at: Vector3) -> Vector3:
	var to := Vector3(at.x - pos.x, 0.0, at.z - pos.z)
	return to.normalized() if to.length() > 0.01 else facing


static func _beside(p: Vector3, c: Vector3, r: float) -> Vector3:
	var gap := _flat(p, c)
	if gap >= r:
		return p
	var out := Vector3(p.x - c.x, 0.0, p.z - c.z) / gap if gap > 0.01 else Vector3.BACK
	return Vector3(c.x + out.x * r, p.y, c.z + out.z * r)


## A tight leash with some of it where `inside` says.
static func _leash_in(world: SimWorld, r: float, inside: Callable) -> bool:
	for rope in world.ropes:
		if rope.stretch < TAUT:
			continue
		for p in rope.points:
			if inside.call(p, r):
				return true
	return false
