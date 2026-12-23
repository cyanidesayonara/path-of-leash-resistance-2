class_name SkylineShapes
extends RefCounted
## One skyline landmark's mesh, built from parts (backlog 49,
## SkylineLandmarks): flat silhouettes extruded to a depth for hills, walls
## and cranes, lathes for round towers, bars and rings for frames. Every
## part carries a tag the backdrop shader reads (skyline_backdrop.gdshader):
## its tone, pattern, extra haze and which of the material's colours.
## Coordinates are metres in the landmark's frame: x across as the city
## sees it, y up from its foot, z towards the city.

enum Pattern { NONE, OPENINGS, COURSES, WINDOWS, WOODS, LOUVRES }
enum Paint { BASE, ACCENT, ACCENT2 }

const LATHE_SEGMENTS := 10

## The landmark's top, so UV.y runs 0 at its foot to 1 there.
var top := 100.0
## Parts left out because their outline would not triangulate.
var dropped := 0
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()


func _init(p_top: float) -> void:
	top = p_top


static func tag(tone: float, pattern: Pattern, paint := Paint.BASE, haze := 0.0) -> Color:
	return Color(tone, float(pattern) / 8.0, haze, float(paint) / 3.0)


## A flat silhouette `poly` (x, y) extruded `depth` along z, centred on `z`.
func extrude(poly: PackedVector2Array, depth: float, z: float, t: Color) -> void:
	var tris := Geometry2D.triangulate_polygon(poly)
	if tris.is_empty():
		push_warning("skyline: a part that does not triangulate (%d points)" % poly.size())
		dropped += 1
		return
	var zf := z + depth * 0.5
	var zb := z - depth * 0.5
	for i in range(0, tris.size(), 3):
		for k in 3:
			var p := poly[tris[i + k]]
			_add(Vector3(p.x, p.y, zf), Vector3.BACK, t, p)
		for k: int in [2, 1, 0]:
			var p := poly[tris[i + k]]
			_add(Vector3(p.x, p.y, zb), Vector3.FORWARD, t, p)
	var flip := -1.0 if Geometry2D.is_polygon_clockwise(poly) else 1.0
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var edge := b - a
		if edge.length_squared() < 0.0001:
			continue
		var out := Vector3(edge.y, -edge.x, 0.0).normalized() * flip
		var run := edge.length()
		_quad(
			[
				Vector3(a.x, a.y, zf),
				Vector3(b.x, b.y, zf),
				Vector3(b.x, b.y, zb),
				Vector3(a.x, a.y, zb)
			],
			out,
			t,
			[Vector2(0.0, a.y), Vector2(run, b.y), Vector2(run, b.y), Vector2(0.0, a.y)]
		)


## A round part turned from `profile` (radius, height) about a vertical
## axis through `at` (its foot).
func lathe(profile: PackedVector2Array, at: Vector3, t: Color) -> void:
	for i in profile.size() - 1:
		var p := profile[i]
		var q := profile[i + 1]
		var slope := Vector2(q.y - p.y, -(q.x - p.x)).normalized()
		for s in LATHE_SEGMENTS:
			var a0 := TAU * s / LATHE_SEGMENTS
			var a1 := TAU * (s + 1) / LATHE_SEGMENTS
			var d0 := Vector3(cos(a0), 0.0, sin(a0))
			var d1 := Vector3(cos(a1), 0.0, sin(a1))
			var mid := Vector3(cos((a0 + a1) * 0.5), 0.0, sin((a0 + a1) * 0.5))
			var nrm := (mid * slope.x + Vector3.UP * slope.y).normalized()
			var around0 := a0 * maxf(p.x, q.x)
			var around1 := a1 * maxf(p.x, q.x)
			_quad(
				[
					at + d0 * p.x + Vector3.UP * p.y,
					at + d1 * p.x + Vector3.UP * p.y,
					at + d1 * q.x + Vector3.UP * q.y,
					at + d0 * q.x + Vector3.UP * q.y,
				],
				nrm,
				t,
				[
					Vector2(around0, p.y),
					Vector2(around1, p.y),
					Vector2(around1, q.y),
					Vector2(around0, q.y)
				]
			)


## A straight bar `width` wide from `a` to `b`.
func bar(a: Vector2, b: Vector2, width: float, depth: float, z: float, t: Color) -> void:
	var side := (b - a).orthogonal().normalized() * width * 0.5
	extrude(PackedVector2Array([a - side, b - side, b + side, a + side]), depth, z, t)


## A ring of `segments` bars around `center`.
func ring(
	center: Vector2, radius: float, width: float, segments: int, depth: float, z: float, t: Color
) -> void:
	for s in segments:
		var a := center + Vector2.from_angle(TAU * s / segments) * radius
		var b := center + Vector2.from_angle(TAU * (s + 1) / segments) * radius
		bar(a, b, width, depth, z, t)


## A silhouette under a crest line `crest` (x, y), down to y = 0.
func ridge(crest: PackedVector2Array, depth: float, z: float, t: Color) -> void:
	var poly := crest.duplicate()
	poly.append(Vector2(crest[crest.size() - 1].x, 0.0))
	poly.append(Vector2(crest[0].x, 0.0))
	extrude(poly, depth, z, t)


## A tapering spire `height` tall from radius `base`, parabolic like
## Gaudí's towers, to a point.
static func spire(base: float, height: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 11:
		var f := i / 10.0
		out.append(Vector2(maxf(base * pow(1.0 - f, 0.72), 0.25 if i < 10 else 0.0), height * f))
	return out


func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _c
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_TEX_UV2] = _uv2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


func _quad(p: Array[Vector3], nrm: Vector3, t: Color, m: Array[Vector2]) -> void:
	for k: int in [0, 1, 2, 0, 2, 3]:
		_add(p[k], nrm, t, m[k])


func _add(p: Vector3, nrm: Vector3, t: Color, metres: Vector2) -> void:
	_v.append(p)
	_n.append(nrm)
	_c.append(t)
	_uv.append(Vector2(0.0, clampf(p.y / top, 0.0, 1.0)))
	_uv2.append(metres)
