class_name Hilltop
extends Node3D
## What a mountaintop barri stands on (docs/specs/tibidabo.md): wooded slopes
## falling from its edge in place of the tabletop, on the same curve the
## funicular's track lies on (Funicular.drop), and the city a long way down:
## a painted sheet and a thousand blocks, in the haze. Drawing only.

const CITY_SHADER := preload("res://view/shaders/city_below.gdshader")
const CITY_DEPTH := 90.0  # m below the summit
const SLOPE_END := 190.0  # m out, where the slope meets the city's level
const CITY_SIZE := Vector2(5200.0, 4600.0)  # m
const PITCH := 40.0  # m, a block and its street
const BLOCK := 30.0  # m
const BLOCK_ROWS := 23
const BLOCKS_ACROSS := 23  # either side of the middle
const TOWN_FROM := 200.0  # m past the south edge, where the blocks begin
const SHORE_FROM := 1170.0  # m past it, where the sea does
## The Diagonal: a street across the grid, by the angle it really has to it.
const DIAGONAL := Vector2(0.88, 0.47)
const DIAGONAL_HALF := 20.0  # m
const STEP := 7.0  # m between the slope's points along the edge
const ROWS: Array[float] = [0, 2.5, 6, 11, 18, 27, 40, 56, 78, 105, 140, SLOPE_END]
const FAN := 7  # points round each corner
const BUMP := 2.2  # m the slope is rough by
const KNOLL := Vector2(24.0, 70.0)  # m round the church: its level top, its foot
const TRACK_ROOM := 6.0  # m either side of the funicular left smooth and bare
const PINES := 560
const PINE_TALL := Vector2(3.6, 6.2)  # m
const PINES_TO := 120.0  # m out: past that the slope's own dapples do
const VIEW_CLEAR := 0.8  # m, no treetop comes nearer the south edge's height
const EARTH := Color("#7d7750")
const SCRUB := Color("#6d7446")
const WOODS := Color("#4c5f33")
const BARK := Color("#7b5a45")
const NEEDLES := Color("#4a6533")
const PINE_SEED := 20261224

## Lit with the skyline (SkylineLandmarks.set_light).
var materials: Array[ShaderMaterial] = []
var _edge := Rect2()
var _track_x := INF
var _church := Vector2.INF


## Lays the hill round `layout`, with a knoll for the church at `church`.
func bind(layout: Layout, church := Vector2.INF) -> void:
	_church = church
	_edge = edge_of(layout)
	var stops := Funicular.stops_of(layout)
	if not stops.is_empty():
		_track_x = stops[0].x
	var top := layout.ground_y + 0.1
	_slopes(top)
	_pines(top)
	_city(layout.ground_y - CITY_DEPTH)


## The paved top's outline: everything a layout lays on the ground.
static func edge_of(layout: Layout) -> Rect2:
	var out := Rect2()
	for s in layout.solids:
		if GroundMesh.is_paved(s):
			var r := GroundMesh.rect_of(s)
			out = r if not out.has_area() else out.merge(r)
	return out


## How high the slope is `out` metres from the edge at `p`; never above `top`.
func height(top: float, p: Vector2, out: float) -> float:
	var rough := 0.0
	var on_track := absf(p.x - _track_x) < TRACK_ROOM and p.y > _edge.end.y - 1.0
	if not on_track:
		var n := sin(p.x * 0.19 + 1.3) * sin(p.y * 0.23) + 0.5 * sin(p.x * 0.53) * sin(p.y * 0.47)
		rough = (n * 0.4 + 0.6) * BUMP * smoothstep(3.0, 24.0, out)
	var y := top - Funicular.drop(out) - maxf(rough, 0.0)
	var knoll := smoothstep(KNOLL.y, KNOLL.x, p.distance_to(_church)) * smoothstep(0.0, 6.0, out)
	return lerpf(y, top - 0.4, knoll)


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


func _slopes(top: float) -> void:
	var rim := _rim()
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	var count := rim.size()
	for r in ROWS.size():
		var out := ROWS[r]
		for e in rim:
			var p := Vector2(e.x, e.y) + Vector2(e.z, e.w) * out
			points.append(Vector3(p.x, height(top, p, out), p.y))
			var dapple := 0.5 + 0.5 * sin(p.x * 0.31 + p.y * 0.17) * sin(p.y * 0.29 - p.x * 0.11)
			var c := EARTH.lerp(SCRUB, clampf(out / 6.0, 0.0, 1.0))
			c = c.lerp(WOODS, smoothstep(4.0, 34.0, out))
			colors.append(c.darkened(0.3 * dapple))
	for r in ROWS.size() - 1:
		for k in count:
			var a := r * count + k
			var b := r * count + (k + 1) % count
			index.append_array([a, a + count, b, b, a + count, b + count])
	var normals := PackedVector3Array()
	normals.resize(points.size())
	for i in range(0, index.size(), 3):
		var a := points[index[i]]
		var n := (points[index[i + 2]] - a).cross(points[index[i + 1]] - a)  # clockwise fronts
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


## Stone pines over the slopes, low enough on the south side to leave the view.
func _pines(top: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = PINE_SEED
	var rim := _rim()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _pine()
	mm.instance_count = PINES
	var stood := 0
	for _try in PINES * 8:
		if stood == PINES:
			break
		var e := rim[rng.randi() % rim.size()]
		var out := lerpf(4.0, PINES_TO, rng.randf())
		var p := Vector2(e.x, e.y) + Vector2(e.z, e.w) * out
		p += Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-1.0, 1.0))
		var tall := rng.randf_range(PINE_TALL.x, PINE_TALL.y)
		var y := height(top, p, out) - 0.25
		if p.y > _edge.end.y:
			if y + tall > top - VIEW_CLEAR or absf(p.x - _track_x) < TRACK_ROOM:
				continue
		var turn := Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * tall)
		mm.set_instance_transform(stood, Transform3D(turn, Vector3(p.x, y, p.y)))
		stood += 1
	mm.visible_instance_count = stood
	var mi := MultiMeshInstance3D.new()
	mi.name = "Pines"
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## One of them a metre tall: a leaning trunk, a flat crown in three lumps.
static func _pine() -> Mesh:
	var t := ToyMesh.new()
	var cache: Dictionary[String, Material] = {}
	var bark := ToyMesh.paint(cache, "bark", BARK, 0.95)
	var leaf := ToyMesh.paint(cache, "leaf", NEEDLES, 1.0)
	t.tube(bark, PackedVector3Array([Vector3.ZERO, Vector3(0.03, 0.72, 0.0)]), 0.028, 4)
	for lump: Vector4 in [
		Vector4(0.03, 0.84, 0.0, 0.3),
		Vector4(0.27, 0.77, 0.1, 0.23),
		Vector4(-0.2, 0.75, -0.12, 0.24)
	]:
		var at := Vector3(lump.x, lump.y, lump.z)
		t.ball(leaf, lump.w, at, Vector3(1.0, 0.5, 1.0), 6)
	return t.mesh()


func _city(y: float) -> void:
	var south := _edge.end.y
	var middle := _edge.get_center().x
	var sheet := MeshInstance3D.new()
	sheet.name = "City"
	var plane := PlaneMesh.new()
	plane.size = CITY_SIZE
	sheet.mesh = plane
	sheet.material_override = _city_material(false, south)
	sheet.position = Vector3(middle, y, south + CITY_SIZE.y * 0.25)
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	var rng := RandomNumberGenerator.new()
	rng.seed = PINE_SEED + 1
	var stands: Array[Transform3D] = []
	var tints: Array[Color] = []
	var first := ceili((south + TOWN_FROM) / PITCH)
	var column := roundi(middle / PITCH)
	var cross := Vector2(middle, south + TOWN_FROM + 330.0)
	for row in BLOCK_ROWS:
		for col in range(-BLOCKS_ACROSS, BLOCKS_ACROSS + 1):
			var tint := Color(rng.randf(), rng.randf(), 0.0)
			var tall := rng.randf_range(9.0, 15.0)
			var at := Vector2(column + col + 0.5, first + row + 0.5) * PITCH
			var ragged := absf(at.x - middle) * 0.16 + 30.0 * sin(at.x / 90.0)
			if row * PITCH < ragged or tint.g > 0.95:  # the town's edge, a park
				continue
			if absf((at - cross).cross(DIAGONAL)) < DIAGONAL_HALF:
				continue
			var size := Basis.from_scale(Vector3(BLOCK, tall, BLOCK))
			stands.append(Transform3D(size, Vector3(at.x, y + tall * 0.5, at.y)))
			tints.append(tint)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = BoxMesh.new()
	mm.instance_count = stands.size()
	for i in stands.size():
		mm.set_instance_transform(i, stands[i])
		mm.set_instance_custom_data(i, tints[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "Blocks"
	mi.multimesh = mm
	mi.material_override = _city_material(true, south)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _city_material(blocks: bool, south: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = CITY_SHADER
	m.set_shader_parameter("blocks", blocks)
	m.set_shader_parameter("pitch", PITCH)
	m.set_shader_parameter("town_z", south + TOWN_FROM)
	m.set_shader_parameter("shore_z", south + SHORE_FROM)
	materials.append(m)
	return m
