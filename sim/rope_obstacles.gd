class_name RopeObstacles
extends RefCounted
## The solids the rope touches, flattened once per layout from their
## registry records (docs/specs/rope.md, Obstacles): poles it wraps, boxes it
## snags on or slides past, each with the height it stands to, and the
## ground slabs that give the rope its floor (Height). Bars wait for 15b.
## Footprints are on the ground plane: Vector2(x, z).

enum Grip { POLE, SNAG, SLIP }

## The floor where no ground slab lies.
const FLOOR := 0.0  # m

var grip := PackedInt32Array()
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
		if s.kind.shape == KindRecord.Shape.POLE and s.kind.rope == KindRecord.Rope.WRAP:
			g = Grip.POLE
		elif s.kind.shape == KindRecord.Shape.BOX and s.kind.rope == KindRecord.Rope.SNAG:
			g = Grip.SNAG
		elif s.kind.shape == KindRecord.Shape.BOX and s.kind.rope == KindRecord.Rope.SLIP:
			g = Grip.SLIP
		if g < 0:
			continue
		o.grip.append(g)
		o.center.append(Vector2(s.center.x, s.center.z))
		o.radius.append(s.radius())
		o.half.append(Vector2(s.half.x, s.half.z))
		o.cos_yaw.append(cos(s.yaw))
		o.sin_yaw.append(sin(s.yaw))
		o.top.append(s.top())
		o.bottom.append(s.bottom())
		o.reach.append(s.radius() if g == Grip.POLE else Vector2(s.half.x, s.half.z).length())
		var c := absf(cos(s.yaw))
		var n := absf(sin(s.yaw))
		if g == Grip.POLE:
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
	return grip[i] == Grip.POLE


## Indices of the obstacles whose footprint comes within pad of the box lo-hi.
func near(lo: Vector2, hi: Vector2, pad: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in grip.size():
		var c := center[i]
		var e := extent[i] + Vector2(pad, pad)
		if c.x + e.x >= lo.x and c.x - e.x <= hi.x and c.y + e.y >= lo.y and c.y - e.y <= hi.y:
			out.append(i)
	return out


## Indices of the ground slabs whose footprint comes within pad of lo-hi.
func near_ground(lo: Vector2, hi: Vector2, pad: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in ground_top.size():
		var c := ground_center[i]
		var e := ground_extent[i] + Vector2(pad, pad)
		if c.x + e.x >= lo.x and c.x - e.x <= hi.x and c.y + e.y >= lo.y and c.y - e.y <= hi.y:
			out.append(i)
	return out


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


## Distance from p to the obstacle's surface; negative inside it.
func distance(i: int, p: Vector2) -> float:
	if grip[i] == Grip.POLE:
		return p.distance_to(center[i]) - radius[i]
	var l := _local(i, p)
	var h := half[i]
	var q := Vector2(absf(l.x) - h.x, absf(l.y) - h.y)
	var outside := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length()
	return outside + minf(maxf(q.x, q.y), 0.0)


## Distance from the segment a-b to the obstacle's surface (0 when it cuts it).
func segment_distance(i: int, a: Vector2, b: Vector2) -> float:
	if grip[i] == Grip.POLE:
		var on := Geometry2D.get_closest_point_to_segment(center[i], a, b)
		return maxf(on.distance_to(center[i]) - radius[i], 0.0)
	var la := _local(i, a)
	var lb := _local(i, b)
	var h := half[i]
	var corners: Array[Vector2] = [h, Vector2(-h.x, h.y), -h, Vector2(h.x, -h.y)]
	for k in 4:
		if Geometry2D.segment_intersects_segment(la, lb, corners[k], corners[(k + 1) % 4]) != null:
			return 0.0
	var best := minf(maxf(distance(i, a), 0.0), maxf(distance(i, b), 0.0))
	for c in corners:
		best = minf(best, c.distance_to(Geometry2D.get_closest_point_to_segment(c, la, lb)))
	return best


## p moved out to `clear` beyond the obstacle's surface, or p if it is clear.
func push_out(i: int, p: Vector2, clear: float) -> Vector2:
	if grip[i] == Grip.POLE:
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
