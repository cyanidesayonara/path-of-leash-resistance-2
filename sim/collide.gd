class_name Collide
extends RefCounted
## Bodies against the layout's solids, in the ground plane. A body is an
## upright capsule reduced to a circle at its feet plus a height. Solids
## whose record blocks bodies push it out; ground solids give it its floor.
## Our own code, not engine physics, so it is part of the deterministic sim.

## Anything whose top is at most this far above the feet is stepped onto.
const STEP_UP := 0.2  # m
const ITERATIONS := 3


## The top of the highest ground solid under p that the feet can reach.
static func floor_y(solids: Array[Solid], p: Vector3, fallback: float) -> float:
	var best := -INF
	for s in solids:
		if s.kind.shape != KindRecord.Shape.GROUND:
			continue
		var top := s.top()
		if top > p.y + STEP_UP or top <= best:
			continue
		var l := _local(s, p)
		if absf(l.x) <= s.half.x and absf(l.y) <= s.half.z:
			best = top
	return best if best > -INF else fallback


## p pushed out of every blocking solid that its height overlaps.
static func push_out(solids: Array[Solid], p: Vector3, radius: float, height: float) -> Vector3:
	var out := p
	for _i in ITERATIONS:
		var moved := false
		for s in solids:
			if s.kind.shape == KindRecord.Shape.GROUND or not s.kind.is_solid():
				continue
			if s.top() <= out.y + STEP_UP or s.bottom() >= out.y + height:
				continue
			var fixed := _push_one(s, out, radius)
			if fixed != out:
				out = fixed
				moved = true
		if not moved:
			break
	return out


static func _push_one(s: Solid, p: Vector3, radius: float) -> Vector3:
	var l := _local(s, p)
	var push := Vector2.ZERO
	if s.kind.shape == KindRecord.Shape.POLE:
		var reach := s.radius() + radius
		if l.length_squared() >= reach * reach:
			return p
		var dir := l.normalized() if l.length_squared() > 1e-12 else Vector2.RIGHT
		push = dir * reach - l
	else:
		# Box and bar footprints are both rectangles of half.x by half.z.
		var hx := s.half.x
		var hz := s.half.z
		var inside := absf(l.x) < hx and absf(l.y) < hz
		if inside:
			var dx := hx - absf(l.x) + radius
			var dz := hz - absf(l.y) + radius
			if dx < dz:
				push = Vector2(signf(l.x) * dx if l.x != 0.0 else dx, 0.0)
			else:
				push = Vector2(0.0, signf(l.y) * dz if l.y != 0.0 else dz)
		else:
			var near := Vector2(clampf(l.x, -hx, hx), clampf(l.y, -hz, hz))
			var d := l - near
			if d.length_squared() >= radius * radius:
				return p
			push = d.normalized() * radius - d
	var w := _world_dir(s, push)
	return Vector3(p.x + w.x, p.y, p.z + w.y)


## p in the solid's local frame: x along its yawed x axis, y along local z.
static func _local(s: Solid, p: Vector3) -> Vector2:
	var dx := p.x - s.center.x
	var dz := p.z - s.center.z
	var c := cos(s.yaw)
	var n := sin(s.yaw)
	return Vector2(dx * c - dz * n, dx * n + dz * c)


static func _world_dir(s: Solid, v: Vector2) -> Vector2:
	var c := cos(s.yaw)
	var n := sin(s.yaw)
	return Vector2(v.x * c + v.y * n, -v.x * n + v.y * c)
