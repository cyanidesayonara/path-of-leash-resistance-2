class_name Overview
extends RefCounted
## The zoomed-out view (DECISIONS.md 23, docs/specs/camera.md, Overview):
## the camera pulls up and back from play until the whole layout sits in
## frame like a model on a table, the tilt-shift lens easing in as it goes,
## and drops back down to the dog the same way. Pure: FollowCamera applies
## the pose, Look reads `share` for the lens.

## How high it looks down at the layout (deg).
const PITCH := 52.0
## How long the zoom takes either way (s).
const ZOOM_TIME := 1.2
## How much of the layout's half diagonal the view's height spans: under 1
## the corners may leave the frame, so the layout fills the picture.
const FIT := 0.8

## Whether the view is zoomed out or on its way out.
var on := false
## The side it looks from (rad, as CameraRig.yaw), held from the moment it
## zoomed out: play's camera keeps turning underneath, the model does not.
var yaw := 0.0
## 0 in play, 1 zoomed out; eased by `step`.
var blend := 0.0


## Starts zooming out from play's side `from_yaw`, or back in.
func toggle(from_yaw: float) -> void:
	set_on(not on, from_yaw)


## Zooms out (holding `from_yaw`) or back in.
func set_on(p_on: bool, from_yaw: float) -> void:
	if p_on and not on:
		yaw = from_yaw
	on = p_on


func step(dt: float) -> void:
	var target := 1.0 if on else 0.0
	blend = move_toward(blend, target, dt / ZOOM_TIME)


func snap() -> void:
	blend = 1.0 if on else 0.0


## The eased blend: 0 in play, 1 zoomed out, smooth at both ends.
func eased() -> float:
	return blend * blend * (3.0 - 2.0 * blend)


## How much of the lens the view gets: none in play, all of it zoomed out.
func share() -> float:
	return eased()


## Where the camera sits and looks to frame `bounds` (x and z, m) at
## height `ground_y`, from the side `from_yaw` faces (rad, 0 looks north, as in
## CameraRig), with a vertical field of view of `fov_deg`.
static func pose(bounds: Rect2, ground_y: float, from_yaw: float, fov_deg: float) -> Array[Vector3]:
	var mid := bounds.get_center()
	var pivot := Vector3(mid.x, ground_y, mid.y)
	var radius := bounds.size.length() * 0.5 * FIT
	var dist := radius / tan(deg_to_rad(fov_deg * 0.5))
	var p := deg_to_rad(PITCH)
	var back := Vector3(sin(from_yaw), 0.0, cos(from_yaw))
	var at := pivot + back * cos(p) * dist + Vector3.UP * sin(p) * dist
	return [at, pivot]
