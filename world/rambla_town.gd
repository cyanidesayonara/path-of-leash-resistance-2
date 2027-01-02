class_name RamblaTown
extends RefCounted
## What stands along La Rambla (docs/specs/gotic.md): the market's iron gate
## with its fan of colored glass, the opera house, the round mosaic in the
## pavement and the old fountain at the top. Buildings are modelled facing
## +z and turned to look north, over the Rambla.

const MARKET := "gotic_boqueria"
const OPERA := "gotic_liceu"
const KINDS: Array[String] = ["round_mosaic", "rambla_fountain"]
const WALLS := 0.5  # share of the parcel's height its walls surely fill
const PLASTER := Color("#d8c3a0")
const TRIM := Color("#efe4cd")
const DARK := Color("#2a2f36")
const IRON := Color("#3f4a4c")
const SHED := Color("#8d979a")
const WOOD := Color("#6b4330")
const PANE := Color("#48586a")
const HALL := 4.2  # m, from the gate to the market's back wall
const LIT_WALL := Color("#dd9f58")
const LAMP := Color("#ffe2a8")
const HAM := Color("#9a4a34")
const DRAPE := Color("#9c2f37")
const GLASS: Array[Color] = [
	Color("#e2a52e"), Color("#c8432f"), Color("#2f77a8"), Color("#3f9a6a"), Color("#e7d8a4")
]
const STALLS: Array[Color] = [
	Color("#c94b36"), Color("#e6b63c"), Color("#5f9a4b"), Color("#e08a3a")
]
const RINGS: Array[Color] = [Color("#cfc6b0"), Color("#2b2d33"), Color("#cfc6b0")]


static func is_part(id: String) -> bool:
	return id.begins_with(MARKET) or id.begins_with(OPERA)


static func mesh(s: Solid, cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	t.frame = Transform3D(Basis(Vector3.UP, PI), Vector3.DOWN * s.half.y)
	if s.id.begins_with(MARKET):
		_market(t, s.half, cache)
	else:
		_opera(t, s.half, cache)
	return t.mesh()


static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if not s.kind.id in KINDS:
		return null
	var key := "rambla %s %.2f" % [s.kind.id, s.half.x]
	if not meshes.has(key):
		var t := ToyMesh.new()
		t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * s.half.y)
		if s.kind.id == "round_mosaic":
			_mosaic(t, s.half.x, cache)
		else:
			_fountain(t, s.half, cache)
		meshes[key] = t.mesh()
	return meshes[key]


static func _paint(cache: Dictionary[String, Material], label: String, col: Color) -> Material:
	return ToyMesh.paint(cache, "_ram_" + label, col, 0.8)


# --- the market -------------------------------------------------------------


## Iron sheds in a row, open to the street under the gate: a wide flat arch
## on four posts with a fan of glass in it.
static func _market(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var iron := _paint(cache, "iron", IRON)
	var shed := _paint(cache, "shed", SHED)
	var deep := half.z * 2.0 - 1.8
	_hall(t, half, cache)
	for k in 3:
		var wide := half.x * 2.0 / 3.0
		var x := (k - 1) * wide
		for side: float in [-1.0, 1.0]:
			var tilt := Basis(Vector3.BACK, -side * 0.42)
			var at := Vector3(x + side * wide * 0.25, 6.4, -0.9)
			t.box(shed, Vector3(wide * 0.56, 0.24, deep), at, tilt)
	for k in 9:  # the stalls at the front, heaped with fruit
		var x := (k - 4) * half.x * 2.0 / 9.0
		var wide := half.x * 2.0 / 10.4
		var col := _paint(cache, "stall%d" % (k % STALLS.size()), STALLS[k % STALLS.size()])
		t.box(
			_paint(cache, "wood", WOOD),
			Vector3(half.x * 2.0 / 9.0, 0.95, 1.7),
			Vector3(x, 0.48, half.z - 0.86)
		)
		t.box(
			col, Vector3(wide, 0.16, 1.5), Vector3(x, 3.1, half.z - 1.3), Basis(Vector3.RIGHT, 0.24)
		)
		for j in 5:
			var pile := Vector3(x + (j - 2) * wide * 0.19, 1.06, half.z - 1.3)
			t.ball(
				_paint(
					cache, "stall%d" % ((k + j) % STALLS.size()), STALLS[(k + j) % STALLS.size()]
				),
				wide * 0.11,
				pile
			)
	var z := half.z - 0.5
	var span := half.x * 0.62
	for x: float in [-half.x + 0.4, -span, span, half.x - 0.4]:
		t.cylinder(iron, 0.28, 0.2, 7.2, Vector3(x, 3.6, z), 8)
		t.ball(iron, 0.34, Vector3(x, 7.4, z))
	t.box(iron, Vector3(half.x * 2.0 - 0.4, 0.5, 0.4), Vector3(0.0, 6.2, z))
	# the fan
	var rays := 15
	for k in rays:
		var a := PI * (k + 0.5) / rays
		var way := Vector3(cos(a), sin(a) * 0.62, 0.0)
		for ring in 3:
			var far := span * (0.4 + 0.26 * ring)
			var pane := Vector3(span * 0.22, span * (0.062 + 0.042 * ring), 0.12)
			var col := (k + ring * 2) % GLASS.size()
			var turn := Basis(Vector3.BACK, atan2(way.y, way.x))
			t.box(
				_paint(cache, "glass%d" % col, GLASS[col]),
				pane,
				Vector3(0.0, 6.5, z) + way * far,
				turn
			)
	for r: float in [0.27, 0.54, 0.81, 1.04]:
		var line := PackedVector3Array()
		for k in 19:
			var a := PI * k / 18.0
			line.append(Vector3(cos(a) * span * r, 6.5 + sin(a) * span * r * 0.62, z))
		t.tube(iron, line, 0.12 if r < 1.0 else 0.2, 5)
	t.box(iron, Vector3(0.24, 1.6, 0.24), Vector3(0.0, 6.5 + span * 0.66 + 0.7, z))  # coord-ok


## The lit hall behind the stalls at the front: a back wall with a second row of
## stalls along it, hams over them and a lamp over each stall.
static func _hall(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var wide := half.x * 2.0
	var back := half.z - HALL
	var wall := _lit(cache, "hall", LIT_WALL, 0.45)
	var lamp := _lit(cache, "lamp", LAMP, 1.6)
	var iron := _paint(cache, "iron", IRON)
	var behind := half.z * 2.0 - HALL
	t.box(wall, Vector3(wide, 5.4, behind), Vector3(0.0, 2.7, back - behind * 0.5))  # coord-ok
	for side: float in [-1.0, 1.0]:
		var end := Vector3(side * (half.x - 0.15), 2.7, half.z - HALL * 0.5 - 0.3)
		t.box(wall, Vector3(0.3, 5.4, HALL - 0.6), end)
	t.box(iron, Vector3(wide - 0.6, 0.05, 0.05), Vector3(0.0, 3.06, back + 0.3))
	for k in 9:
		var x := (k - 4) * wide / 9.0
		var at := k % STALLS.size()
		var col := _lit(cache, "ware%d" % at, STALLS[at], 0.3)
		t.box(
			_paint(cache, "wood", WOOD), Vector3(wide / 9.6, 1.0, 0.8), Vector3(x, 0.5, back + 0.4)
		)
		t.box(col, Vector3(wide / 10.4, 0.5, 0.5), Vector3(x, 1.25, back + 0.3))
		t.box(col, Vector3(wide / 10.4, 0.34, 0.1), Vector3(x, 3.7, back + 0.1))
		for j in 4:
			var ham := Vector3(x + (j - 1.5) * wide * 0.022, 2.75, back + 0.3)
			t.ball(_lit(cache, "ham", HAM, 0.25), 0.15, ham, Vector3(0.8, 2.0, 0.8), 8)  # coord-ok
		var hung := Vector3(x, 3.9, half.z - 1.9)
		t.cylinder(iron, 0.02, 0.02, 1.5, hung + Vector3.UP * 0.85, 4)
		t.cylinder(iron, 0.3, 0.06, 0.2, hung + Vector3.UP * 0.1, 10)
		t.ball(lamp, 0.15, hung)


## Paint that the hall's lamps shine on.
static func _lit(
	cache: Dictionary[String, Material], label: String, col: Color, glow: float
) -> Material:
	var m: StandardMaterial3D = _paint(cache, "lit_" + label, col)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = glow
	return m


# --- the opera --------------------------------------------------------------


## A plain front for a grand house: three doors under an iron porch, three tall
## round-headed windows over a long balcony, a clock in the gable's middle.
static func _opera(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var wall := _paint(cache, "plaster", PLASTER)
	var trim := _paint(cache, "trim", TRIM)
	var dark := _paint(cache, "dark", DARK)
	var iron := _paint(cache, "iron", IRON)
	var high := half.y * 2.0
	var z := half.z - 0.5
	t.box(wall, Vector3(half.x * 2.0, high, half.z * 2.0 - 0.5), Vector3(0.0, high * 0.5, -0.25))
	for y: float in [0.5, 5.2, high - 2.4, high]:
		t.box(trim, Vector3(half.x * 2.0, 0.5, 0.36), Vector3(0.0, y, z + 0.18))
	for k in 5:
		var x := (k - 2) * half.x * 0.38
		var middle := absi(k - 2) < 2
		_opera_door(t, Vector3(x, 0.6, z), cache)
		t.box(trim, Vector3(2.9, 0.3, 0.3), Vector3(x, 4.4, z + 0.12))  # coord-ok: sculpted
		var tall := 5.0 if middle else 3.4
		_round_window(t, Vector3(x, 6.4, z), 1.3 if middle else 0.9, tall, cache)
		_drapes(t, Vector3(x, 6.4, z + 0.09), 1.3 if middle else 0.9, tall, cache)
		t.box(
			trim,
			Vector3(0.7, high - 6.0, 0.24),
			Vector3(x + half.x * 0.19, high * 0.5 + 2.4, z + 0.1)
		)
	t.box(iron, Vector3(half.x * 1.24, 0.2, 0.46), Vector3(0.0, 4.75, z + 0.24))
	for k in 21:
		var bar := Vector3((k - 10) * half.x * 0.061, 6.1, z + 0.4)
		t.box(iron, Vector3(0.06, 0.9, 0.06), bar)  # coord-ok
	t.box(iron, Vector3(half.x * 1.24, 0.08, 0.1), Vector3(0.0, 6.56, z + 0.4))
	t.cylinder(
		trim, 1.2, 1.2, 0.3, Vector3(0.0, high - 1.2, z + 0.2), 20, Basis(Vector3.RIGHT, PI * 0.5)
	)
	t.cylinder(
		dark, 0.9, 0.9, 0.34, Vector3(0.0, high - 1.2, z + 0.22), 20, Basis(Vector3.RIGHT, PI * 0.5)
	)


## Two leaves of wood with glass in them and a light above, and a playbill
## beside them.
static func _opera_door(t: ToyMesh, foot: Vector3, cache: Dictionary[String, Material]) -> void:
	var wood := _paint(cache, "wood", WOOD)
	var pane := ToyMesh.paint(cache, "_ram_pane", PANE, 0.25)
	var gold := _paint(cache, "glass0", GLASS[0])
	t.box(wood, Vector3(2.4, 3.6, 0.1), foot + Vector3(0.0, 1.8, 0.03))  # coord-ok: sculpted
	t.box(pane, Vector3(2.1, 0.6, 0.06), foot + Vector3(0.0, 3.2, 0.07))  # coord-ok: sculpted
	for side: float in [-1.0, 1.0]:
		var leaf := foot + Vector3(side * 0.56, 0.0, 0.08)
		for k in 2:
			t.box(pane, Vector3(0.36, 1.7, 0.05), leaf + Vector3((k - 0.5) * 0.48, 1.85, 0.0))  # coord-ok
		t.box(gold, Vector3(0.06, 0.5, 0.1), leaf + Vector3(-side * 0.48, 1.3, 0.05))  # coord-ok
	var bill := foot + Vector3(1.95, 1.7, 0.03)  # coord-ok: sculpted
	t.box(_paint(cache, "iron", IRON), Vector3(0.94, 1.5, 0.08), bill)  # coord-ok: sculpted
	var sheet := Vector3(0.8, 1.36, 0.05)  # coord-ok: sculpted
	t.box(_paint(cache, "bill", DRAPE), sheet, bill + Vector3.BACK * 0.04)
	t.ball(gold, 0.24, bill + Vector3(0.0, 0.2, 0.07), Vector3(1.0, 1.0, 0.1), 12)  # coord-ok
	for k in 2:
		var line := bill + Vector3(0.0, -0.3 - 0.16 * k, 0.07)
		t.box(_paint(cache, "trim", TRIM), Vector3(0.56 - 0.16 * k, 0.07, 0.02), line)


## Red velvet gathered to both sides of a tall window, and its glazing bars.
static func _drapes(
	t: ToyMesh, foot: Vector3, half: float, high: float, cache: Dictionary[String, Material]
) -> void:
	var red := _paint(cache, "bill", DRAPE)
	var trim := _paint(cache, "trim", TRIM)
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var wide := half * 0.16
			var drop := high * (1.0 - 0.1 * k)
			var at := Vector3(side * (half - wide * (k + 0.5)), high - drop * 0.5, 0.0)
			t.box(red, Vector3(wide * 0.9, drop, 0.05 - 0.01 * k), foot + at)
	t.box(trim, Vector3(0.1, high + half, 0.07), foot + Vector3(0.0, (high + half) * 0.5, 0.02))
	for y: float in [high * 0.36, high * 0.7, high]:
		t.box(trim, Vector3(half * 2.0, 0.09, 0.07), foot + Vector3(0.0, y, 0.02))


static func _round_window(
	t: ToyMesh, foot: Vector3, half: float, high: float, cache: Dictionary[String, Material]
) -> void:
	var dark := ToyMesh.paint(cache, "_ram_pane", PANE, 0.25)
	t.box(dark, Vector3(half * 2.0, high, 0.1), foot + Vector3(0.0, high * 0.5, 0.03))
	var flat := Basis(Vector3.RIGHT, PI * 0.5)
	t.cylinder(dark, half, half, 0.1, foot + Vector3(0.0, high, 0.03), 18, flat)
	var line := PackedVector3Array([foot + Vector3(-half - 0.1, 0.0, 0.1)])
	for k in 11:
		var a := PI - PI * k / 10.0
		line.append(foot + Vector3(cos(a) * (half + 0.1), high + sin(a) * (half + 0.1), 0.1))
	line.append(foot + Vector3(half + 0.1, 0.0, 0.1))
	t.tube(_paint(cache, "trim", TRIM), line, 0.16, 5)


# --- in the walk ------------------------------------------------------------


## A round mosaic laid in the pavement: black rings, and shapes in the
## primary colors. Our own drawing.
static func _mosaic(t: ToyMesh, r: float, cache: Dictionary[String, Material]) -> void:
	var at := 0.004
	for k in RINGS.size():
		var out := r * (1.0 - 0.09 * k)
		t.cylinder(_paint(cache, "ring%d" % k, RINGS[k]), out, out, 0.01, Vector3.UP * at, 36)
		at += 0.004
	# x, z and radius (of r), and the color
	var spots: Array[Vector4] = [
		Vector4(-0.28, -0.2, 0.3, 1), Vector4(0.36, 0.1, 0.24, 2), Vector4(-0.1, 0.46, 0.2, 0)
	]
	for s in spots:
		var on := Vector3(s.x * r, at, s.y * r)
		t.cylinder(_paint(cache, "ring1", RINGS[1]), s.z * r + 0.14, s.z * r + 0.14, 0.01, on, 26)
		var fill := _paint(cache, "glass%d" % int(s.w), GLASS[int(s.w)])
		t.cylinder(fill, s.z * r, s.z * r, 0.01, on + Vector3.UP * 0.004, 26)
	for k in 5:
		var turn := Basis(Vector3.UP, 0.7 + k * 1.21)
		var bar := Vector3(r * 0.4, 0.012, 0.2)
		t.box(_paint(cache, "ring1", RINGS[1]), bar, turn * Vector3(0.0, at, r * 0.56), turn)


## A cup of iron on a stem, four taps, four lanterns: drink and you will be back.
static func _fountain(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var iron := _paint(cache, "iron", IRON)
	var gold := _paint(cache, "glass0", GLASS[0])
	var high := half.y * 2.0
	var r := half.x
	var cup := PackedVector2Array(
		[
			Vector2(r, 0.0),
			Vector2(r, 0.18),
			Vector2(r * 0.5, 0.3),
			Vector2(r * 0.46, 0.9),
			Vector2(r * 0.96, 1.25),
			Vector2(r * 0.96, 1.4),
			Vector2(r * 0.34, 1.6),
			Vector2(r * 0.2, high - 0.7)
		]
	)
	t.lathe(iron, cup, Vector3.ZERO, 12)
	for k in 4:
		var way := HillFurniture.round_at(TAU * k / 4.0, 1.0)
		t.ball(gold, 0.07, way * r * 0.5 + Vector3.UP * 0.8)
		var arm := PackedVector3Array(
			[
				Vector3.UP * (high - 1.3),
				way * r * 0.6 + Vector3.UP * (high - 1.0),
				way * r * 0.8 + Vector3.UP * (high - 0.8)
			]
		)
		t.tube(iron, arm, 0.045, 5)
		t.cylinder(
			_paint(cache, "lamp", TRIM),
			0.12,
			0.17,
			0.42,
			way * r * 0.8 + Vector3.UP * (high - 0.56),
			6
		)
	t.cylinder(_paint(cache, "lamp", TRIM), 0.14, 0.2, 0.5, Vector3.UP * (high - 0.45), 6)
	t.cylinder(iron, 0.24, 0.02, 0.2, Vector3.UP * (high - 0.1), 6)
