class_name FollowCamera
extends Camera3D
## Node wrapper over CameraRig (docs/specs/camera.md): applies the pure rig's
## transform to this Camera3D, plus fixed placement for Drive shots.

const OFFSET := Vector3(0.0, 11.0, 8.0)  # m, default offset for fixed Drive camera
const EASE := 4.0  # 1/s

var rig := CameraRig.new()
var _target := Vector3.ZERO


func set_mode(m: CameraRig.Mode) -> void:
	rig.set_mode(m)
	fov = rig.fov_deg


func cycle_mode() -> String:
	rig.set_mode(CameraRig.next_mode(rig.mode))
	fov = rig.fov_deg
	return CameraRig.mode_name(rig.mode)


func snap_world(world: SimWorld) -> void:
	rig.snap_world(world)
	_apply_rig()


func follow_world(world: SimWorld, dt: float) -> void:
	rig.step_world(world, dt)
	_apply_rig()


func snap_to(target: Vector3) -> void:
	_target = target
	position = _target + OFFSET
	look_at(_target, Vector3.UP)


## A fixed view: look at `target` from `target + offset`.
func place(target: Vector3, offset: Vector3) -> void:
	_target = target
	position = target + offset
	look_at(target, Vector3.UP)


func follow(target: Vector3, dt: float) -> void:
	_target = _target.lerp(target, 1.0 - exp(-EASE * dt))
	position = _target + OFFSET
	look_at(_target, Vector3.UP)


func _apply_rig() -> void:
	fov = rig.fov_deg
	position = rig.position
	if position.distance_squared_to(rig.pivot) > 1e-4:
		look_at(rig.pivot, Vector3.UP)
