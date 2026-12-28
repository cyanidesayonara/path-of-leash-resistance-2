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
## How far up, down and out the framed ground reaches, of half the picture.
const TOP := 0.72
const BOTTOM := 0.93
const SIDE := 0.9
const ASPECT := 16.0 / 9.0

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


## Where the camera sits and looks to frame `bounds` (x and z, m) and `front`
## m of ground before it, at height `ground_y`, from the side `from_yaw` faces
## (rad, 0 looks north, as in CameraRig), with a vertical field of view of
## `fov_deg` in a picture `aspect` wide. The far edge comes to TOP, the near
## one to BOTTOM and the near corners no wider than SIDE.
static func pose(
	bounds: Rect2, ground_y: float, from_yaw: float, fov_deg: float, front := 0.0, aspect := ASPECT
) -> Array[Vector3]:
	var p := deg_to_rad(PITCH)
	var t := tan(deg_to_rad(fov_deg * 0.5))
	var back := Vector2(sin(from_yaw), cos(from_yaw))
	var deep := half_along(bounds, back)
	var wide := half_along(bounds, Vector2(back.y, -back.x))
	# for each m of distance, how far past the pivot the picture reaches
	var beyond := TOP * t / (sin(p) - TOP * t * cos(p))
	var before := BOTTOM * t / (sin(p) + BOTTOM * t * cos(p))
	var span := deep * 2.0 + front
	var dist := span / (beyond + before)
	dist = maxf(dist, wide / (SIDE * t * aspect * (1.0 - before * cos(p))))
	var spare := (beyond + before) * dist - span
	var mid := bounds.get_center() + back * (beyond * dist - spare * 0.5 - deep)
	var pivot := Vector3(mid.x, ground_y, mid.y)
	var away := Vector3(back.x, 0.0, back.y)
	return [pivot + away * cos(p) * dist + Vector3.UP * sin(p) * dist, pivot]


## The camera's arm from `near` to `far` by `e`: round the shorter way, up and
## out together, never over the top of what it looks at.
static func swing(near: Vector3, far: Vector3, e: float) -> Vector3:
	var turn := lerp_angle(atan2(near.x, near.z), atan2(far.x, far.z), e)
	var up := lerpf(asin(near.normalized().y), asin(far.normalized().y), e)
	var length := near.length() * pow(far.length() / near.length(), e)
	return Vector3(sin(turn) * cos(up), sin(up), cos(turn) * cos(up)) * length


## Half of how far `bounds` reaches along `way` (a unit vector in x and z).
static func half_along(bounds: Rect2, way: Vector2) -> float:
	return (bounds.size.x * absf(way.x) + bounds.size.y * absf(way.y)) * 0.5
