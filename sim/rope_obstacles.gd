class_name RopeObstacles
extends RefCounted
## The solids the rope touches, flattened once per layout from their
## registry records (docs/specs/rope.md, Obstacles): poles it wraps, boxes it
## snags on or slides past, bars it drapes over or hooks under, each with the
## height it stands to, and the ground slabs that give the rope its floor.
## Footprints are on the ground plane: Vector2(x, z).

enum Grip { POLE, SNAG, SLIP }
enum Shape { POLE, BOX, BAR }

## The floor where no ground slab lies.
const FLOOR := 0.0  # m
# A body this tall above a point's floor is a person, with feet a leash slides under.
const LEG_ROOM_FROM := 1.0  # m
const FEET_GAP := 0.25  # m above a point's floor a person's body leaves free
## Segment push caps, owned by RopeSim (its tuning).
const _CAP_K := RopeSim.PUSH_CAP_K
const _CAP_ADD := RopeSim.PUSH_CAP_ADD
## Cell edge of the grid the layout's obstacles are filed in: a leash's box
## touches four to nine.
const CELL := 4.0  # m
## Footprints are filed this much bigger, so rounding never leaves one out.
const FILED_PAD := 0.01  # m
const QUERY_WRAP := 1 << 30
## Meters of slack on push_pole_segments' quick reject, far beyond rounding.
const NEAR_SLACK := 0.001

var grip := PackedInt32Array()
var shape := PackedInt32Array()
var center := PackedVector2Array()
## Poles: the radius. Boxes: unused.
var radius := PackedFloat64Array()
## Boxes: half extents along local x and z. Poles: unused.
var half := PackedVector2Array()
var cos_yaw := PackedFloat64Array()
var sin_yaw := PackedFloat64Array()
## Radius of a circle round the whole footprint.
var reach := PackedFloat64Array()
## Half size of the footprint's axis-aligned bounding box, for the broadphase
## (a circle round a 20 m building would call it near the whole street).
var extent := PackedVector2Array()
var top := PackedFloat64Array()
var bottom := PackedFloat64Array()
## 1 where a leash whose dog ducks passes beneath (KindRecord.under).
var under := PackedByteArray()
## Ground slabs: footprint centre, half size, yaw, and the top a rope rests on.
var ground_center := PackedVector2Array()
var ground_half := PackedVector2Array()
var ground_cos := PackedFloat64Array()
var ground_sin := PackedFloat64Array()
var ground_top := PackedFloat64Array()
## What a point must be above to rest on the slab: a deck has room under it.
var ground_over := PackedFloat64Array()
var sea: SwimSea  # a leash floats on it, where there is one
var ground_extent := PackedVector2Array()

## The layout's obstacles by where they stand; a post added later is past
## `_filed` and is always looked at.
var _cells: Dictionary[Vector2i, PackedInt32Array] = {}
var _filed := 0
## The query that last marked each, so one in two cells is listed once.
var _mark := PackedInt32Array()
var _query := 0


static func from_solids(solids: Array[Solid]) -> RopeObstacles:
	var o := RopeObstacles.new()
	for s in solids:
		if s.kind.shape == KindRecord.Shape.GROUND:
			o._add_ground(s)
			continue
		var g := -1
		var sh := -1
		if s.kind.shape == KindRecord.Shape.POLE and s.kind.rope == KindRecord.Rope.WRAP:
			g = Grip.POLE
			sh = Shape.POLE
		elif s.kind.shape == KindRecord.Shape.BOX and s.kind.rope == KindRecord.Rope.SNAG:
			g = Grip.SNAG
			sh = Shape.BOX
		elif s.kind.shape == KindRecord.Shape.BOX and s.kind.rope == KindRecord.Rope.SLIP:
			g = Grip.SLIP
			sh = Shape.BOX
		elif s.kind.shape == KindRecord.Shape.BAR and s.kind.rope != KindRecord.Rope.NONE:
			sh = Shape.BAR
			if s.kind.rope == KindRecord.Rope.WRAP:
				g = Grip.POLE
			elif s.kind.rope == KindRecord.Rope.SNAG:
				g = Grip.SNAG
			else:
				g = Grip.SLIP
		if g < 0:
			continue
		o.grip.append(g)
		o.shape.append(sh)
		o.center.append(Vector2(s.center.x, s.center.z))
		o.radius.append(s.radius())
		o.half.append(Vector2(s.half.x, s.half.z))
		o.cos_yaw.append(s.cos_yaw)
		o.sin_yaw.append(s.sin_yaw)
		o.top.append(s.top())
		o.bottom.append(s.bottom())
		o.under.append(1 if s.kind.under > 0.0 else 0)
		if sh == Shape.POLE:
			o.reach.append(s.radius())
		elif sh == Shape.BAR:
			o.reach.append(s.half.x + s.radius())
		else:
			o.reach.append(Vector2(s.half.x, s.half.z).length())
		var c := absf(s.cos_yaw)
		var n := absf(s.sin_yaw)
		if sh == Shape.POLE:
			o.extent.append(Vector2(s.radius(), s.radius()))
		else:
			o.extent.append(_aabb(s, c, n))
	o._file()
	return o


func _file() -> void:
	_filed = grip.size()
	_mark.resize(_filed)
	_mark.fill(0)
	for i in _filed:
		var e := extent[i] + Vector2(FILED_PAD, FILED_PAD)
		var from := center[i] - e
		var to := center[i] + e
		for cx in range(floori(from.x / CELL), floori(to.x / CELL) + 1):
			for cz in range(floori(from.y / CELL), floori(to.y / CELL) + 1):
				var key := Vector2i(cx, cz)
				if not _cells.has(key):
					_cells[key] = PackedInt32Array()
				_cells[key].append(i)


## A pole no layout knows of, a boss's leg (GullSim): returns its index.
## Obstacles are never removed, or the ropes' touches would point at the
## wrong one; clear_post takes it out of every rope's reach.
func add_post(at: Vector3, r: float, height: float) -> int:
	grip.append(Grip.POLE)
	shape.append(Shape.POLE)
	center.append(Vector2(at.x, at.z))
	radius.append(r)
	half.append(Vector2.ZERO)
	cos_yaw.append(1.0)
	sin_yaw.append(0.0)
	reach.append(r)
	extent.append(Vector2(r, r))
	top.append(at.y + height)
	bottom.append(at.y)
	under.append(0)
	return size() - 1


func clear_post(i: int) -> void:
	center[i] = Vector2(INF, INF)


func _add_ground(s: Solid) -> void:
	ground_center.append(Vector2(s.center.x, s.center.z))
	ground_half.append(Vector2(s.half.x, s.half.z))
	ground_cos.append(s.cos_yaw)
	ground_sin.append(s.sin_yaw)
	ground_top.append(s.top())
	ground_over.append(s.bottom() if s.kind.id == "deck" else -INF)
	ground_extent.append(_aabb(s, absf(s.cos_yaw), absf(s.sin_yaw)))


static func _aabb(s: Solid, c: float, n: float) -> Vector2:
	return Vector2(c * s.half.x + n * s.half.z, n * s.half.x + c * s.half.z)


func size() -> int:
	return grip.size()


func is_pole(i: int) -> bool:
	return shape[i] == Shape.POLE


func is_bar(i: int) -> bool:
	return shape[i] == Shape.BAR


## Indices of the obstacles whose footprint comes within pad of the box lo-hi.
func near(lo: Vector2, hi: Vector2, pad: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	near_into(lo, hi, pad, out)
	return out


## In ascending order, and exactly what looking at every obstacle would give:
## the grid only leaves out what the test itself would.
func near_into(lo: Vector2, hi: Vector2, pad: float, out: PackedInt32Array) -> void:
	out.clear()
	var x0 := floori((lo.x - pad) / CELL)
	var x1 := floori((hi.x + pad) / CELL)
	var z0 := floori((lo.y - pad) / CELL)
	var z1 := floori((hi.y + pad) / CELL)
	if (x1 - x0 + 1) * (z1 - z0 + 1) > _filed:
		for i in _filed:
			if _within(i, lo, hi, pad):
				out.append(i)
	else:
		_query += 1
		if _query >= QUERY_WRAP:
			_mark.fill(0)  # it holds 32 bits
			_query = 1
		for cx in range(x0, x1 + 1):
			for cz in range(z0, z1 + 1):
				var key := Vector2i(cx, cz)
				if not _cells.has(key):
					continue
				for i in _cells[key]:
					if _mark[i] == _query:
						continue
					_mark[i] = _query
					if _within(i, lo, hi, pad):
						out.append(i)
		out.sort()
	for i in range(_filed, grip.size()):
		if _within(i, lo, hi, pad):
			out.append(i)


func _within(i: int, lo: Vector2, hi: Vector2, pad: float) -> bool:
	var c := center[i]
	var e := extent[i]
	return (
		c.x + e.x + pad >= lo.x
		and c.x - e.x - pad <= hi.x
		and c.y + e.y + pad >= lo.y
		and c.y - e.y - pad <= hi.y
	)


## near_into without what a leash that ducks passes beneath.
func drop_under(ids: PackedInt32Array) -> void:
	for k in range(ids.size() - 1, -1, -1):
		if under[ids[k]] == 1:
			ids.remove_at(k)


## Indices of the ground slabs whose footprint comes within pad of lo-hi.
func near_ground(lo: Vector2, hi: Vector2, pad: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	near_ground_into(lo, hi, pad, out)
	return out


func near_ground_into(lo: Vector2, hi: Vector2, pad: float, out: PackedInt32Array) -> void:
	out.clear()
	for i in ground_top.size():
		var c := ground_center[i]
		var e := ground_extent[i]
		if (
			c.x + e.x + pad >= lo.x
			and c.x - e.x - pad <= hi.x
			and c.y + e.y + pad >= lo.y
			and c.y - e.y - pad <= hi.y
		):
			out.append(i)


## The highest top of the given ground slabs under p at height y, or FLOOR.
func floor_at(slabs: PackedInt32Array, p: Vector2, y: float) -> float:
	var best := -INF
	for i in slabs:
		var t := ground_top[i]
		if t <= best or y < ground_over[i]:
			continue
		var d := p - ground_center[i]
		var c := ground_cos[i]
		var n := ground_sin[i]
		var h := ground_half[i]
		if absf(d.x * c - d.y * n) <= h.x and absf(d.x * n + d.y * c) <= h.y:
			best = t
	return best if best > -INF else FLOOR


## floor_at under each interior point, plus clear, into out (its size kept).
func floors_into(
	slabs: PackedInt32Array, points: PackedVector3Array, clear: float, out: PackedFloat64Array
) -> void:
	for i in range(1, points.size() - 1):
		var p := points[i]
		out[i] = floor_at(slabs, Vector2(p.x, p.z), p.y) + clear
	if sea != null:
		sea.lift_floors(points, clear, out)


## Distance from p to the obstacle's surface on XZ; negative inside it.
func distance(i: int, p: Vector2) -> float:
	if shape[i] == Shape.POLE:
		return p.distance_to(center[i]) - radius[i]
	var l := _local(i, p)
	if shape[i] == Shape.BAR:
		var cx := clampf(l.x, -half[i].x, half[i].x)
		return Vector2(l.x - cx, l.y).length() - radius[i]
	var h := half[i]
	var q := Vector2(absf(l.x) - h.x, absf(l.y) - h.y)
	var outside := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length()
	return outside + minf(maxf(q.x, q.y), 0.0)


## Distance from the segment a-b to the obstacle's surface on XZ (0 when cut).
func segment_distance(i: int, a: Vector2, b: Vector2) -> float:
	if shape[i] == Shape.POLE:
		var on := Geometry2D.get_closest_point_to_segment(center[i], a, b)
		return maxf(on.distance_to(center[i]) - radius[i], 0.0)
	var la := _local(i, a)
	var lb := _local(i, b)
	if shape[i] == Shape.BAR:
		var ea := Vector2(-half[i].x, 0.0)
		var eb := Vector2(half[i].x, 0.0)
		if Geometry2D.segment_intersects_segment(la, lb, ea, eb) != null:
			return 0.0
		var best_bar := minf(
			la.distance_to(Geometry2D.get_closest_point_to_segment(la, ea, eb)),
			lb.distance_to(Geometry2D.get_closest_point_to_segment(lb, ea, eb))
		)
		best_bar = minf(
			best_bar, ea.distance_to(Geometry2D.get_closest_point_to_segment(ea, la, lb))
		)
		best_bar = minf(
			best_bar, eb.distance_to(Geometry2D.get_closest_point_to_segment(eb, la, lb))
		)
		return maxf(best_bar - radius[i], 0.0)
	var h := half[i]
	var corners: Array[Vector2] = [h, Vector2(-h.x, h.y), -h, Vector2(h.x, -h.y)]
	for k in 4:
		if Geometry2D.segment_intersects_segment(la, lb, corners[k], corners[(k + 1) % 4]) != null:
			return 0.0
	var best := minf(maxf(distance(i, a), 0.0), maxf(distance(i, b), 0.0))
	for c in corners:
		best = minf(best, c.distance_to(Geometry2D.get_closest_point_to_segment(c, la, lb)))
	return best


## 3D point pushed out of horizontal bar i (a lying capsule along local x) to
## radius + clear, or p unchanged if already clear.
func push_bar_point(i: int, p: Vector3, clear: float) -> Vector3:
	var bar_y := (top[i] + bottom[i]) * 0.5
	var want := radius[i] + clear
	var dy := p.y - bar_y
	if absf(dy) >= want:
		return p
	var l := _local(i, Vector2(p.x, p.z))
	var hl := half[i].x
	if absf(l.x) >= hl + want or absf(l.y) >= want:
		return p
	var clx := clampf(l.x, -hl, hl)
	var dx := l.x - clx
	var d2 := dx * dx + dy * dy + l.y * l.y
	if d2 >= want * want:
		return p
	var span := sqrt(d2)
	var nlx := clx
	var ndy := want
	var nlz := 0.0
	if span > 1e-5:
		var sc := want / span
		nlx = clx + dx * sc
		ndy = dy * sc
		nlz = l.y * sc
	var w := _world(i, Vector2(nlx, nlz))
	return Vector3(w.x, bar_y + ndy, w.y)


## Applies pole segment side-memory pushes across all segments and near poles.
func push_pole_segments(
	points: PackedVector3Array,
	last: PackedVector3Array,
	touch: PackedInt32Array,
	pole_ids: PackedInt32Array,
	pole_c: PackedVector2Array,
	pole_r: PackedFloat64Array,
	pole_top: PackedFloat64Array,
	lock: bool
) -> void:
	var n := points.size()
	var np := pole_ids.size()
	var b := points[0]
	for i in n - 1:
		var a := b
		b = points[i + 1]
		var e := Vector2(b.x - a.x, b.z - a.z)
		# At least the segment's length, without its square root.
		var span_max := absf(e.x) + absf(e.y)
		for k in np:
			var c := pole_c[k]
			var min_d := pole_r[k]
			# Past this on either axis the pole's axis lies beyond the
			# segment's ends or farther from it than min_d + span, which
			# the tests below skip anyway (NEAR_SLACK covers rounding).
			var limit := min_d + 2.0 * span_max + NEAR_SLACK
			if absf(c.x - a.x) > limit or absf(c.y - a.z) > limit:
				continue
			var span := e.length()
			if span < 1e-5:
				continue
			var norm := Vector2(-e.y, e.x) / span
			var rel := Vector2(c.x - a.x, c.y - a.z)
			var t := rel.dot(e) / (span * span)
			if t <= 0.0 or t >= 1.0:
				continue
			if lerpf(a.y, b.y, t) >= pole_top[k]:
				continue
			var s := rel.dot(norm)
			if absf(s) > min_d + span:
				continue
			var side := signf(s) if s != 0.0 else 1.0
			var la := last[i]
			var lb := last[i + 1]
			var pe := Vector2(lb.x - la.x, lb.z - la.z)
			var plen2 := pe.length_squared()
			if lock and plen2 > 1e-10:
				var prel := Vector2(c.x - la.x, c.y - la.z)
				var pt := prel.dot(pe) / plen2
				var ps := pe.cross(prel) / sqrt(plen2)
				if (
					pt > -0.25
					and pt < 1.25
					and absf(ps) > 1e-4
					and lerpf(la.y, lb.y, clampf(pt, 0.0, 1.0)) < pole_top[k]
				):
					side = signf(ps)
			if s * side >= min_d:
				continue
			var delta := s - side * min_d
			var wa := 0.0 if i == 0 else 1.0 - t
			var wb := 0.0 if i + 1 == n - 1 else t
			var den := wa * (1.0 - t) + wb * t
			if den < 0.05:
				continue
			var push := signf(delta) * minf(absf(delta / den), _CAP_K * absf(delta) + _CAP_ADD)
			var move := Vector3(norm.x, 0.0, norm.y) * push
			if wa > 0.0:
				a = _outside_pole(a + move * wa, c, min_d, pole_top[k])
				points[i] = a
				touch[i] = pole_ids[k]
			if wb > 0.0:
				b = _outside_pole(b + move * wb, c, min_d, pole_top[k])
				points[i + 1] = b
				touch[i + 1] = pole_ids[k]


## p moved out to `r` from a pole's axis at c when it lies inside it below
## its top: a short segment's side push can shove an end into the pole it
## keeps the segment off (found by the soak, docs/specs/soak.md).
static func _outside_pole(p: Vector3, c: Vector2, r: float, top_y: float) -> Vector3:
	if p.y >= top_y:
		return p
	var d := Vector2(p.x - c.x, p.z - c.y)
	var span := d.length()
	if span >= r:
		return p
	var out := c + (d / span if span > 1e-5 else Vector2.RIGHT) * r
	return Vector3(out.x, p.y, out.y)


## Applies bar segment side-memory pushes across all segments and near bars.
func push_bar_segments(
	points: PackedVector3Array,
	last: PackedVector3Array,
	touch: PackedInt32Array,
	lifted: PackedByteArray,
	grounded: PackedByteArray,
	floor_y: PackedFloat64Array,
	bar_ids: PackedInt32Array,
	clear: float,
	lock: bool
) -> void:
	var n := points.size()
	for i in n - 1:
		var a := points[i]
		var b := points[i + 1]
		var la := last[i]
		var lb := last[i + 1]
		for k in bar_ids.size():
			var id := bar_ids[k]
			var r := bar_segment_push(id, a, b, la, lb, clear, lock, i == 0, i + 1 == n - 1)
			if r.w == 0.0:
				continue
			var move := Vector3(r.x, r.y, r.z)
			if i > 0:
				a += move * (1.0 - r.w)
				if a.y <= floor_y[i]:
					a.y = floor_y[i]
					grounded[i] = 1
					lifted[i] = 1
				elif r.y > 0.0:
					lifted[i] = 1
				points[i] = a
				touch[i] = id
			if i + 1 < n - 1:
				b += move * r.w
				if b.y <= floor_y[i + 1]:
					b.y = floor_y[i + 1]
					grounded[i + 1] = 1
					lifted[i + 1] = 1
				elif r.y > 0.0:
					lifted[i + 1] = 1
				points[i + 1] = b
				touch[i + 1] = id


## Side-memory segment push in the 2D cross-section plane (local z, dy) of bar i.
## Returns Vector4(move.x, move.y, move.z, t), or Vector4.ZERO when clear.
func bar_segment_push(
	i: int,
	a: Vector3,
	b: Vector3,
	la: Vector3,
	lb: Vector3,
	clear: float,
	lock: bool,
	wa_zero: bool,
	wb_zero: bool
) -> Vector4:
	var bar_y := (top[i] + bottom[i]) * 0.5
	var min_d := radius[i] + clear
	var hl := half[i].x
	var l_a := _local(i, Vector2(a.x, a.z))
	var l_b := _local(i, Vector2(b.x, b.z))
	var u := Vector2(l_a.y, a.y - bar_y)
	var v := Vector2(l_b.y, b.y - bar_y)
	var e := v - u
	var span := e.length()
	if span < 1e-5:
		return Vector4.ZERO
	var t := (-u).dot(e) / (span * span)
	if t <= 0.0 or t >= 1.0 or absf(lerpf(l_a.x, l_b.x, t)) > hl:
		return Vector4.ZERO
	var n := Vector2(-e.y, e.x) / span
	var s := (-u).dot(n)
	if absf(s) > min_d + span:
		return Vector4.ZERO
	var side := signf(s) if s != 0.0 else 1.0
	if lock:
		var pl_a := _local(i, Vector2(la.x, la.z))
		var pl_b := _local(i, Vector2(lb.x, lb.z))
		var pu := Vector2(pl_a.y, la.y - bar_y)
		var pv := Vector2(pl_b.y, lb.y - bar_y)
		var pe := pv - pu
		var plen2 := pe.length_squared()
		if plen2 > 1e-10:
			var pt := (-pu).dot(pe) / plen2
			var px := lerpf(pl_a.x, pl_b.x, clampf(pt, 0.0, 1.0))
			var ps := pe.cross(-pu) / sqrt(plen2)
			if pt > -0.25 and pt < 1.25 and absf(px) <= hl and absf(ps) > 1e-4:
				side = signf(ps)
	if s * side >= min_d:
		return Vector4.ZERO
	var delta := s - side * min_d
	var wa := 0.0 if wa_zero else 1.0 - t
	var wb := 0.0 if wb_zero else t
	var den := wa * (1.0 - t) + wb * t
	if den < 0.05:
		return Vector4.ZERO
	var push := signf(delta) * minf(absf(delta / den), _CAP_K * absf(delta) + _CAP_ADD)
	var nz := n.x * push
	var ny := n.y * push
	return Vector4(sin_yaw[i] * nz, ny, cos_yaw[i] * nz, t)


## p moved out to `clear` beyond the obstacle's surface, or p if it is clear.
func push_out(i: int, p: Vector2, clear: float) -> Vector2:
	if shape[i] == Shape.POLE:
		var d := p - center[i]
		var want := radius[i] + clear
		var span := d.length()
		if span >= want:
			return p
		return center[i] + (d / span if span > 1e-5 else Vector2.RIGHT) * want
	var l := _local(i, p)
	var h := half[i] + Vector2(clear, clear)
	if absf(l.x) >= h.x or absf(l.y) >= h.y:
		return p
	var fixed := l
	if h.x - absf(l.x) < h.y - absf(l.y):
		fixed.x = h.x if l.x >= 0.0 else -h.x
	else:
		fixed.y = h.y if l.y >= 0.0 else -h.y
	return _world(i, fixed)


## p in the obstacle's frame: x along its yawed x axis, y along local z
## (Collide's convention, so the rope and the bodies agree on every box).
func _local(i: int, p: Vector2) -> Vector2:
	var d := p - center[i]
	return Vector2(d.x * cos_yaw[i] - d.y * sin_yaw[i], d.x * sin_yaw[i] + d.y * cos_yaw[i])


func _world(i: int, l: Vector2) -> Vector2:
	var c := cos_yaw[i]
	var s := sin_yaw[i]
	return center[i] + Vector2(l.x * c + l.y * s, -l.x * s + l.y * c)
