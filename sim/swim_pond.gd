class_name SwimPond
extends SwimSea
## A pond or a reservoir one can go into (docs/specs/swimming.md): water in rectangles,
## with a bottom that goes down from every bank a body could come off.

var waters: Array[Rect2] = []
## The banks, two ends each.
var banks: Array[PackedVector2Array] = []


static func of(d: Dictionary, r: DataReader) -> SwimPond:
	var out := SwimPond.new()
	out.sand = r.num(d, "sand", "swim")
	out.level = r.num(d, "level", "swim")
	out.shelf = maxf(0.5, r.num(d, "shelf", "swim"))
	out.deepest = r.num(d, "deepest", "swim")
	for one in _pairs_of(d, "waters", r):
		out.waters.append(Rect2(one[0], one[1] - one[0]))
	out.banks = _pairs_of(d, "banks", r)
	if out.waters.is_empty() or out.banks.is_empty() or out.level >= out.sand:
		r.fail("swim", "a pond needs waters, banks and its water under the ground")
		return null
	return out


## Lists of two [x, z] points each.
static func _pairs_of(d: Dictionary, key: String, r: DataReader) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var items: Array = d.get(key, []) if typeof(d.get(key)) == TYPE_ARRAY else []
	for item: Variant in items:
		var two := r.points({key: item}, key, "swim")
		if two.size() == 2:
			out.append(two)
		else:
			r.fail("swim", "%s holds something that is not two points" % key)
	return out


func covers(p: Vector3) -> bool:
	if p.y >= sand + OVER:
		return false
	for w in waters:
		if w.has_point(Vector2(p.x, p.z)):
			return true
	return false


func bed(x: float, z: float) -> float:
	var at := Vector2(x, z)
	var off := INF
	for b in banks:
		off = minf(off, at.distance_to(Geometry2D.get_closest_point_to_segment(at, b[0], b[1])))
	return sand - (sand - level + deepest) * smoothstep(0.0, shelf, off)


## Its banks hold whoever is in it; there are no floats.
func hold(p: Vector3, _radius: float) -> Vector3:
	return p


func lift_floors(points: PackedVector3Array, clear: float, out: PackedFloat64Array) -> void:
	for i in range(1, points.size() - 1):
		var p := points[i]
		if covers(p):
			out[i] = maxf(out[i], maxf(bed(p.x, p.z), level) + clear)
