class_name Bend
extends RefCounted
## How far a block's walls, or the edges of a street's paving, stand off from
## where the layout has them, because the street there bends (docs/specs/
## layout.md, bend). A layout is written as if its streets were straight; this
## carries it to where it is. Each side has a line of its own, straight between
## its turns, and what lies between two sides goes in proportion: a block may
## bend with the lane behind it and stand straight on its square.

const EASE := 2.4  # m each way that a turn is rounded over
const EASE_STEPS := 12
const STEP := 0.001  # m, just before a step

## Where it would lie if nothing bent (x and z).
var rect := Rect2()
## The sides' lines, empty where straight. x: how far along, rising (z for the
## sides to the west and east, x for those to the north and south); y: m off
## toward +x, or toward +z.
var west := PackedVector2Array()
var east := PackedVector2Array()
var north := PackedVector2Array()
var south := PackedVector2Array()
## The middle's own, of a street: its gutter runs on where a block beside it ends.
var middle := PackedVector2Array()


## m off at `t` along a side.
static func at(line: PackedVector2Array, t: float) -> float:
	for i in range(1, line.size()):
		if t < line[i].x:
			var a := line[i - 1]
			if t <= a.x:
				return a.y if i > 1 else 0.0
			return lerpf(a.y, line[i].y, (t - a.x) / (line[i].x - a.x))
	return 0.0


## The same with its turns rounded off, for what is laid in the street: a gutter
## goes round a bend, where a house front has a corner. Not over a step (`only`),
## where a block ends: each side of that is its own.
static func eased(line: PackedVector2Array, t: float) -> float:
	if line.is_empty():
		return 0.0
	var lo := -INF
	var hi := INF
	for i in range(1, line.size()):
		if line[i].x == line[i - 1].x:
			if line[i].x <= t:
				lo = line[i].x
			elif hi == INF:
				hi = line[i].x - STEP
	var sum := 0.0
	for k in EASE_STEPS:
		var by := t + EASE * (2.0 * (k + 0.5) / EASE_STEPS - 1.0)
		sum += at(line, clampf(by, lo, hi))
	return sum / EASE_STEPS


## `line` along the stretches in `beside` (from and to along it) and nothing between
## them, with a step at each end that is off.
static func only(line: PackedVector2Array, beside: Array[Vector2]) -> PackedVector2Array:
	var out := PackedVector2Array()
	var spans: Array[Vector2] = beside.duplicate()
	spans.sort()
	for span in spans:
		if not touches(line, span.x, span.y):
			continue
		var ends := breaks(line, PackedVector2Array(), span.x, span.y)
		out.append(Vector2(span.x, 0.0))
		for i in ends.size():
			var t := ends[i] - (STEP if i == ends.size() - 1 else 0.0)
			out.append(Vector2(ends[i], at(line, t)))
		out.append(Vector2(span.y, 0.0))
	return out


## m off for each m along, there.
static func slope(line: PackedVector2Array, t: float) -> float:
	for i in range(1, line.size()):
		var a := line[i - 1]
		if t >= a.x and t < line[i].x:
			return (line[i].y - a.y) / (line[i].x - a.x)
	return 0.0


## Whether anything between `t0` and `t1` along it is off.
static func touches(line: PackedVector2Array, t0: float, t1: float) -> bool:
	return line.size() > 1 and t1 > line[0].x and t0 < line[-1].x


## `t0`, `t1` and every turn of either line between them, rising.
static func breaks(
	line: PackedVector2Array, other: PackedVector2Array, t0: float, t1: float
) -> PackedFloat64Array:
	var found := PackedFloat64Array()
	for p in line + other:
		if p.x > t0 + 0.01 and p.x < t1 - 0.01:
			found.append(p.x)
	found.sort()
	var out := PackedFloat64Array([t0])
	for t in found:
		if t > out[-1] + 0.01:
			out.append(t)
	out.append(t1)
	return out


static func furthest(line: PackedVector2Array) -> float:
	var far := 0.0
	for p in line:
		far = maxf(far, absf(p.y))
	return far


## The turns along z, or along x, between `t0` and `t1`.
func turns(row_x: bool, t0: float, t1: float) -> PackedFloat64Array:
	return breaks(north, south, t0, t1) if row_x else breaks(west, east, t0, t1)


## m off at `x` and `z`: toward +x, and toward +z.
func off(x: float, z: float) -> Vector2:
	var u := clampf((x - rect.position.x) / rect.size.x, 0.0, 1.0)
	var v := clampf((z - rect.position.y) / rect.size.y, 0.0, 1.0)
	return Vector2(
		across(at(west, z), at(middle, z), at(east, z), u) if not along_x() else 0.0,
		across(at(north, x), at(middle, x), at(south, x), v) if not flat_ends() else 0.0
	)


## m off at the share `u` of the way from the one side, `low` off, to the other.
func across(low: float, mid: float, high: float, u: float) -> float:
	if middle.is_empty():
		return lerpf(low, high, u)
	return lerpf(low, mid, u * 2.0) if u < 0.5 else lerpf(mid, high, u * 2.0 - 1.0)


func carry(p: Vector3) -> Vector3:
	var by := off(p.x, p.z)
	return Vector3(p.x + by.x, p.y, p.z + by.y)


## Which way a wall turns at `x` and `z`: x, m to +x for each m of z, for one
## that runs along z; y, m to +z for each m of x, for one that runs along x.
func slant(x: float, z: float) -> Vector2:
	var u := clampf((x - rect.position.x) / rect.size.x, 0.0, 1.0)
	var v := clampf((z - rect.position.y) / rect.size.y, 0.0, 1.0)
	return Vector2(
		lerpf(slope(west, z), slope(east, z), u), lerpf(slope(north, x), slope(south, x), v)
	)


## Whether it is a street's that runs along x.
func along_x() -> bool:
	return west.is_empty() and east.is_empty()


## Whether nothing of it goes off toward z.
func flat_ends() -> bool:
	return north.is_empty() and south.is_empty()


## The furthest it goes toward x and toward z, either way.
func most() -> Vector2:
	return Vector2(maxf(furthest(west), furthest(east)), maxf(furthest(north), furthest(south)))


## The line of a street's `bend`, and whether it can be one.
static func checked(line: PackedVector2Array, ctx: String, r: DataReader) -> PackedVector2Array:
	for i in range(1, line.size()):
		if line[i].x <= line[i - 1].x:
			r.fail(ctx, "a bend's points rise along the street")
	if line.size() < 2 or line[0].y != 0.0 or line[-1].y != 0.0:
		r.fail(ctx, "a bend starts and ends in line (0)")
	return line


## Two lines along one side, one after the other.
static func joined(a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array:
	if a.is_empty() or b.is_empty():
		return a + b
	return a + b if a[0].x < b[0].x else b + a
