class_name CarMesh
extends RefCounted
## The cars of the city (docs/specs/street-life.md, Cars): a small hatchback and a longer
## one, round and chunky like a die-cast toy, and the taxi, which in Barcelona is black
## with yellow doors. Front to +x, standing on y = 0. A surface for each material: the
## paint comes first, and a MultiMesh can give each car its own.

const PARKED := "parked_car"
const SHADER := preload("res://world/car_paint.gdshader")
const SIZE := Vector3(3.9, 1.52, 1.72)  # m, of the longest
const RING := 16  # points round the body
const ROUND := 3.6  # how square a section is: 2 is an ellipse
const WHEEL := 0.31  # m
const DARK := Color("#232529")
const TIRE := Color("#2c2d30")
const HUB := Color("#b7bcc1")
const GLASS := Color("#2b3a44")
const LAMP := Color("#f6f1dd")
const TAIL := Color("#b3261e")
const SIGN := Vector3(0.16, 0.1, 0.42)  # m, a taxi's
const HANDLE := Vector3(0.13, 0.025, 0.02)
const MIRROR := Vector3(0.7, 0.8, 1.0)
const LAMP_SHAPE := Vector3(0.6, 0.8, 1.1)
const TAIL_SHAPE := Vector3(0.45, 1.1, 0.8)
const PLATE_SIZE := Vector3(0.02, 0.1, 0.44)
const PLATE := Color("#f1efe8")
const TAXI_BLACK := Color("#22242a")
const TAXI_YELLOW := Color("#f2b81f")
const TAXI_GREEN := Color("#3fae5a")
# one far off, in a cube of 1 m: its body, its cabin and the middle of each
const FAR_BODY := Vector3(1.0, 0.5, 1.0)
const FAR_LOW := Vector3(0.0, -0.17, 0.0)
const FAR_CABIN := Vector3(0.55, 0.42, 0.86)
const FAR_HIGH := Vector3(-0.08, 0.29, 0.0)
const PAINTS: Array[Color] = [
	Color("#e9e6de"),
	Color("#9aa3a8"),
	Color("#a83a30"),
	Color("#33566f"),
	Color("#3b3f45"),
	Color("#c9b48a"),
	Color("#5f7f6b"),
	Color("#d98e3c"),
]
## Along the body from its tail (x as a share of its half length): how low it hangs, how
## high it is (m), and how wide (a share).
const HULL: Array[Vector4] = [
	Vector4(-1.0, 0.42, 0.66, 0.78),
	Vector4(-0.97, 0.3, 0.84, 0.9),
	Vector4(-0.86, 0.22, 0.93, 0.98),
	Vector4(-0.5, 0.2, 0.95, 1.0),
	Vector4(0.1, 0.2, 0.93, 1.0),
	Vector4(0.45, 0.2, 0.89, 1.0),
	Vector4(0.75, 0.22, 0.8, 0.97),
	Vector4(0.93, 0.27, 0.69, 0.88),
	Vector4(1.0, 0.36, 0.56, 0.74),
]


static func paints(k: int) -> Color:
	return PAINTS[absi(k) % PAINTS.size()]


static func paint_of(k: int) -> Color:
	return PAINTS[absi(k) % PAINTS.size()]


## One that stands parked, a taxi among so many.
static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if s.kind.id != PARKED:
		return null
	var k := absi(s.id.hash())
	var body := CarSim.Body.TAXI if s.id.contains("taxi") else k % 2
	var key := "car %d %d" % [body, k % PAINTS.size()]
	if not meshes.has(key):
		var stands := ArrayMesh.new()
		var mesh := build(body, paint_of(k), cache)
		for i in mesh.get_surface_count():
			var tool := SurfaceTool.new()
			tool.append_from(mesh, i, Transform3D(Basis.IDENTITY, Vector3.DOWN * s.half.y))
			stands = tool.commit(stands)
			stands.surface_set_material(i, mesh.surface_get_material(i))
		meshes[key] = stands
	return meshes[key]


## What drives round the pale city (PaleCity): no more than a car's outline.
static func far_off() -> ArrayMesh:
	var tool := SurfaceTool.new()
	for part: Array in [[FAR_BODY, FAR_LOW], [FAR_CABIN, FAR_HIGH]]:
		var box := BoxMesh.new()
		box.size = part[0]
		var at: Vector3 = part[1]
		tool.append_from(box, 0, Transform3D(Basis.IDENTITY, at))
	return tool.commit()


## The mesh of a `body`, painted `paint`; white leaves the color to each instance
## (CarView). `cache` holds what cars share.
static func build(body: int, paint: Color, cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	var half := Vector2(SIZE.x * (0.45 if body == CarSim.Body.SMALL else 0.5), SIZE.z * 0.5 - 0.04)
	var taxi := body == CarSim.Body.TAXI
	var skin := _paint(cache, TAXI_BLACK if taxi else paint)
	_hull(t, skin, half)
	_sides(t, _paint(cache, TAXI_YELLOW) if taxi else skin, cache, half)
	_cabin(t, skin, cache, body, half)
	_wheels(t, cache, half)
	_ends(t, cache, half)
	if taxi:
		var sign_at := Vector3.UP * (SIZE.y + 0.02)
		t.box(_plain(cache, "lamp", LAMP, 0.5, 0.0, 0.5), SIGN, sign_at)
		t.box(
			_plain(cache, "green", TAXI_GREEN, 0.4, 0.0, 0.8),
			Vector3.ONE * 0.1,
			sign_at + Vector3.BACK * 0.27
		)
	return t.mesh()


static func _paint(cache: Dictionary[String, Material], c: Color) -> Material:
	var mat: ShaderMaterial = _plain(cache, "paint " + c.to_html(), c, 0.3)
	mat.set_shader_parameter("own", c == Color.WHITE)
	return mat


static func _plain(
	cache: Dictionary[String, Material],
	what: String,
	c: Color,
	rough: float,
	metal := 0.0,
	glow := 0.0
) -> Material:
	var key := "car " + what
	if not cache.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		mat.set_shader_parameter("color", c)
		mat.set_shader_parameter("roughness", rough)
		mat.set_shader_parameter("metallic", metal)
		mat.set_shader_parameter("glow", glow)
		cache[key] = mat
	return cache[key]


static func _section(x: float, low: float, high: float, wide: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for k in RING + 1:
		var a := TAU * k / RING - PI * 0.5
		var c := cos(a)
		var s := sin(a)
		var y := signf(s) * pow(absf(s), 2.0 / ROUND)
		var z := signf(c) * pow(absf(c), 2.0 / ROUND)
		out.append(Vector3(x, lerpf(low, high, y * 0.5 + 0.5), -z * wide))
	return out


static func _loft(t: ToyMesh, mat: Material, sections: Array[PackedVector3Array]) -> void:
	var points := PackedVector3Array()
	var ends: Array[PackedVector3Array] = [sections[0], sections[-1]]
	points.append_array(_closed(ends[0]))
	for s in sections:
		points.append_array(s)
	points.append_array(_closed(ends[1]))
	var pick := PackedInt32Array()
	pick.resize((sections.size() + 1) * RING)
	t.skin(points, RING + 1, [mat], pick)


## A section shrunk to its middle: the lid of a loft.
static func _closed(s: PackedVector3Array) -> PackedVector3Array:
	var mid := (s[0] + s[RING >> 1]) * 0.5
	var out := PackedVector3Array()
	for p in s:
		out.append(mid.lerp(p, 0.02))
	return out


static func _hull(t: ToyMesh, paint: Material, half: Vector2) -> void:
	var rows: Array[PackedVector3Array] = []
	for h in HULL:
		rows.append(_section(h.x * half.x, h.y, h.z, h.w * half.y))
	_loft(t, paint, rows)


## The doors, with their seams and handles, and a dark sill under them.
static func _sides(
	t: ToyMesh, doors: Material, cache: Dictionary[String, Material], half: Vector2
) -> void:
	var dark := _plain(cache, "dark", DARK, 0.7)
	var chrome := _plain(cache, "hub", HUB, 0.35, 0.6)
	for side: float in [-1.0, 1.0]:
		var z := side * (half.y - 0.006)
		for k in 2:
			var at := Vector3(-0.38 + 0.82 * k, 0.6, z)
			t.box(dark, Vector3(0.82, 0.5, 0.03), at)  # coord-ok: sculpted
			t.box(doors, Vector3(0.79, 0.47, 0.045), at)  # coord-ok: sculpted
			t.box(chrome, HANDLE, at + Vector3(-0.25, 0.14, side * 0.03))
		t.box(dark, Vector3(half.x * 1.1, 0.08, 0.05), Vector3(0.02, 0.28, z))
		t.ball(dark, 0.085, Vector3(0.78, 1.0, side * (half.y + 0.03)), MIRROR, 8)


static func _cabin(
	t: ToyMesh, paint: Material, cache: Dictionary[String, Material], body: int, half: Vector2
) -> void:
	var glass := _plain(cache, "glass", GLASS, 0.1)
	var tail := -0.8 if body == CarSim.Body.SMALL else -0.9
	var wide := half.y * 0.9
	var foot := 0.84
	var top := SIZE.y - 0.05
	# foot and top of the cabin at its tail and its nose, in m along the car
	var low := Vector2(tail * half.x, 0.5 * half.x)
	var high := Vector2(tail * half.x + 0.28, 0.5 * half.x - 0.62)
	var rows: Array[PackedVector3Array] = []
	for k in 5:
		var up := k / 4.0
		var ring := PackedVector3Array()
		var a := lerpf(low.x, high.x, up)
		var b := lerpf(low.y, high.y, up)
		var w := lerpf(wide, wide * 0.86, up)
		for i in RING + 1:
			var turn := TAU * i / RING
			var c := cos(turn)
			var s := sin(turn)
			var x := signf(c) * pow(absf(c), 2.0 / 5.0)
			var z := signf(s) * pow(absf(s), 2.0 / 5.0)
			ring.append(Vector3(lerpf(a, b, x * 0.5 + 0.5), lerpf(foot, top, up), -z * w))
		rows.append(ring)
	var points := PackedVector3Array()
	for r in rows:
		points.append_array(r)
	var pick := PackedInt32Array()
	pick.resize(4 * RING)
	t.skin(points, RING + 1, [glass], pick)
	_roof(t, paint, high, top, wide * 0.86)
	for side: float in [-1.0, 1.0]:
		for x: Vector2 in [
			Vector2(low.x + 0.1, high.x + 0.08),
			Vector2(low.y - 0.1, high.y - 0.08),
			Vector2(0.03, 0.03)
		]:
			var at := PackedVector3Array(
				[
					Vector3(x.x, foot + 0.03, side * wide * 0.97),
					Vector3(x.y, top, side * wide * 0.84)
				]
			)
			t.tube(paint, at, 0.04, 6)


static func _roof(t: ToyMesh, paint: Material, along: Vector2, y: float, wide: float) -> void:
	var rows: Array[PackedVector3Array] = []
	var mid := (along.x + along.y) * 0.5
	var reach := (along.y - along.x) * 0.5 + 0.07
	for k: Vector3 in [
		Vector3(-1.0, -0.02, 0.9),  # coord-ok: sculpted
		Vector3(-0.9, 0.025, 0.99),  # coord-ok: sculpted
		Vector3(-0.3, 0.055, 1.02),  # coord-ok: sculpted
		Vector3(0.4, 0.055, 1.02),  # coord-ok: sculpted
		Vector3(0.9, 0.02, 0.99),  # coord-ok: sculpted
		Vector3(1.0, -0.03, 0.9)  # coord-ok: sculpted
	]:
		rows.append(_section(mid + k.x * reach, y - 0.05, y + k.y, k.z * wide))
	_loft(t, paint, rows)


static func _wheels(t: ToyMesh, cache: Dictionary[String, Material], half: Vector2) -> void:
	var tire := _plain(cache, "tire", TIRE, 0.9)
	var hub := _plain(cache, "hub", HUB, 0.35, 0.6)
	var dark := _plain(cache, "dark", DARK, 0.7)
	for x: float in [-0.62, 0.64]:
		for side: float in [-1.0, 1.0]:
			var turn := Basis(Vector3.RIGHT, PI * 0.5 * side)
			var at := Vector3(x * half.x, WHEEL, side * (half.y - 0.1))
			t.cylinder(dark, WHEEL + 0.035, WHEEL + 0.035, 0.2, at + Vector3.UP * 0.02, 16, turn)
			t.cylinder(tire, WHEEL, WHEEL, 0.25, at, 16, turn)
			t.cylinder(hub, 0.19, 0.17, 0.27, at, 10, turn)


## Lamps, bumpers and plates.
static func _ends(t: ToyMesh, cache: Dictionary[String, Material], half: Vector2) -> void:
	var dark := _plain(cache, "dark", DARK, 0.7)
	var lamp := _plain(cache, "lamp", LAMP, 0.5)
	var tail := _plain(cache, "tail", TAIL, 0.4)
	var plate := _plain(cache, "plate", PLATE, 0.6)
	for side: float in [-1.0, 1.0]:
		var z := side * half.y
		t.ball(lamp, 0.14, Vector3(half.x * 0.925, 0.6, z * 0.66), LAMP_SHAPE, 10)
		t.ball(tail, 0.12, Vector3(-half.x * 0.965, 0.72, z * 0.72), TAIL_SHAPE, 8)
	t.box(dark, Vector3(0.12, 0.15, half.y * 1.5), Vector3(half.x * 0.965, 0.36, 0.0))
	t.box(dark, Vector3(0.1, 0.15, half.y * 1.5), Vector3(-half.x * 0.975, 0.4, 0.0))
	t.box(plate, PLATE_SIZE, Vector3(half.x * 0.965 + 0.07, 0.37, 0.0))
	t.box(plate, PLATE_SIZE, Vector3(-half.x * 0.975 - 0.06, 0.41, 0.0))
