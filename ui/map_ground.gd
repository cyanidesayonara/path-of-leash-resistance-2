class_name MapGround
extends RefCounted
## What lies under the metro map's lines, as on a transport map: the sea at
## the bottom, the coast going up to the right, the two rivers and the hills.
## Points are the stations' own (data/network.json): 0 to 1 inside the margin.

const SEA := Color("#c9dfe6")
const SHORE := Color("#fffdf6")
const RIVER := Color("#bcd8e2")
const HILL := Color("#dde5c4")
const STEPS := 8  # to a stretch between two points
const COAST: Array[Vector2] = [
	Vector2(-0.10, 1.12),
	Vector2(0.03, 1.01),
	Vector2(0.10, 0.91),
	Vector2(0.155, 0.80),
	Vector2(0.185, 0.90),
	Vector2(0.27, 0.94),
	Vector2(0.38, 0.87),
	Vector2(0.52, 0.85),
	Vector2(0.64, 0.86),
	Vector2(0.72, 0.89),
	Vector2(0.77, 0.83),
	Vector2(0.85, 0.72),
	Vector2(0.92, 0.57),
	Vector2(0.98, 0.40),
	Vector2(1.04, 0.22),
	Vector2(1.12, 0.05),
]
const LLOBREGAT: Array[Vector2] = [
	Vector2(-0.10, 0.44),
	Vector2(0.02, 0.45),
	Vector2(0.13, 0.55),
	Vector2(0.17, 0.68),
	Vector2(0.19, 0.93),
]
const BESOS: Array[Vector2] = [
	Vector2(0.81, -0.12),
	Vector2(0.835, 0.10),
	Vector2(0.835, 0.30),
	Vector2(0.86, 0.46),
	Vector2(0.835, 0.56),
	Vector2(0.885, 0.67),
]
const HILLS: Array[Array] = [
	[
		Vector2(-0.10, -0.12),
		Vector2(0.36, -0.12),
		Vector2(0.33, 0.12),
		Vector2(0.21, 0.24),
		Vector2(0.10, 0.36),
		Vector2(-0.10, 0.34),
	],
	[Vector2(0.20, 0.80), Vector2(0.25, 0.73), Vector2(0.31, 0.80), Vector2(0.27, 0.89)],
	[Vector2(0.92, -0.12), Vector2(0.93, 0.08), Vector2(1.0, 0.16), Vector2(1.12, -0.12)],
]


static func draw(on: Control, size: Vector2, pad: Vector2) -> void:
	var sheet := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0, size.y)])
	for hill: Array in HILLS:
		var pts: Array[Vector2] = []
		pts.assign(hill)
		_fill(on, _placed(smooth(pts, true), size, pad), sheet, HILL)
	for river: Array[Vector2] in [LLOBREGAT, BESOS]:
		_line(on, _placed(smooth(river), size, pad), sheet, RIVER, 7.0)
	var coast := _placed(smooth(COAST), size, pad)
	var sea := coast.duplicate()
	sea.append(Vector2(size.x * 1.2, size.y * 1.2))
	sea.append(Vector2(-size.x * 0.2, size.y * 1.2))
	_fill(on, sea, sheet, SEA)
	_line(on, coast, sheet, SHORE, 4.0)


## Whether a station's point is on dry land.
static func is_land(pt: Vector2) -> bool:
	var sea := smooth(COAST)
	sea.append(Vector2(1.3, 1.3))
	sea.append(Vector2(-0.3, 1.3))
	return not Geometry2D.is_point_in_polygon(pt, sea)


## A curve through every point, round again to the first if `closed`.
static func smooth(pts: Array[Vector2], closed := false) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	for i in n if closed else n - 1:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var before := pts[(i - 1 + n) % n] if closed or i > 0 else a
		var after := pts[(i + 2) % n] if closed or i + 2 < n else b
		for k in STEPS:
			out.append(a.cubic_interpolate(b, before, after, float(k) / STEPS))
	if not closed:
		out.append(pts[n - 1])
	return out


static func _placed(pts: PackedVector2Array, size: Vector2, pad: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(pad + p * (size - pad * 2.0))
	return out


static func _fill(
	on: Control, shape: PackedVector2Array, sheet: PackedVector2Array, color: Color
) -> void:
	for part in Geometry2D.intersect_polygons(shape, sheet):
		on.draw_colored_polygon(part, color)


static func _line(
	on: Control, pts: PackedVector2Array, sheet: PackedVector2Array, color: Color, wide: float
) -> void:
	for part in Geometry2D.intersect_polyline_with_polygon(pts, sheet):
		on.draw_polyline(part, color, wide, true)
