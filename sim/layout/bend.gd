class_name Bend
extends RefCounted
## Streets that bend (docs/specs/gracia.md, Bends): how far a barri's blocks
## and the streets between them stand off to the side, by z. Straight between
## its points and nothing past them, so a row of houses turns a little at a
## time, each house of it straight. A layout is written as if its streets were
## straight; this carries it to where it is.

const EASE := 2.4  # m each way that a turn is rounded over
const EASE_STEPS := 12

## x: z in the layout, rising; y: m to the side (+x).
var points := PackedVector2Array()


## m to the side at `z`.
func at(z: float) -> float:
	for i in range(1, points.size()):
		if z < points[i].x:
			var a := points[i - 1]
			if z <= a.x:
				return a.y if i > 1 else 0.0
			return lerpf(a.y, points[i].y, (z - a.x) / (points[i].x - a.x))
	return 0.0


## The same with its turns rounded off, for what is laid in the street: a gutter
## goes round a bend, where a house front has a corner.
func eased(z: float) -> float:
	var sum := 0.0
	for k in EASE_STEPS:
		sum += at(z + EASE * (2.0 * (k + 0.5) / EASE_STEPS - 1.0))
	return sum / EASE_STEPS


## m to the side for each m along, there: which way a wall at `z` turns.
func slope(z: float) -> float:
	for i in range(1, points.size()):
		var a := points[i - 1]
		if z >= a.x and z < points[i].x:
			return (points[i].y - a.y) / (points[i].x - a.x)
	return 0.0


func carry(p: Vector3) -> Vector3:
	return Vector3(p.x + at(p.z), p.y, p.z)


## Whether anything between `z0` and `z1` is off to the side.
func touches(z0: float, z1: float) -> bool:
	return points.size() > 1 and z1 > points[0].x and z0 < points[-1].x


## `z0`, `z1` and every turn between them.
func breaks(z0: float, z1: float) -> PackedFloat64Array:
	var out := PackedFloat64Array([z0])
	for p in points:
		if p.x > z0 + 0.01 and p.x < z1 - 0.01:
			out.append(p.x)
	out.append(z1)
	return out


## The furthest it goes to either side.
func most() -> float:
	var far := 0.0
	for p in points:
		far = maxf(far, absf(p.y))
	return far


static func from_list(list: Array[Dictionary], ctx: String, r: DataReader) -> Bend:
	var out := Bend.new()
	for d in list:
		var p := Vector2(r.num(d, "z", ctx), r.num(d, "by", ctx))
		if not out.points.is_empty() and p.x <= out.points[-1].x:
			r.fail(ctx, "a bend's points go south, z rising")
		out.points.append(p)
	if out.points.size() < 2 or out.points[0].y != 0.0 or out.points[-1].y != 0.0:
		r.fail(ctx, "a bend starts and ends in line (by 0)")
	return out
