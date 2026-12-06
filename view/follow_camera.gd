class_name FollowCamera
extends Camera3D
## Placeholder until the camera spec (docs/specs/camera.md) is built in M2:
## a fixed-angle camera looking north (-z) that eases toward the middle of
## the dogs. Fixed yaw keeps screen up = -z, which the app's input relies on.

const OFFSET := Vector3(0.0, 11.0, 8.0)  # m from the target, above the roofs
const EASE := 4.0  # 1/s, higher follows tighter

var _target := Vector3.ZERO


func snap_to(target: Vector3) -> void:
	_target = target
	_apply()


## A fixed view: look at `target` from `target + offset`.
func place(target: Vector3, offset: Vector3) -> void:
	_target = target
	position = target + offset
	look_at(target, Vector3.UP)


func follow(target: Vector3, dt: float) -> void:
	_target = _target.lerp(target, 1.0 - exp(-EASE * dt))
	_apply()


func _apply() -> void:
	position = _target + OFFSET
	look_at(_target, Vector3.UP)
