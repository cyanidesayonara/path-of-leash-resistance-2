class_name ToyMesh
extends RefCounted
## Builds one mesh from beveled boxes, turned profiles and tubes, a surface
## per material: the modelling kit for street furniture and the beach
## (docs/ART_DIRECTION.md, Shapes and materials: one bevel scale, chunky,
## painted resin). Sizes are metres, positions the node's own frame.

const BEVEL := 0.018  # m, the one bevel radius
const BEVEL_SHARE := 0.28  # of a box's thinnest side, for slats and rails
## A lathe edge sharper than this keeps its crease (cosine).
const CREASE := 0.8
const COURSES := preload("res://world/shaders/temple_stone.gdshader")

## Everything added lands through this: a building modelled facing +z, turned.
var frame := Transform3D.IDENTITY
var _bufs: Dictionary[Material, _Buf] = {}
var _tools: Dictionary[Material, SurfaceTool] = {}
var _order: Array[Material] = []


class _Buf:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()


## A material in the build's shared cache, made the first time.
static func paint(
	cache: Dictionary[String, Material], key: String, col: Color, rough := 0.8, metal := 0.0
) -> StandardMaterial3D:
	if not cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = rough
		m.metallic = metal
		cache[key] = m
	return cache[key]


## Cut stone in courses, for the walls of what is old.
static func stone(cache: Dictionary[String, Material], key: String, col: Color) -> Material:
	if not cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = COURSES
		m.set_shader_parameter("stone_color", col)
		cache[key] = m
	return cache[key]


## Cloth seen from both sides, letting some sun through.
static func cloth(cache: Dictionary[String, Material], key: String, col: Color) -> Material:
	var m := paint(cache, key, col, 0.88)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.backlight_enabled = true
	m.backlight = col.darkened(0.75)
	return m


func mesh() -> ArrayMesh:
	var out := ArrayMesh.new()
	for mat in _order:
		if _bufs.has(mat):
			var b := _bufs[mat]
			var count := b.verts.size()
			if count > 0:
				var idx := PackedInt32Array()
				idx.resize(count)
				for i in count:
					idx[i] = i
				var arrays: Array = []
				arrays.resize(Mesh.ARRAY_MAX)
				arrays[Mesh.ARRAY_VERTEX] = b.verts
				arrays[Mesh.ARRAY_NORMAL] = b.norms
				arrays[Mesh.ARRAY_TEX_UV] = b.uvs
				arrays[Mesh.ARRAY_INDEX] = idx
				out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
				out.surface_set_material(out.get_surface_count() - 1, mat)
		if _tools.has(mat):
			var st := _tools[mat]
			st.index()
			st.commit(out)
			out.surface_set_material(out.get_surface_count() - 1, mat)
	return out


## A box of `size` centred on `at`, its edges beveled so they catch light.
func box(mat: Material, size: Vector3, at: Vector3, rot := Basis.IDENTITY) -> void:
	var h := size * 0.5
	var b := minf(BEVEL, minf(size.x, minf(size.y, size.z)) * BEVEL_SHARE)
	var xf := Transform3D(rot, at)
	# faces, each inset by the bevel; then the edge strips and corners
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for side: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = side
			var ring: Array[Vector3] = []
			for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := Vector3.ZERO
				p[axis] = side * h[axis]
				p[u] = c.x * (h[u] - b)
				p[v] = c.y * (h[v] - b)
				ring.append(p)
			_quad_flat(mat, ring, n, xf)
		for su: float in [-1.0, 1.0]:
			for sv: float in [-1.0, 1.0]:
				var n := Vector3.ZERO
				n[u] = su
				n[v] = sv
				var strip: Array[Vector3] = []
				for k in 4:
					var p := Vector3.ZERO
					p[axis] = (h[axis] - b) * (1.0 if k in [1, 2] else -1.0)
					p[u] = su * (h[u] - (b if k > 1 else 0.0))
					p[v] = sv * (h[v] - (0.0 if k > 1 else b))
					strip.append(p)
				_quad_flat(mat, strip, n.normalized(), xf)
	for i in 8:
		var s := Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)
		var tri: Array[Vector3] = []
		for axis in 3:
			var p := s * (h - Vector3.ONE * b)
			p[axis] = s[axis] * h[axis]
			tri.append(p)
		_flat(mat, tri[0], tri[1], tri[2], s.normalized(), xf)


## A round part turned from `profile` (radius, height; foot to top) about
## +y through `at`. `sides` of 4 gives a square, flat-shaded one.
func lathe(
	mat: Material, profile: PackedVector2Array, at: Vector3, sides := 12, rot := Basis.IDENTITY
) -> void:
	var xf := Transform3D(rot, at)
	var slopes := PackedVector2Array()
	for i in profile.size() - 1:
		var d := profile[i + 1] - profile[i]
		slopes.append(Vector2(d.y, -d.x).normalized())
	for i in profile.size() - 1:
		var p := profile[i]
		var q := profile[i + 1]
		if p.is_equal_approx(q):
			continue
		var np := slopes[i]
		var nq := slopes[i]
		if i > 0 and slopes[i - 1].dot(slopes[i]) > CREASE:
			np = (slopes[i - 1] + slopes[i]).normalized()
		if i < slopes.size() - 1 and slopes[i + 1].dot(slopes[i]) > CREASE:
			nq = (slopes[i + 1] + slopes[i]).normalized()
		for k in sides:
			var a0 := TAU * (k + 0.5) / sides
			var a1 := TAU * (k + 1.5) / sides
			var m0 := a0
			var m1 := a1
			if sides <= 5:  # faceted on purpose
				m0 = (a0 + a1) * 0.5
				m1 = m0
			var verts: Array[Vector3] = [_turn(p, a0), _turn(q, a0), _turn(q, a1), _turn(p, a1)]
			var norms: Array[Vector3] = [_turn(np, m0), _turn(nq, m0), _turn(nq, m1), _turn(np, m1)]
			_tri(mat, verts, norms, [0, 1, 2], xf)
			_tri(mat, verts, norms, [0, 2, 3], xf)


## An upright wall along `plan` (x, z), smooth from one point to the next, facing
## away from `inside`, or toward it when `turned` in.
func curtain(
	mat: Material,
	plan: PackedVector2Array,
	inside: Vector2,
	foot: float,
	top: float,
	turned := false
) -> void:
	for k in plan.size() - 1:
		var p := plan[k]
		var q := plan[k + 1]
		var np := (p - inside).normalized() * (-1.0 if turned else 1.0)
		var nq := (q - inside).normalized() * (-1.0 if turned else 1.0)
		var a := Vector3(np.x, 0.0, np.y)
		var b := Vector3(nq.x, 0.0, nq.y)
		var verts: Array[Vector3] = [
			Vector3(p.x, foot, p.y),
			Vector3(p.x, top, p.y),
			Vector3(q.x, top, q.y),
			Vector3(q.x, foot, q.y)
		]
		_tri(mat, verts, [a, a, b, b], [0, 1, 2], Transform3D.IDENTITY)
		_tri(mat, verts, [a, a, b, b], [0, 2, 3], Transform3D.IDENTITY)


func cylinder(
	mat: Material,
	bottom_r: float,
	top_r: float,
	height: float,
	at: Vector3,
	sides := 10,
	rot := Basis.IDENTITY
) -> void:
	var h := height * 0.5
	lathe(
		mat,
		PackedVector2Array(
			[Vector2(0, -h), Vector2(bottom_r, -h), Vector2(top_r, h), Vector2(0, h)]
		),
		at,
		sides,
		rot
	)


## A ball, squashed by `squash`.
func ball(mat: Material, r: float, at: Vector3, squash := Vector3.ONE, sides := 7) -> void:
	var arc := PackedVector2Array()
	var steps := maxi(3, sides >> 1)
	for i in steps + 1:
		var a := PI * i / steps - PI * 0.5
		arc.append(Vector2(r * cos(a), r * sin(a)))
	lathe(mat, arc, at, sides, Basis.from_scale(squash))


## A round bar through `points`, mitred roughly at the bends.
func tube(mat: Material, points: PackedVector3Array, r: float, sides := 6) -> void:
	for i in points.size() - 1:
		var d := points[i + 1] - points[i]
		if d.length_squared() < 0.000001:
			continue
		var up := d.normalized()
		var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK).normalized()
		var rot := Basis(side, up, side.cross(up))
		cylinder(mat, r, r, d.length() + r * 0.6, points[i] + d * 0.5, sides, rot)


## A smooth skin over a grid of points, `cols` to a row, its rows going up:
## each square in the material `pick` names for it, none for a hole. Seen
## from outside, a row runs left to right.
func skin(
	points: PackedVector3Array, cols: int, mats: Array[Material], pick: PackedInt32Array
) -> void:
	var rows := floori(points.size() / float(cols))
	var norms := PackedVector3Array()
	for i in points.size():
		var c := i % cols
		var r := floori(i / float(cols))
		var along := points[i + (1 if c < cols - 1 else 0)] - points[i - (1 if c > 0 else 0)]
		var up := points[i + (cols if r < rows - 1 else 0)] - points[i - (cols if r > 0 else 0)]
		norms.append(along.cross(up).normalized())
	for r in rows - 1:
		for c in cols - 1:
			var m := pick[r * (cols - 1) + c]
			if m < 0:
				continue
			var i := r * cols + c
			var four: Array[int] = [i, i + cols, i + cols + 1, i + 1]
			var verts: Array[Vector3] = []
			var ns: Array[Vector3] = []
			for k in four:
				verts.append(points[k])
				ns.append(norms[k])
			_tri(mats[m], verts, ns, [0, 1, 2], Transform3D.IDENTITY)
			_tri(mats[m], verts, ns, [0, 2, 3], Transform3D.IDENTITY)


## A flat four-cornered sheet facing `normal`; its material decides whether
## the back shows.
func sheet(mat: Material, corners: Array[Vector3], normal: Vector3) -> void:
	_quad_flat(mat, corners, normal, Transform3D.IDENTITY)


## One triangle with its own normals and shader coordinates.
func leaf(mat: Material, verts: Array[Vector3], normal: Vector3, uvs: Array[Vector2]) -> void:
	var norms: Array[Vector3] = [normal, normal, normal]
	_tri(mat, verts, norms, [0, 1, 2], Transform3D.IDENTITY, uvs)


static func _turn(p: Vector2, a: float) -> Vector3:
	return Vector3(p.x * sin(a), p.y, p.x * cos(a))


func _quad_flat(mat: Material, c: Array[Vector3], n: Vector3, xf: Transform3D) -> void:
	_flat(mat, c[0], c[1], c[2], n, xf)
	_flat(mat, c[0], c[2], c[3], n, xf)


func _flat(mat: Material, a: Vector3, b: Vector3, c: Vector3, n: Vector3, xf: Transform3D) -> void:
	_tri(mat, [a, b, c], [n, n, n], [0, 1, 2], xf)


## Adds a triangle wound to face its normals (Godot's fronts are clockwise).
func _tri(
	mat: Material,
	verts: Array[Vector3],
	norms: Array[Vector3],
	pick: Array[int],
	xf: Transform3D,
	uvs: Array[Vector2] = []
) -> void:
	var full := frame * xf
	var i0 := pick[0]
	var i1 := pick[1]
	var i2 := pick[2]
	var a := full * verts[i0]
	var b := full * verts[i1]
	var c := full * verts[i2]
	var face := (b - a).cross(c - a)
	if face.length_squared() < 1e-14:
		return
	var turn := full.basis.inverse().transposed()
	var n0 := (turn * norms[i0]).normalized()
	var n1 := (turn * norms[i1]).normalized()
	var n2 := (turn * norms[i2]).normalized()
	var flip := face.dot(n0 + n1 + n2) > 0.0
	var has_uv := not uvs.is_empty()
	var u0 := uvs[i0] if has_uv else Vector2.ZERO
	var u1 := uvs[i1] if has_uv else Vector2.ZERO
	var u2 := uvs[i2] if has_uv else Vector2.ZERO
	var buf := _buf(mat)
	buf.verts.append(a)
	buf.norms.append(n0)
	buf.uvs.append(u0)
	if flip:
		buf.verts.append(c)
		buf.norms.append(n2)
		buf.uvs.append(u2)
		buf.verts.append(b)
		buf.norms.append(n1)
		buf.uvs.append(u1)
	else:
		buf.verts.append(b)
		buf.norms.append(n1)
		buf.uvs.append(u1)
		buf.verts.append(c)
		buf.norms.append(n2)
		buf.uvs.append(u2)


## Where `mat`'s triangles go, for what brings its own UVs; put `frame` on them.
func raw(mat: Material) -> SurfaceTool:
	return _surface(mat)


func _buf(mat: Material) -> _Buf:
	if not _bufs.has(mat):
		_bufs[mat] = _Buf.new()
		if not _tools.has(mat):
			_order.append(mat)
	return _bufs[mat]


func _surface(mat: Material) -> SurfaceTool:
	if not _tools.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[mat] = st
		if not _bufs.has(mat):
			_order.append(mat)
	return _tools[mat]
