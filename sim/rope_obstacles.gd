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
## Ground slabs: footprint centre, half size, yaw, and the top a rope rests on.
var ground_center := PackedVector2Array()
var ground_half := PackedVector2Array()
var ground_cos := PackedFloat64Array()
var ground_sin := PackedFloat64Array()
var ground_top := PackedFloat64Array()
var ground_extent := PackedVector2Array()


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
		o.cos_yaw.append(cos(s.yaw))
		o.sin_yaw.append(sin(s.yaw))
		o.top.append(s.top())
		o.bottom.append(s.bottom())
		if sh == Shape.POLE:
			o.reach.append(s.radius())
		elif sh == Shape.BAR:
			o.reach.append(s.half.x + s.radius())
		else:
			o.reach.append(Vector2(s.half.x, s.half.z).length())
		var c := absf(cos(s.yaw))
		var n := absf(sin(s.yaw))
		if sh == Shape.POLE:
			o.extent.append(Vector2(s.radius(), s.radius()))
		else:
			o.extent.append(_aabb(s, c, n))
	return o


func _add_ground(s: Solid) -> void:
	ground_center.append(Vector2(s.center.x, s.center.z))
	ground_half.append(Vector2(s.half.x, s.half.z))
	ground_cos.append(cos(s.yaw))
	ground_sin.append(sin(s.yaw))
	ground_top.append(s.top())
	ground_extent.append(_aabb(s, absf(cos(s.yaw)), absf(sin(s.yaw))))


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


func near_into(lo: Vector2, hi: Vector2, pad: float, out: PackedInt32Array) -> void:
	out.clear()
	for i in grip.size():
		var c := center[i]
		var e := extent[i]
		if (
			c.x + e.x + pad >= lo.x
			and c.x - e.x - pad <= hi.x
			and c.y + e.y + pad >= lo.y
			and c.y - e.y - pad <= hi.y
		):
			out.append(i)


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


## The highest top of the given ground slabs under p, or FLOOR.
func floor_at(slabs: PackedInt32Array, p: Vector2) -> float:
	var best := -INF
	for i in slabs:
		var t := ground_top[i]
		if t <= best:
			continue
		var d := p - ground_center[i]
		var c := ground_cos[i]
		var n := ground_sin[i]
		var h := ground_half[i]
		if absf(d.x * c - d.y * n) <= h.x and absf(d.x * n + d.y * c) <= h.y:
			best = t
	return best if best > -INF else FLOOR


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


## Filters character bodies to those near the rope's XZ box; returns own_dog's
## index in the filtered arrays (or -1).
static func filter_bodies(
	bodies: Array[Vector4],
	own_dog: int,
	lo: Vector2,
	hi: Vector2,
	pad: float,
	clear: float,
	bx: PackedFloat64Array,
	btop: PackedFloat64Array,
	bz: PackedFloat64Array,
	br: PackedFloat64Array
) -> int:
	bx.clear()
	btop.clear()
	bz.clear()
	br.clear()
	var own := -1
	for k in bodies.size():
		var b := bodies[k]
		var want := b.w + clear
		if (
			b.x + want < lo.x - pad
			or b.x - want > hi.x + pad
			or b.z + want < lo.y - pad
			or b.z - want > hi.y + pad
		):
			continue
		if k == own_dog:
			own = bx.size()
		bx.append(b.x)
		btop.append(b.y + clear)
		bz.append(b.z)
		br.append(want)
	return own


## Slip-only, non-contact push out of nearby upright character bodies. A
## body taller than LEG_ROOM_FROM above a point's floor (a person, not the
## dog) leaves the bottom FEET_GAP of it free: a leash on the pavement
## slides under a person's shoes instead of ringing their feet (PR 13
## playtest: slack after a fling cinched round the human's legs).
static func push_bodies(
	points: PackedVector3Array,
	lifted: PackedByteArray,
	floors: PackedFloat64Array,
	bx: PackedFloat64Array,
	btop: PackedFloat64Array,
	bz: PackedFloat64Array,
	br: PackedFloat64Array,
	own_dog: int
) -> void:
	var n := points.size()
	for k in bx.size():
		var cx := bx[k]
		var top_y := btop[k]
		var cz := bz[k]
		var want := br[k]
		var want2 := want * want
		var first := 2 if k == own_dog else 1
		for i in range(first, n - 1):
			var p := points[i]
			if p.y >= top_y:
				continue
			if (
				i < floors.size()
				and top_y - floors[i] > LEG_ROOM_FROM
				and p.y - floors[i] < FEET_GAP
			):
				continue
			var dx := p.x - cx
			if absf(dx) >= want:
				continue
			var dz := p.z - cz
			if absf(dz) >= want:
				continue
			var d2 := dx * dx + dz * dz
			if d2 < want2:
				var span := sqrt(d2)
				if top_y - p.y < want - span:
					points[i] = Vector3(p.x, top_y, p.z)
					lifted[i] = 1
				elif span > 1e-5:
					var sc := want / span
					points[i] = Vector3(cx + dx * sc, p.y, cz + dz * sc)
				else:
					points[i] = Vector3(cx + want, p.y, cz)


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
	for i in n - 1:
		var a := points[i]
		var b := points[i + 1]
		var e := Vector2(b.x - a.x, b.z - a.z)
		var span := e.length()
		if span < 1e-5:
			continue
		var norm := Vector2(-e.y, e.x) / span
		var la := last[i]
		var lb := last[i + 1]
		var pe := Vector2(lb.x - la.x, lb.z - la.z)
		var plen2 := pe.length_squared()
		for k in np:
			var c := pole_c[k]
			var min_d := pole_r[k]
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
