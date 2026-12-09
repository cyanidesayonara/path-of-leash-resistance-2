class_name RopeNear
extends RefCounted
## The obstacles near a rope this step, split by shape and flattened for
## RopeSim's inner loops, and the box round them a point must be inside to
## meet a pole or a box.

const REACH_SLACK := 0.001  # m, far beyond rounding

## Poles with their centres and the distance the rope keeps from their axis.
var pole_ids := PackedInt32Array()
var pole_c := PackedVector2Array()
var pole_r := PackedFloat64Array()
## Heights a near pole or box acts below: its top plus the clearance.
var pole_top := PackedFloat64Array()
var box_top := PackedFloat64Array()
var box_bottom := PackedFloat64Array()
var box_ids := PackedInt32Array()
var box_c := PackedVector2Array()
var box_e := PackedVector2Array()
var bar_ids := PackedInt32Array()
## Where a near pole or box can push a point: min x, min z, max x, max z,
## padded by REACH_SLACK. A point outside it meets only its floor and bars.
var reach := Vector4.ZERO


## Splits the broadphase's near obstacles by shape.
func split(obs: RopeObstacles, near: PackedInt32Array) -> void:
	pole_ids.clear()
	pole_c.clear()
	pole_r.clear()
	pole_top.clear()
	box_top.clear()
	box_bottom.clear()
	box_ids.clear()
	box_c.clear()
	box_e.clear()
	bar_ids.clear()
	for o in near:
		if obs.is_pole(o):
			pole_ids.append(o)
			pole_c.append(obs.center[o])
			pole_r.append(obs.radius[o] + RopeSim.CLEARANCE)
			pole_top.append(obs.top[o] + RopeSim.CLEARANCE)
		elif obs.is_bar(o):
			bar_ids.append(o)
		else:
			box_ids.append(o)
			box_top.append(obs.top[o] + RopeSim.CLEARANCE)
			box_bottom.append(obs.bottom[o] - RopeSim.CLEARANCE)
			box_c.append(obs.center[o])
			box_e.append(obs.extent[o])
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for k in pole_ids.size():
		var r := Vector2(pole_r[k], pole_r[k])
		lo = lo.min(pole_c[k] - r)
		hi = hi.max(pole_c[k] + r)
	for k in box_ids.size():
		var e := box_e[k] + Vector2(RopeSim.CLEARANCE, RopeSim.CLEARANCE)
		lo = lo.min(box_c[k] - e)
		hi = hi.max(box_c[k] + e)
	reach = Vector4(lo.x - REACH_SLACK, lo.y - REACH_SLACK, hi.x + REACH_SLACK, hi.y + REACH_SLACK)


## Whether p lies within pad of a near obstacle's surface.
func touches(obs: RopeObstacles, p: Vector3, pad: float) -> bool:
	var q := Vector2(p.x, p.z)
	for k in pole_ids.size():
		var want := pole_r[k] - RopeSim.CLEARANCE + pad
		if q.distance_squared_to(pole_c[k]) < want * want:
			return true
	for k in box_ids.size():
		var rel := q - box_c[k]
		var e := box_e[k]
		if absf(rel.x) >= e.x + pad or absf(rel.y) >= e.y + pad:
			continue
		if obs.distance(box_ids[k], q) < pad:
			return true
	for k in bar_ids.size():
		if obs.distance(bar_ids[k], q) < pad:
			return true
	return false
