class_name DracSkin
extends RefCounted
## Skins laid in broken tiles that go wherever the body goes
## (world/shaders/broken_tiles.gdshader, `carried`): rings along z like
## SkinMesh's, with UV in meters and the seam under the belly. COLOR says how
## much of a place is belly (r) and how much is spots (g).

const SMOOTH := 5


static func paint() -> Material:
	var cache: Dictionary[String, Material] = {}
	return BrokenTiles.paint(cache, "drac")


## `rings` are [z, y, half width, half height]. `shape` moves a point, given
## it and its normal; `marks` is its color, given the same.
static func arrays(rings: Array[Vector4], sides: int, shape: Callable, marks: Callable) -> Array:
	var bare := SkinMesh.shell(rings, sides, SMOOTH)
	var skin: PackedVector3Array = bare[0]
	var out_of: PackedVector3Array = bare[1]
	var count := (rings.size() - 1) * SMOOTH + 1
	if shape.is_valid():
		for i in skin.size():
			skin[i] = shape.call(skin[i], out_of[i])
		out_of = SkinMesh._normals(skin, count, sides)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	var index := PackedInt32Array()
	@warning_ignore("integer_division")
	var under := sides * 3 / 4
	var along := 0.0
	var last := Vector3.ZERO
	for r in count:
		var middle := Vector3.ZERO
		for k in sides:
			middle += skin[r * sides + k] / sides
		along += middle.distance_to(last) if r > 0 else 0.0
		last = middle
		var from := points.size()
		var girth := 0.0
		for c in sides + 1:
			var i := r * sides + (under + c) % sides
			if c > 0:
				girth += skin[i].distance_to(points[-1])
			points.append(skin[i])
			normals.append(out_of[i])
			uv.append(Vector2(girth, along))
			var col: Color = marks.call(skin[i], out_of[i])
			colors.append(col)
		for c in sides + 1:  # measured from the ridge of his back
			uv[from + c].x -= girth * 0.5
	for r in count - 1:
		for c in sides:
			var a := r * (sides + 1) + c
			SkinMesh._face(index, points, normals, a, a + sides + 1, a + 1)
			SkinMesh._face(index, points, normals, a + 1, a + sides + 1, a + sides + 2)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = points
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_COLOR] = colors
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_INDEX] = index
	return out


static func mesh(rings: Array[Vector4], sides: int, shape: Callable, marks: Callable) -> ArrayMesh:
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays(rings, sides, shape, marks))
	return out


## Pale underneath, and orange ovals down both sides of his back, as the one
## on the stairs has them.
static func marks_of(p: Vector3, n: Vector3) -> Color:
	var belly := smoothstep(-0.05, -0.5, n.y)
	var cell := p.z / 0.46
	var side := signf(p.x) * smoothstep(0.0, 0.05, absf(p.x))
	var oval := Vector2(fposmod(cell + 0.25 * side, 1.0) - 0.5, (absf(n.x) - 0.5) * 1.3)
	var spot := smoothstep(0.36, 0.2, oval.length()) * smoothstep(-0.05, 0.25, n.y)
	return Color(belly, spot, 0.0)


static func plain(p: Vector3, n: Vector3) -> Color:
	return Color(smoothstep(-0.2, -0.6, n.y), 0.0, 0.0 * p.x)
