class_name DugHoles
extends Node3D
## The holes a dog who digs anywhere leaves (Digging): a pit, a rim and the
## heap behind it, one MultiMesh. Digging on in the same place makes it
## bigger; the oldest goes first. Drawing only: nobody falls in.

const MOST := 24
const SAME := 0.5  # m, digging this near a hole is the same hole
const GROWN := 1.05  # as big as one gets
const FIRST := 0.55
const GROW := 0.13
const AHEAD := 0.42  # m, her paws from her middle
const PIT := Color("#3a2a1c")
const SOIL := Color("#8a6540")
const SAND := Color("#dcbf8a")  # under the paving, the beach
const SIDES := 14
const TWIST := 2.4  # rad between one hole's stones and the next's

var count := 0
var _mm := MultiMesh.new()
var _at := PackedVector3Array()
var _yaw := PackedFloat32Array()
var _size := PackedFloat32Array()
var _next := 0


func _init() -> void:
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = hole_mesh()
	_mm.instance_count = MOST
	_mm.visible_instance_count = 0
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _mm
	mmi.material_override = mat
	add_child(mmi)


## Dirt has flown from under a dog at `p` who faces `facing`.
func dig(p: Vector3, facing: Vector3) -> void:
	var flat := Vector3(facing.x, 0.0, facing.z).normalized()
	var at := p + flat * AHEAD
	for i in count:
		if _at[i].distance_to(at) < SAME:
			_size[i] = minf(GROWN, _size[i] + GROW)
			_put(i)
			return
	var i := _next
	_next = (_next + 1) % MOST
	if count < MOST:
		count += 1
		_at.append(at)
		_yaw.append(0.0)
		_size.append(0.0)
	_at[i] = at
	_yaw[i] = atan2(-flat.x, -flat.z)
	_size[i] = FIRST
	_put(i)
	_mm.visible_instance_count = count


func _put(i: int) -> void:
	var b := Basis(Vector3.UP, _yaw[i]).scaled(Vector3.ONE * _size[i])
	_mm.set_instance_transform(i, Transform3D(b, _at[i]))


## A pit with a lumpy rim, open at the back (+z), where the heap is.
static func hole_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# radius, height and color, from the middle out
	var rings: Array[Array] = [
		[0.0, 0.012, PIT],
		[0.17, 0.014, PIT],
		[0.25, 0.075, SOIL.darkened(0.15)],
		[0.33, 0.05, SOIL],
		[0.43, 0.004, SOIL.lerp(SAND, 0.6)],
	]
	for k in rings.size() - 1:
		for s in SIDES:
			var a := _ring(rings[k], s)
			var b := _ring(rings[k], s + 1)
			var c := _ring(rings[k + 1], s)
			var d := _ring(rings[k + 1], s + 1)
			var near: Color = rings[k][2]
			var far: Color = rings[k + 1][2]
			_tri(st, [a, d, c], [near, far, far])
			if k > 0:
				_tri(st, [a, b, d], [near, near, far])
	_heap(st, Vector3(0.0, 0.0, 0.62), Vector3(0.3, 0.17, 0.24), SAND)
	_heap(st, Vector3(0.17, 0.0, 0.5), Vector3(0.17, 0.1, 0.15), SOIL)
	_heap(st, Vector3(-0.2, 0.0, 0.72), Vector3(0.13, 0.07, 0.12), SOIL.lerp(SAND, 0.5))
	# paving she has had up, on the heap
	var slab := Color("#b9b2a6")
	for k in 3:
		var turn := Basis(Vector3(0.6, 1.0, 0.3).normalized(), TWIST * k + 0.5)
		var mid := Vector3(-0.24 + 0.23 * k, 0.09 + 0.05 * (k % 2), 0.5 + 0.13 * (k % 2))
		_slab(st, Transform3D(turn, mid), Vector3(0.075, 0.018, 0.06), slab.darkened(0.06 * k))
	st.generate_normals()
	return st.commit()


static func _ring(ring: Array, s: int) -> Vector3:
	var r: float = ring[0]
	var y: float = ring[1]
	var a := TAU * float(s % SIDES) / SIDES
	if r == 0.0:
		return Vector3(0.0, y, 0.0)
	var lump := 1.0 + 0.09 * sin(a * 3.0 + 0.6) + 0.05 * sin(a * 5.0)
	return Vector3(sin(a) * r * lump, y * (1.0 + 0.3 * sin(a * 4.0)), cos(a) * r * lump)


static func _heap(st: SurfaceTool, mid: Vector3, half: Vector3, color: Color) -> void:
	for k in 3:
		for s in 9:
			var p: Array[Vector3] = []
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var up := PI * 0.5 * float(k + c.y) / 3.0
				var a := TAU * float((s + c.x) % 9) / 9.0
				var lump := 1.0 + 0.1 * sin(a * 2.0 + up * 3.0)
				p.append(
					mid + Vector3(sin(a) * cos(up) * lump, sin(up), cos(a) * cos(up) * lump) * half
				)
			var low := color.darkened(0.12 * (2 - k) / 2.0)
			_tri(st, [p[0], p[3], p[1]], [low, color, low])
			if k < 2:
				_tri(st, [p[0], p[2], p[3]], [low, color, color])


static func _slab(st: SurfaceTool, t: Transform3D, half: Vector3, color: Color) -> void:
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = side
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var v := n.cross(u)
			var q: Array[Vector3] = []
			for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				q.append(t * ((n + u * c.x + v * c.y) * half))
			_tri(st, [q[0], q[2], q[1]], [color, color, color])
			_tri(st, [q[0], q[3], q[2]], [color, color, color])


static func _tri(st: SurfaceTool, at: Array[Vector3], colors: Array[Color]) -> void:
	for k in 3:
		st.set_smooth_group(-1)
		st.set_color(colors[k])
		st.add_vertex(at[k])
