class_name RopeWrap
extends RefCounted
## How far a rope winds round an upright axis: a person's body, a dog's, a
## post (docs/specs/leash.md). Read by the whirl, the body clearance and the
## leash probe.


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
			sweep += last.angle_to(p)
			if absf(sweep) > absf(best):
				best = sweep
		last = p
		have = true
	return best / TAU
