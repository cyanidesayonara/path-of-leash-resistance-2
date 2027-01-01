class_name KitMesh
extends RefCounted
## Balls, sticks, boxes and cloth in one mesh of one material, colored by their corners:
## for small things drawn by the dozen (CrowdKit).

const SIDES := 14
const RINGS := 6
const STICK := 5

var _st := SurfaceTool.new()


func _init() -> void:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)


## A ball, or the upper `part` of one.
func ball(c: Color, r: Vector3, at: Vector3, part := 1.0) -> void:
	for j in roundi(RINGS * part):
		for i in SIDES:
			var a := _on(i, j)
			var b := _on(i + 1, j)
			var d := _on(i + 1, j + 1)
			var e := _on(i, j + 1)
			for n: Vector3 in [a, d, b, a, e, d]:
				_put(c, n * r + at, (n / r).normalized())


static func _on(i: int, j: int) -> Vector3:
	var a := TAU * i / SIDES
	var b := PI * j / RINGS
	return Vector3(sin(b) * cos(a), cos(b), sin(b) * sin(a))


func stick(c: Color, r: float, from: Vector3, to: Vector3) -> void:
	var on := (to - from).normalized()
	var u := on.cross(Vector3.RIGHT if absf(on.x) < 0.9 else Vector3.UP).normalized()
	var v := on.cross(u)
	for i in STICK:
		var a := u * cos(TAU * i / STICK) + v * sin(TAU * i / STICK)
		var b := u * cos(TAU * (i + 1) / STICK) + v * sin(TAU * (i + 1) / STICK)
		_four(c, [from + a * r, from + b * r, to + b * r, to + a * r], [a, b, b, a])


func box(c: Color, size: Vector3, at: Vector3) -> void:
	var h := size * 0.5
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = side
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = h[(axis + 1) % 3]
			var v := n.cross(u)
			v = v.normalized() * h[(axis + 2) % 3]
			var m := at + n * h[axis]
			_four(c, [m - u - v, m - u + v, m + u + v, m + u - v], [n, n, n, n])


## A pennant, seen from both sides.
func sheet(c: Color, p: Vector3, q: Vector3, tip: Vector3) -> void:
	var n := (q - p).cross(tip - p).normalized()
	for v: Vector3 in [p, q, tip]:
		_put(c, v, -n)
	for v: Vector3 in [p, tip, q]:
		_put(c, v, n)


func _four(c: Color, at: Array[Vector3], n: Array[Vector3]) -> void:
	var out := (at[1] - at[0]).cross(at[2] - at[0])
	var order := [0, 1, 2, 0, 2, 3] if out.dot(n[0] + n[1]) < 0.0 else [0, 2, 1, 0, 3, 2]
	for k: int in order:
		_put(c, at[k], n[k])


func _put(c: Color, at: Vector3, n: Vector3) -> void:
	_st.set_color(c)
	_st.set_normal(n)
	_st.add_vertex(at)


func sewn() -> ArrayMesh:
	return _st.commit()
