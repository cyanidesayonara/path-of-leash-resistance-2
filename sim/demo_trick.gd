class_name DemoTrick
extends RefCounted
## The whirl shown before it is asked for (docs/specs/first-walk.md): a small
## world of its own holding one pole and what stands near it, where a pair runs
## the trick by itself on the real rope. Never touches the walk's own world.

enum Phase { ROUND, PULL, SWING, OVER }

const NEAR := 9.0  # m from the pole: what else is there for the pair to mind
const RING := 2.1  # m, how far out she runs round it
const LAPS := 1.3
const STAND := 2.6  # m from the pole the human waits at
const STEER := 1.2  # how hard she corrects for being off the ring
const LAND := 0.9  # s after the fling before it is over
const GIVE_UP := 14.0  # s, whatever has happened

var world: SimWorld
var phase := Phase.ROUND
var swept := 0.0
var _pole := Vector3.ZERO
var _was := 0.0
var _after := 0.0


## Beside `pole` in `layout`, the human on the side `from` lies.
func _init(layout: Layout, pole: Solid, from: Vector3) -> void:
	_pole = pole.center
	_pole.y = pole.center.y - pole.half.y
	var out := from - _pole
	out.y = 0.0
	out = out.normalized() if out.length() > 0.1 else Vector3.BACK
	var bare := Layout.new()
	bare.world_bounds = layout.world_bounds
	bare.ground_y = layout.ground_y
	for s in layout.solids:
		var off := Vector2(
			maxf(absf(s.center.x - _pole.x) - s.half.x, 0.0),
			maxf(absf(s.center.z - _pole.z) - s.half.z, 0.0)
		)
		if off.length() < NEAR:
			bare.solids.append(s)
	bare.anchors["spawn_human"] = _pole + out * STAND
	var aside := SimMath.rotated(Vector2(out.x, out.z), -0.7) * RING
	bare.anchors["spawn_dog"] = _pole + Vector3(aside.x, 0.0, aside.y)
	world = SimWorld.new(1, 1, bare)
	world.autopilots[0].enabled = false
	_was = _angle()


func step() -> void:
	if phase == Phase.OVER:
		return
	world.step([InputFrame.make(_move())])
	var now := _angle()
	swept += wrapf(now - _was, -PI, PI)
	_was = now
	match phase:
		Phase.ROUND when absf(swept) >= LAPS * TAU:
			phase = Phase.PULL
		Phase.PULL when world.whirls[0].is_active():
			phase = Phase.SWING
		Phase.SWING when not world.whirls[0].is_active():
			_after += SimClock.DT
			if _after >= LAND:
				phase = Phase.OVER
	if world.tick > GIVE_UP * SimClock.HZ:
		phase = Phase.OVER


func _angle() -> float:
	var d := world.dogs[0].position - _pole
	return SimMath.atan2(d.z, d.x)


func _move() -> Vector2:
	var d := world.dogs[0].position - _pole
	var out := Vector2(d.x, d.z)
	var r := out.length()
	out = out / r if r > 0.01 else Vector2.RIGHT
	match phase:
		Phase.ROUND:
			return (out.orthogonal() + out * (RING - r) * STEER).limit_length(1.0)
		Phase.PULL:
			return out
	return Vector2.ZERO
