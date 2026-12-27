class_name PinSpots
extends RefCounted
## Keeps the name plates of the zoomed-out view (PlaceLabels) off each other: a
## plate behind another goes higher on its pole. The squares choose first, then
## the sights, then the streets, and one that finds no room at all stays down.

const FAR := 1.8  # times as large, the farthest: all read the same from up there
const UP: Array[float] = [0.0, 5.0, -7.0, 10.0, -13.0, 15.0, 20.0]  # m on its pole
const RANKS := 3
const NEVER := 9  # the rank of one that stays down
const APART := 1.08  # of its size, the room a plate takes
const EDGE := 0.97  # of the way up the picture, no plate goes past


## One plate: where its pole stands, how high it is on it (m) and how large.
class Pin:
	var foot := Vector3.ZERO
	var high := 24.0
	var size := Vector2.ONE
	var rank := 0  # the lowest chooses first; a square's, 0, comes up whatever is in the way
	var up := 0.0  # m that `arrange` puts it higher
	var shown := true


## m from `eye` to the nearest square's, which is as large as it is.
static func nearest(pins: Array[Pin], eye: Vector3) -> float:
	var out := INF
	for rank in RANKS:
		for pin in pins:
			if pin.rank == rank:
				out = minf(out, eye.distance_to(pin.foot))
		if out < INF:
			break
	return maxf(out, 1.0)


static func scale_of(foot: Vector3, eye: Vector3, near: float) -> float:
	return clampf(eye.distance_to(foot) / near, 1.0, FAR)


## Finds room for all of `pins` in the picture from `eye` toward `look`, `fov` degrees
## tall. What each takes of the picture, in the order they chose.
static func arrange(pins: Array[Pin], eye: Vector3, look: Vector3, fov: float) -> Array[Rect2]:
	var near := nearest(pins, eye)
	var top := tan(deg_to_rad(fov * 0.5)) * EDGE
	var to_view := Transform3D(Basis.looking_at(look - eye, Vector3.UP), eye).affine_inverse()
	var taken: Array[Rect2] = []
	for rank in RANKS:
		for pin in pins:
			if pin.rank != rank:
				continue
			var large := scale_of(pin.foot, eye, near)
			pin.shown = false
			for up in UP:
				var at := to_view * (pin.foot + Vector3.UP * (pin.high + up) * large)
				var half := pin.size * large * APART * 0.5 / -at.z
				var mid := Vector2(at.x, at.y) / -at.z + Vector2(0.0, half.y / APART)
				var over := Rect2(mid - half, half * 2.0)
				if (
					over.end.y < top
					and not taken.any(func(r: Rect2) -> bool: return r.intersects(over))
				):
					pin.up = up
					pin.shown = true
					taken.append(over)
					break
			if rank == 0 and not pin.shown:
				pin.up = 0.0
				pin.shown = true
				taken.append(Rect2(-INF, -INF, 0.0, 0.0))
	return taken
