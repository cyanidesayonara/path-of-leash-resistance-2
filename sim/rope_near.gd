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
## Heights a near pole or box acts between: bottom minus clearance to top plus clearance.
var pole_top := PackedFloat64Array()
var pole_bottom := PackedFloat64Array()
var box_top := PackedFloat64Array()
var box_bottom := PackedFloat64Array()
var box_ids := PackedInt32Array()
var box_c := PackedVector2Array()
var box_e := PackedVector2Array()
var bar_ids := PackedInt32Array()
## Where a near pole, box or bar can push a point: min x, min z, max x,
## max z, padded by REACH_SLACK; everywhere when a bar is near, nowhere when
## nothing is. A point outside it meets only its floor.
var reach := PackedFloat64Array([INF, INF, -INF, -INF])


## Splits the broadphase's near obstacles by shape.
func split(obs: RopeObstacles, near: PackedInt32Array) -> void:
	pole_ids.clear()
	pole_c.clear()
	pole_r.clear()
	pole_top.clear()
	pole_bottom.clear()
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
			pole_bottom.append(obs.bottom[o] - RopeSim.CLEARANCE)
		elif obs.is_bar(o):
			bar_ids.append(o)
		else:
			box_ids.append(o)
			box_top.append(obs.top[o] + RopeSim.CLEARANCE)
			box_bottom.append(obs.bottom[o] - RopeSim.CLEARANCE)
			box_c.append(obs.center[o])
			box_e.append(obs.extent[o])
	# In floats, not Vector2: those hold 32 bits, and REACH_SLACK would cover
	# their rounding only within a few km of the origin.
	var x0 := INF
	var z0 := INF
	var x1 := -INF
	var z1 := -INF
	for k in pole_ids.size():
		var c := pole_c[k]
		var r := pole_r[k]
		x0 = minf(x0, c.x - r)
		z0 = minf(z0, c.y - r)
		x1 = maxf(x1, c.x + r)
		z1 = maxf(z1, c.y + r)
	for k in box_ids.size():
		var c := box_c[k]
		var e := box_e[k]
		x0 = minf(x0, c.x - (e.x + RopeSim.CLEARANCE))
		z0 = minf(z0, c.y - (e.y + RopeSim.CLEARANCE))
		x1 = maxf(x1, c.x + (e.x + RopeSim.CLEARANCE))
		z1 = maxf(z1, c.y + (e.y + RopeSim.CLEARANCE))
	if not bar_ids.is_empty():
		# A bar's push is not bounded by a box here: every point may meet it.
		x0 = -INF
		z0 = -INF
		x1 = INF
		z1 = INF
	reach[0] = x0 - REACH_SLACK
	reach[1] = z0 - REACH_SLACK
	reach[2] = x1 + REACH_SLACK
	reach[3] = z1 + REACH_SLACK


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
