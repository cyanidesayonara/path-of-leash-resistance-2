class_name ControlFrame
extends RefCounted
## Held control frame (docs/specs/camera.md, Input): holds the control yaw
## while a direction is held so camera motion never yanks player steering.
## Re-locks when input returns to the dead zone or turns > 70 deg in 0.2 s,
## blending smoothly over 0.25 s.

const HOLD_THRESHOLD := 0.25
const SNAP_ANGLE := 1.22173  # 70 deg in rad
const SNAP_WINDOW := 0.2  # s
const BLEND_TIME := 0.25  # s

var _locked_yaw := 0.0
var _start_yaw := 0.0
var _target_yaw := 0.0
var _blend_t := 1.0
var _held := false
var _prev_dir := Vector2.ZERO
var _turn_accum := 0.0


func reset(yaw := 0.0) -> void:
	_locked_yaw = yaw
	_start_yaw = yaw
	_target_yaw = yaw
	_blend_t = 1.0
	_held = false
	_prev_dir = Vector2.ZERO
	_turn_accum = 0.0


func current_yaw() -> float:
	return _locked_yaw


## Converts screen-relative input (x = right, y = down) into world XZ input.
func to_world(screen_move: Vector2, camera_yaw: float, dt: float) -> Vector2:
	var mag := screen_move.length()
	if mag <= HOLD_THRESHOLD:
		_held = false
		_start_blend(camera_yaw)
		_prev_dir = Vector2.ZERO
		_turn_accum = 0.0
		_advance_blend(dt)
		return Vector2.ZERO
	var dir := screen_move / mag
	if not _held:
		_held = true
		_start_blend(camera_yaw)
		_prev_dir = dir
		_turn_accum = 0.0
	else:
		# Decaying sliding-window turn accumulator over SNAP_WINDOW.
		_turn_accum *= exp(-dt / SNAP_WINDOW)
		_turn_accum += absf(_prev_dir.angle_to(dir))
		_prev_dir = dir
		if _turn_accum > SNAP_ANGLE:
			_start_blend(camera_yaw)
			_turn_accum = 0.0
	_advance_blend(dt)
	var c := cos(_locked_yaw)
	var s := sin(_locked_yaw)
	# At yaw = 0: right = (+x, 0), down = (0, +z), matching Input.get_vector.
	return Vector2(c * screen_move.x + s * screen_move.y, -s * screen_move.x + c * screen_move.y)


func _start_blend(camera_yaw: float) -> void:
	if absf(wrapf(camera_yaw - _target_yaw, -PI, PI)) > 1e-4:
		_start_yaw = _locked_yaw
		_target_yaw = camera_yaw
		_blend_t = 0.0


func _advance_blend(dt: float) -> void:
	if _blend_t >= 1.0:
		return
	_blend_t = minf(1.0, _blend_t + dt / maxf(BLEND_TIME, 1e-4))
	_locked_yaw = lerp_angle(_start_yaw, _target_yaw, _blend_t)
