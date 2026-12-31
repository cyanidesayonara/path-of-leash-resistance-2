class_name Collide
extends RefCounted
## Bodies against the layout's solids, in the ground plane. A body is an
## upright capsule reduced to a circle at its feet plus a height. Solids
## whose record blocks bodies push it out; ground solids give it its floor.
## Our own code, not engine physics, so it is part of the deterministic sim.

## Anything whose top is at most this far above the feet is stepped onto.
const STEP_UP := 0.2  # m
const ITERATIONS := 3
const BODY := 1.5  # m, the height that ground may not cut through (buried)
## How far push_out_near's pushes may carry a body before it falls back to
## every solid: its query covers this much round the body's start.
const NEAR_MARGIN := 1.0  # m

## Scratch for the grid's answers; the sim runs on one thread.
static var _near := PackedInt32Array()


## The top of the highest ground solid under p that the feet can reach.
static func floor_y(solids: Array[Solid], p: Vector3, fallback: float) -> float:
	var best := -INF
	for s in solids:
		if s.kind.shape != KindRecord.Shape.GROUND:
			continue
		if s.slope_axis == 0:
			var top := s.top()
			if top > p.y + STEP_UP or top <= best:
				continue
			var l := _local(s, p)
			if absf(l.x) <= s.half.x and absf(l.y) <= s.half.z:
				best = top
		else:
			if s.top_min() > p.y + STEP_UP or s.top_max() <= best:
				continue
			var l := _local(s, p)
			if absf(l.x) <= s.half.x and absf(l.y) <= s.half.z:
				var top := s.top_at(l.x, l.y)
				if top <= p.y + STEP_UP and top > best:
					best = top
	return best if best > -INF else fallback


## How far under the top of the ground p is: 0 for anybody who stands on
## something. A step is a thin slab, so ground no higher than a body over the
## feet counts, unless it is a deck, made to be walked under. Feet put deeper
## than STEP_UP never come up by themselves (floor_y), so whoever places a body
## asks first.
static func buried(solids: Array[Solid], p: Vector3) -> float:
	var deep := 0.0
	for s in solids:
		if s.kind.shape != KindRecord.Shape.GROUND or s.kind.id == "deck":
			continue
		if s.top() <= p.y or s.bottom() >= p.y + BODY:
			continue
		var l := _local(s, p)
		if absf(l.x) <= s.half.x and absf(l.y) <= s.half.z:
			deep = maxf(deep, s.top() - p.y)
	return deep


## p pushed out of every blocking solid that its height overlaps. A body that
## ducks goes under the kinds with room beneath them (KindRecord.under); one
## in the air (DogLeap) is over whatever stands no higher than `over`.
static func push_out(
	solids: Array[Solid], p: Vector3, radius: float, height: float, ducks := false, over := -INF
) -> Vector3:
	var out := p
	for _i in ITERATIONS:
		var moved := false
		for s in solids:
			if s.kind.shape == KindRecord.Shape.GROUND or not s.kind.is_solid():
				continue
			if s.top() <= out.y + STEP_UP or s.bottom() >= out.y + height:
				continue
			if ducks and s.kind.under > 0.0:
				continue
			if over > -INF and s.top() <= over and s.kind.thickness <= 0.0:
				continue
			var fixed := _push_one(s, out, radius)
			if fixed != out:
				out = fixed
				moved = true
		if not moved:
			break
	return out


## floor_y over the grid's solids near p: the same answer, from the few
## that can be under it.
static func floor_near(grid: SolidGrid, p: Vector3, fallback: float) -> float:
	grid.near(p.x, p.z, 0.0, 0.0, _near)
	var best := -INF
	for i in _near:
		if grid.ground[i] == 0:
			continue
		if grid.sloped[i] == 0:
			var t := grid.top[i]
			if t > p.y + STEP_UP or t <= best:
				continue
			var s := grid.solids[i]
			var l := _local(s, p)
			if absf(l.x) <= s.half.x and absf(l.y) <= s.half.z:
				best = t
		else:
			var s := grid.solids[i]
			if s.top_min() > p.y + STEP_UP or s.top_max() <= best:
				continue
			var l := _local(s, p)
			if absf(l.x) <= s.half.x and absf(l.y) <= s.half.z:
				var t := s.top_at(l.x, l.y)
				if t <= p.y + STEP_UP and t > best:
					best = t
	return best if best > -INF else fallback


## Downhill slide boost vector (m/s) when standing on a sloped surface with
## slide_boost > 0; Vector3.ZERO elsewhere.
static func slide_near(grid: SolidGrid, p: Vector3) -> Vector3:
	if not grid.has_slopes:
		return Vector3.ZERO
	grid.near(p.x, p.z, 0.0, 0.0, _near)
	var best := -INF
	var on: Solid = null
	for i in _near:
		if grid.ground[i] == 0:
			continue
		var s := grid.solids[i]
		var t := grid.top[i]
		if grid.sloped[i] != 0:
			if s.top_min() > p.y + STEP_UP or s.top_max() <= best:
				continue
			var l := _local(s, p)
			if absf(l.x) > s.half.x or absf(l.y) > s.half.z:
				continue
			t = s.top_at(l.x, l.y)
			if t <= p.y + STEP_UP and t > best:
				best = t
				on = s
		else:
			if t > p.y + STEP_UP or t <= best:
				continue
			var l := _local(s, p)
			if absf(l.x) <= s.half.x and absf(l.y) <= s.half.z:
				best = t
				on = s
	if on == null or on.slope_axis == 0 or on.slide_boost <= 0.0 or p.y - best > STEP_UP:
		return Vector3.ZERO
	var diff := on.slope_at0 - on.slope_at1
	if absf(diff) < 1e-6:
		return Vector3.ZERO
	var local_dir := Vector2(signf(diff), 0.0) if on.slope_axis == 1 else Vector2(0.0, signf(diff))
	var w := _world_dir(on, local_dir)
	return Vector3(w.x, 0.0, w.y) * on.slide_boost


## push_out over the grid's solids near p: the same answer, bit for bit, as
## the solids it leaves out could never move the body. A push that carries
## the body past NEAR_MARGIN starts again over every solid.
static func push_out_near(
	grid: SolidGrid, p: Vector3, radius: float, height: float, ducks := false, over := -INF
) -> Vector3:
	grid.near(p.x, p.z, NEAR_MARGIN, radius, _near)
	var out := p
	for _i in ITERATIONS:
		var moved := false
		for i in _near:
			if grid.blocker[i] == 0:
				continue
			if grid.top[i] <= out.y + STEP_UP or grid.bottom[i] >= out.y + height:
				continue
			if ducks and grid.solids[i].kind.under > 0.0:
				continue
			if over > -INF and grid.top[i] <= over and grid.solids[i].kind.thickness <= 0.0:
				continue
			var fixed := _push_one(grid.solids[i], out, radius)
			if fixed != out:
				out = fixed
				moved = true
				if absf(out.x - p.x) > NEAR_MARGIN or absf(out.z - p.z) > NEAR_MARGIN:
					return push_out(grid.solids, p, radius, height, ducks, over)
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
## How far p stands from s's footprint on the ground plane; 0 inside.
static func gap(s: Solid, p: Vector3) -> float:
	var l := _local(s, p)
	if s.kind.shape == KindRecord.Shape.POLE:
		return maxf(0.0, l.length() - s.radius())
	var near := Vector2(clampf(l.x, -s.half.x, s.half.x), clampf(l.y, -s.half.z, s.half.z))
	return (l - near).length()


static func _local(s: Solid, p: Vector3) -> Vector2:
	var dx := p.x - s.center.x
	var dz := p.z - s.center.z
	var c := s.cos_yaw
	var n := s.sin_yaw
	return Vector2(dx * c - dz * n, dx * n + dz * c)


static func _world_dir(s: Solid, v: Vector2) -> Vector2:
	var c := s.cos_yaw
	var n := s.sin_yaw
	return Vector2(v.x * c + v.y * n, -v.x * n + v.y * c)
