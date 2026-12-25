class_name CameraHand
extends RefCounted
## The player's own hand on the camera (docs/specs/camera.md, Input): the
## mouse wheel zooms in gentle steps, a right drag, the right stick or Z and
## X turn it round the pair and tilt it. Santtu, 2026-12-16: to look round
## for the pigeons. Pure: the app hands it input, CameraRig reads it.

## One wheel notch scales the arm by this: about a tenth, so a few notches
## make a change you can follow.
const ZOOM_STEP := 1.1
## Closest and farthest, as a share of what the mode would choose.
const ZOOM_MIN := 0.6
const ZOOM_MAX := 3.0
## A right drag turns this many degrees a pixel.
const MOUSE_DEG := 0.15
## Full stick, or a held key: degrees a second.
const STICK_YAW_DEG := 150.0
const STICK_PITCH_DEG := 90.0
## The stick's S-curve (exponent) and dead zone.
const STICK_CURVE := 2.0
const STICK_DEAD := 0.2
## Pitch stays between these (degrees), easing to a stop over the last
## PITCH_EASE before either.
const PITCH_MIN := 20.0
const PITCH_MAX := 70.0
const PITCH_EASE := 10.0

## The arm's length as a share of the mode's own (1: untouched).
var zoom := 1.0
## Degrees added to the mode's pitch: kept in range when the player tilts,
## so the mode's own pitch, even outside the range, stands while untouched.
var pitch_offset := 0.0
## Turning not yet taken by the rig (rad, as CameraRig.yaw).
var _yaw := 0.0
## Whether anything touched the camera since the rig last asked.
var _touched := false


## `notches` of the wheel: positive zooms out, negative in.
func wheel(notches: float) -> void:
	zoom = clampf(zoom * pow(ZOOM_STEP, notches), ZOOM_MIN, ZOOM_MAX)
	_touched = true


## A right drag of `px` pixels: right turns the view to the right (the
## yaw falls), down looks from higher up; `pitch_now` is the pitch drawn.
func drag(px: Vector2, pitch_now: float) -> void:
	_turn(deg_to_rad(-px.x * MOUSE_DEG), px.y * MOUSE_DEG, pitch_now)


## A stick or keys held at `rate` (-1 to 1 each way, as a drag: x right,
## y down; a stick through `shaped` first) for `dt` seconds; the pitch
## eases to a stop near its limits, measured from `pitch_now`.
func hold(rate: Vector2, pitch_now: float, dt: float) -> void:
	var x := clampf(rate.x, -1.0, 1.0)
	var y := clampf(rate.y, -1.0, 1.0)
	if x == 0.0 and y == 0.0:
		return
	var room := PITCH_MAX - pitch_now if y > 0.0 else pitch_now - PITCH_MIN
	var slow := clampf(room / PITCH_EASE, 0.0, 1.0)
	_turn(deg_to_rad(-x * STICK_YAW_DEG * dt), y * STICK_PITCH_DEG * slow * dt, pitch_now)


## The turning since the last call (rad), and whether the camera was
## touched at all; both start over.
func take_yaw() -> float:
	var out := _yaw
	_yaw = 0.0
	return out


func take_touched() -> bool:
	var out := _touched
	_touched = false
	return out


## The pitch to aim for, given the mode's `base`: untouched, the mode's
## own; tilted, the offset added and kept in range. Stores nothing, so a
## pole's pitch or a mode change never trims the player's tilt.
func pitch(base: float) -> float:
	if pitch_offset == 0.0:
		return base
	return clampf(base + pitch_offset, PITCH_MIN, PITCH_MAX)


## Tilting toward a limit stops at it, measured from the pitch drawn.
func _turn(yaw_rad: float, pitch_deg: float, pitch_now: float) -> void:
	_yaw += yaw_rad
	var lo := minf(0.0, PITCH_MIN - pitch_now)
	var hi := maxf(0.0, PITCH_MAX - pitch_now)
	pitch_offset += clampf(pitch_deg, lo, hi)
	_touched = true


## One stick axis through the dead zone and the S-curve.
static func shaped(v: float) -> float:
	var a := absf(v)
	if a < STICK_DEAD:
		return 0.0
	var t := (a - STICK_DEAD) / (1.0 - STICK_DEAD)
	return signf(v) * pow(minf(t, 1.0), STICK_CURVE)
