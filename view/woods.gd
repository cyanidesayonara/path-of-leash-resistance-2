class_name Woods
extends Node3D
## What a barri in the forest stands in (docs/specs/collserola.md): the valley
## it is the floor of, rising in wooded slopes to a ridge on the west, north
## and east and falling away to the south, with a couple of thousand trees on
## it. In place of the tabletop. Drawing only.

const ROWS: Array[float] = [0, 1.5, 4, 8, 14, 22, 32, 46, 64, 88, 118, 155, 200]  # m out
const STEP := 7.0  # m between points along the edge
const FAN := 9  # points round each corner
const RIDGE := 44.0  # m over the valley
const RISES := Vector2(6.0, 125.0)  # m out: where it starts, where the ridge is
const FALLS := 34.0  # m down on the south side
const FALLS_BY := 120.0  # m out
const BUMP := 5.0  # m
const TREES := 2100
const TREES_FROM := 3.0  # m out
const TREES_TO := 165.0
const TALL := Vector2(5.0, 8.5)  # m
const VIEW_CLEAR := 2.5  # m under the valley's floor a treetop stays, south
const CONTINUES := 0.5  # m the slope starts under the forest floor
const FLOOR := Color("#75633f")
const SLOPE := Color("#56663a")
const FAR := Color("#6b7f62")
const SEED := 18640
const TINTS: Array[Color] = [
	Color("#46632f"), Color("#567538"), Color("#3d5a35"), Color("#6b8040"), Color("#7d8544")
]

var _edge := Rect2()
var _low := 0.0
var _high := 0.0
var _bank := 0.0


func bind(layout: Layout) -> void:
	_edge = Hilltop.edge_of(layout)
	_low = INF
	_high = -INF
	for s in layout.solids:
		if s.kind.id == "ground" and s.id.begins_with(ForestTrails.WOODS):
			_low = minf(_low, s.top())
			if s.top() > _high:
				_high = s.top()
				_bank = s.center.z + s.half.z
			elif is_equal_approx(s.top(), _high):
				_bank = maxf(_bank, s.center.z + s.half.z)
	_slopes()
	_trees()


## How high the ground is at `p` (x, z), outside the edge.
func height(p: Vector2) -> float:
	var near := Vector2(
		clampf(p.x, _edge.position.x, _edge.end.x), clampf(p.y, _edge.position.y, _edge.end.y)
	)
	var out := p.distance_to(near)
	var floor_y := lerpf(_low, _high, smoothstep(_bank + 4.0, _bank - 4.0, near.y)) - CONTINUES
	var south := clampf((p - near).y / maxf(out, 0.01), 0.0, 1.0)
	var up := RIDGE * smoothstep(RISES.x, RISES.y, out) + 0.09 * minf(out, 40.0)
	var down := -FALLS * smoothstep(0.0, FALLS_BY, out)
	var rough := sin(p.x * 0.071 + 0.6) * sin(p.y * 0.063) + 0.4 * sin(p.x * 0.19) * sin(p.y * 0.17)
	return (
		floor_y
		+ lerpf(up, down, smoothstep(0.0, 0.8, south))
		+ rough * BUMP * smoothstep(8.0, 60.0, out)
	)


func _slopes() -> void:
	var rim := _rim()
	var count := rim.size()
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	for out in ROWS:
		for e in rim:
			var p := Vector2(e.x, e.y) + Vector2(e.z, e.w) * out
			points.append(Vector3(p.x, height(p), p.y))
			var dapple := 0.5 + 0.5 * sin(p.x * 0.31 + p.y * 0.17) * sin(p.y * 0.29 - p.x * 0.11)
			var c := FLOOR.lerp(SLOPE, smoothstep(2.0, 20.0, out)).lerp(
				FAR, smoothstep(60.0, 190.0, out)
			)
			colors.append(c.darkened(0.22 * dapple))
	for r in ROWS.size() - 1:
		for k in count:
			var a := r * count + k
			var b := r * count + (k + 1) % count
			index.append_array([a, a + count, b, b, a + count, b + count])
	var normals := PackedVector3Array()
	normals.resize(points.size())
	for i in range(0, index.size(), 3):
		var a := points[index[i]]
		var n := (points[index[i + 2]] - a).cross(points[index[i + 1]] - a)
		for k in 3:
			normals[index[i + k]] += n
	for i in normals.size():
		normals[i] = normals[i].normalized() if normals[i].length_squared() > 0.0 else Vector3.UP
	var mi := MeshInstance3D.new()
	mi.name = "Slopes"
	mi.mesh = Carved.mesh(points, normals, index, colors)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Points round the edge, clockwise from above, each with the way out from it.
func _rim() -> Array[Vector4]:
	var out: Array[Vector4] = []
	var corners: Array[Vector2] = [
		_edge.position,
		Vector2(_edge.end.x, _edge.position.y),
		_edge.end,
		Vector2(_edge.position.x, _edge.end.y)
	]
	for i in 4:
		var a := corners[i]
		var b := corners[(i + 1) % 4]
		var along := (b - a).normalized()
		var n := Vector2(along.y, -along.x)
		var steps := maxi(1, roundi(a.distance_to(b) / STEP))
		for k in steps + 1:
			var p := a.lerp(b, float(k) / steps)
			out.append(Vector4(p.x, p.y, n.x, n.y))
		for k in range(1, FAN):
			var d := n.rotated(PI * 0.5 * k / FAN)
			out.append(Vector4(b.x, b.y, d.x, d.y))
	return out


## Oaks and pines over the slopes: round crowns, each its own green, thickest
## where the play ends so that it has no edge.
func _trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = crown()
	mm.instance_count = TREES
	var rim := _rim()
	var stood := 0
	for _try in TREES * 4:
		if stood == TREES:
			break
		var e := rim[rng.randi() % rim.size()]
		var out := lerpf(TREES_FROM, TREES_TO, pow(rng.randf(), 1.5))
		var p := Vector2(e.x, e.y) + Vector2(e.z, e.w) * out
		p += Vector2(rng.randf_range(-3.5, 3.5), rng.randf_range(-3.5, 3.5))
		if _edge.grow(2.0).has_point(p):
			continue
		var tall := rng.randf_range(TALL.x, TALL.y) * (1.0 + out / 260.0)
		var y := height(p) - 0.3
		if p.y > _edge.end.y and y + tall > _low - VIEW_CLEAR:
			continue
		var wide := tall * rng.randf_range(0.85, 1.15)
		var turn := Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3(wide, tall, wide))
		mm.set_instance_transform(stood, Transform3D(turn, Vector3(p.x, y, p.y)))
		var tint := TINTS[rng.randi() % TINTS.size()].lerp(FAR, smoothstep(40.0, 200.0, out) * 0.6)
		mm.set_instance_color(stood, tint.lightened(rng.randf() * 0.08))
		stood += 1
	mm.visible_instance_count = stood
	var mi := MultiMeshInstance3D.new()
	mi.name = "Trees"
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## A tree a metre tall: a trunk and four lumps, darker underneath.
static func crown() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lump: Vector4 in [
		Vector4(0.0, 0.7, 0.0, 0.3),
		Vector4(0.22, 0.55, 0.08, 0.24),
		Vector4(-0.17, 0.53, 0.15, 0.24),
		Vector4(-0.05, 0.56, -0.22, 0.23)
	]:
		var ball := SphereMesh.new()
		ball.radius = lump.w
		ball.height = lump.w * 1.8
		ball.radial_segments = 7
		ball.rings = 3
		st.append_from(ball, 0, Transform3D(Basis.IDENTITY, Vector3(lump.x, lump.y, lump.z)))
	var mesh := st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	mesh.surface_set_material(0, m)
	return mesh
