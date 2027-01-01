class_name RopeWrap
extends RefCounted
## How far a rope winds round an upright axis: a person's body, a dog's, a
## post (docs/specs/leash.md). Measures for the leash lab
## (tests/lib/leash_probe.gd) and the leash tests; the sim's own winding
## measures are RopeSim's.


## Turns the rope sweeps round an upright axis at c (x, z): the largest run
## of consecutive points within reach of the axis and at or above y_min,
## signed, counterclockwise on (x, z) positive.
static func about(pts: PackedVector3Array, c: Vector2, reach: float, y_min: float) -> float:
	var best := 0.0
	var sweep := 0.0
	var have := false
	var last := Vector2.ZERO
	for k in pts.size():
		var p := Vector2(pts[k].x, pts[k].z) - c
		if p.length() > reach or pts[k].y < y_min:
			have = false
			sweep = 0.0
			continue
		if have:
			sweep += SimMath.angle_to(last, p)
			if absf(sweep) > absf(best):
				best = sweep
		last = p
		have = true
	return best / TAU


## Turns the rope sweeps round an upright axis at c (x, z) from its last
## point (the hand) along the points that stay within reach of the axis and
## at or above y_min, signed, counterclockwise on (x, z) positive: a leash
## leaving the hand sweeps a little, one round the waist half a turn or more.
## A point resting on an obstacle (`touch[k] >= 0`) is wound round that, not
## the axis, and ends the sweep.
static func from_end(
	pts: PackedVector3Array, c: Vector2, reach: float, y_min: float, touch := PackedInt32Array()
) -> float:
	var k := pts.size() - 1
	if k < 1:
		return 0.0
	var sweep := 0.0
	var last := Vector2(pts[k].x, pts[k].z) - c
	while k > 0:
		k -= 1
		var p := Vector2(pts[k].x, pts[k].z) - c
		if p.length() > reach or pts[k].y < y_min:
			break
		if k < touch.size() and touch[k] >= 0:
			break
		sweep += SimMath.angle_to(last, p)
		last = p
	return sweep / TAU


## Whether a stretch of the rope under `height` above `at` passes within
## `reach` of it on the ground plan.
static func passes(pts: PackedVector3Array, at: Vector3, reach: float, height: float) -> bool:
	var p2 := Vector2(at.x, at.z)
	for k in pts.size():
		if pts[k].y - at.y >= height:
			continue
		if Vector2(pts[k].x, pts[k].z).distance_to(p2) <= reach:
			return true
		if k + 1 < pts.size() and pts[k + 1].y - at.y < height:
			var a := Vector2(pts[k].x, pts[k].z)
			var b := Vector2(pts[k + 1].x, pts[k + 1].z)
			if Geometry2D.get_closest_point_to_segment(p2, a, b).distance_to(p2) <= reach:
				return true
	return false
