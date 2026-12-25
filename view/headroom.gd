class_name Headroom
extends RefCounted
## How low a dog that ducks and her leash must go under furniture
## (docs/specs/dog-traits.md). Drawing only: the sim lets them through.

static var _near := PackedInt32Array()


## The height a thing at `p` must stay below, INF in the open. `pad` is how
## far from the furniture's edge it already counts.
static func over(grid: SolidGrid, p: Vector3, pad: float) -> float:
	grid.near(p.x, p.z, pad, 0.0, _near)
	var low := INF
	for i in _near:
		var s := grid.solids[i]
		if s.kind.under > 0.0 and Collide.gap(s, p) <= pad:
			low = minf(low, s.bottom() + s.kind.under)
	return low
