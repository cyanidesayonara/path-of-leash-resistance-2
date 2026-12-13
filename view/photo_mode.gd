class_name PhotoMode
extends RefCounted
## Diorama photo mode (P key): freezes the walk while letting you orbit and zoom
## freely around your dog and human, swing the sun live with K, and snap a PNG
## to out/photos/ with Space. Pure math, tested headless.

const ORBIT_SPEED := 1.8  # rad/s
const PITCH_SPEED := 1.1  # rad/s
const ZOOM_SPEED := 14.0  # m/s
const MIN_DIST := 3.5  # m
const MAX_DIST := 65.0  # m
const MIN_PITCH := 0.14  # rad (~8 deg)
const MAX_PITCH := 1.38  # rad (~79 deg)
const PHOTOS_DIR := "out/photos"

var active := false
var target := Vector3.ZERO
var yaw := 0.0
var pitch := 0.55
var dist := 12.0


func enter(p_target: Vector3, cam_pos: Vector3) -> void:
	active = true
	target = p_target
	var off := cam_pos - p_target
	dist = clampf(off.length(), MIN_DIST, MAX_DIST)
	var flat := Vector2(off.x, off.z).length()
	yaw = atan2(off.x, off.z)
	pitch = clampf(atan2(off.y, maxf(flat, 0.01)), MIN_PITCH, MAX_PITCH)


func exit() -> void:
	active = false


func step(orbit: Vector2, zoom: float, dt: float) -> void:
	if not active:
		return
	yaw += orbit.x * ORBIT_SPEED * dt
	pitch = clampf(pitch + orbit.y * PITCH_SPEED * dt, MIN_PITCH, MAX_PITCH)
	dist = clampf(dist + zoom * ZOOM_SPEED * dt, MIN_DIST, MAX_DIST)


func camera_position() -> Vector3:
	var h := cos(pitch) * dist
	return target + Vector3(sin(yaw) * h, sin(pitch) * dist, cos(yaw) * h)


func apply(cam: Camera3D) -> void:
	if not active or cam == null:
		return
	var pos := camera_position()
	cam.look_at_from_position(pos, target, Vector3.UP)
