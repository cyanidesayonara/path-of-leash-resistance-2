class_name ChaseTrack
extends RefCounted
## The way a chase goes (docs/specs/chases.md): a walk's own route as a line
## with a length, so a place on it is meters along and meters aside.

var points: Array[Vector3] = []
## Meters along at each point.
var at_point := PackedFloat64Array()
## The same for each point it was made of, those in one place included.
var at_stop := PackedFloat64Array()
var length := 0.0


func _init(route: Array[Vector3]) -> void:
	for p in route:
		if not points.is_empty():
			var step := _flat(p - points[-1]).length()
			if step < 0.01:
				at_stop.append(length)
				continue
			length += step
		points.append(p)
		at_point.append(length)
		at_stop.append(length)


## Which leg of the way `s` is on.
func leg(s: float) -> int:
	for i in range(1, points.size() - 1):
		if s < at_point[i]:
			return i - 1
	return points.size() - 2


## Straight on before the start and past the end.
func at(s: float) -> Vector3:
	var i := leg(s)
	return points[i] + _dir_of(i) * (s - at_point[i])


func dir(s: float) -> Vector3:
	return _dir_of(leg(s))


## `at` and `dir` with the corners taken wide, `r` meters either side.
func rounded(s: float, r: float) -> Vector3:
	return (at(s - r) + at(s + r)) * 0.5


func heading(s: float, r: float) -> Vector3:
	return _flat(at(s + r) - at(s - r)).normalized()


## To the right of the way, seen from above going along it.
static func aside(d: Vector3) -> Vector3:
	return Vector3(-d.z, 0.0, d.x)


## How far to the next corner from `s`, or back to the last, whichever is less.
func from_corner(s: float) -> float:
	var best := INF
	for i in range(1, points.size() - 1):
		best = minf(best, absf(s - at_point[i]))
	return best


## How far along `p` is, looked for within `reach` of where it was: the way
## may come back past itself.
func along(p: Vector3, was: float, reach := 12.0) -> float:
	var best := was
	var least := INF
	for i in points.size() - 1:
		if at_point[i + 1] < was - reach or at_point[i] > was + reach:
			continue
		var d := _dir_of(i)
		var on := clampf(_flat(p - points[i]).dot(d), 0.0, at_point[i + 1] - at_point[i])
		var gap := _flat(p - points[i] - d * on).length_squared()
		if gap < least:
			least = gap
			best = at_point[i] + on
	return best


func _dir_of(i: int) -> Vector3:
	return _flat(points[i + 1] - points[i]).normalized()


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
