class_name SightLook
extends RefCounted
## The look button (docs/specs/look-at.md): the camera swings round behind the
## pair till what is worth a look is over them, and back again. Held, it lasts
## as long as it is held; tapped, till the next tap, or till it is over. The
## dog can be steered all the while.

const TAP := 0.35  # s, a press shorter than this stays on
const EASE_IN := 0.55  # s to turn there
const EASE_OUT := 0.45  # s to turn back
const DISTANCE := 8.4  # m behind the pair
const HEIGHT := 2.9  # m over them
const OVER := 13.0  # deg over the middle of the picture, where it is held
const MOST_UP := 26.0  # deg the camera looks up, at most
const MOST_DOWN := 14.0  # deg, and down
const FOLLOW := 5.0  # 1/s after a thing that moves
const CLEAR := 0.5  # m kept off a wall
const NEAREST := 3.2  # m from the pair, however tight the street

var sights := Sights.new()
var on := false
## What is offered or being looked at, {} for nothing.
var what := {}
var seen: Dictionary[String, bool] = {}
var _t := 0.0  # how far it has turned, 0 to 1
var _held := -1.0  # s since the press, below 0 when not held
## Which way it is from the pair (rad, 0 is south), how far and how high.
var _yaw := 0.0
var _far := 10.0
var _high := 0.0
var _p := Vector3.ZERO


func bind(layout: Layout) -> void:
	sights.bind(layout)
	what = {}
	seen.clear()
	snap(false)


func press() -> void:
	if on:
		on = false
		_held = -1.0
		return
	if what.is_empty():
		return
	on = true
	_held = 0.0
	if sights.stands(what):
		var id: String = what["id"]
		seen[id] = true
	if _t <= 0.0:
		_aim(1.0)


func release() -> void:
	if _held > TAP:
		on = false
	_held = -1.0


## At once there, or at once back.
func snap(to: bool) -> void:
	on = to and not what.is_empty()
	_held = -1.0
	_t = 1.0 if on else 0.0
	if on:
		_aim(1.0)


func step(world: SimWorld, p: Vector3, dt: float) -> void:
	_p = p
	if _held >= 0.0:
		_held += dt
	if not on:
		what = sights.offer(world, p, seen)
	elif not sights.stands(what):
		what = sights.happening(world, p)  # one thing can lead to the next
		on = not what.is_empty()
	elif Sights.far_from(what, p) > Sights.NEAR * 1.5:
		on = false  # walked away from it
	_t = clampf(_t + (dt / EASE_IN if on else -dt / EASE_OUT), 0.0, 1.0)
	if on:
		_aim(1.0 - exp(-FOLLOW * dt))


func eased() -> float:
	return smoothstep(0.0, 1.0, _t)


## Where the camera is and looks, turned to it all the way.
func pose(pivot: Vector3, solids: Array[Solid]) -> Array[Vector3]:
	var way := Vector3(sin(_yaw), 0.0, cos(_yaw))
	var arm := Vector3.UP * HEIGHT - way * DISTANCE
	var free := 1.0
	for s in solids:
		if s.kind.shape != KindRecord.Shape.GROUND and not s.kind.camera_fade and s.kind.is_solid():
			free = minf(free, CameraRig._segment_hits_solid(pivot + Vector3.UP, pivot + arm, s))
	var room := maxf(arm.length() * free - CLEAR, NEAREST) if free < 1.0 else arm.length()
	var from := pivot + arm.normalized() * room
	var gone := _far + Vector2(from.x - pivot.x, from.z - pivot.z).length()
	var rise := rad_to_deg(atan2(_high - from.y, gone))
	var pitch := deg_to_rad(clampf(rise - OVER, -MOST_DOWN, MOST_UP))
	return [from, from + (way * cos(pitch) + Vector3.UP * sin(pitch)) * room]


## Turns `share` of the way to where the thing is now, round and not through.
func _aim(share: float) -> void:
	if what.is_empty():
		return
	var at: Vector3 = what["at"]
	var off := Vector2(at.x - _p.x, at.z - _p.z)
	if off.length_squared() > 1e-4:
		_yaw = lerp_angle(_yaw, atan2(off.x, off.y), share)
	_far = lerpf(_far, off.length(), share)
	_high = lerpf(_high, at.y, share)
