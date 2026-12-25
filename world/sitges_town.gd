class_name SitgesTown
extends RefCounted
## What stands on the rock at Sitges (docs/specs/sitges.md), sculpted: the
## church of Sant Bartomeu i Santa Tecla with its eight-sided bell tower, its
## square clock tower and the wavy front between them, and the white palace
## behind it with its porch of old columns. Modelled facing +z, turned by the
## end of the id as PasseigHouses does; `_s` looks south.

const CHURCH := "sitges_church"
const PALACE := "sitges_maricel"
const WALLS := 0.72  # share of the parcel's height its walls surely fill
const PLASTER := Color("#d9ad8a")
const STONE := Color("#cdbb9a")
const PALE := Color("#e9dfc9")
const TILE := Color("#b8683f")
const DARK := Color("#2f3438")
const GLASS := Color("#3b4a58")
const IRON := Color("#2c2a2b")
const BRONZE := Color("#6f5a34")
const WHITE := Color("#f2efe6")
const BLUE := Color("#2f5fa8")
const RED := Color("#a63b2c")
const PORCH := "sitges_porch"
const EAVES := 9.2  # m
const LOGGIA := 2.8  # m, the depth of its walk under the painted beam
const BUTTRESS := Vector3(0.36, 5.2, 0.6)
const SCROLL := Vector3(1.4, 0.9, 0.4)  # of its own radius
const LEFT := 4.4  # m, the clock tower's side
const TOWER := 3.2  # m, the bell tower's half width


static func is_part(id: String) -> bool:
	return id.begins_with(CHURCH) or id.begins_with(PORCH) or id.begins_with(PALACE)


static func mesh(s: Solid, cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	if s.id.begins_with(CHURCH):
		t.frame = Transform3D(PasseigHouses.turned(s.id), Vector3.DOWN * s.half.y)
		_church(t, Vector3(s.half.z, s.half.y, s.half.x), cache)
	elif s.id.begins_with(PORCH):
		t.frame = Transform3D(PasseigHouses.turned(s.id), Vector3.DOWN * s.half.y)
		_porch(t, Vector3(s.half.z, s.half.y, s.half.x), cache)
	else:
		t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * s.half.y)
		_palace(t, s.half, cache)
	return t.mesh()


# --- the church -------------------------------------------------------------


static func _church(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var plaster := ToyMesh.paint(cache, "si_plaster", PLASTER, 0.95)
	var stone := ToyMesh.paint(cache, "si_stone", STONE, 0.9)
	var glass := ToyMesh.paint(cache, "si_glass", GLASS, 0.3)
	var tiles := ToyMesh.paint(cache, "si_tile", TILE, 0.9)
	var z := half.z - 0.14
	var bell := half.x - TOWER - 0.6
	# the nave and its roof, with the chapels down either side
	var long := half.z + z
	var mid := (z - half.z) * 0.5
	t.box(plaster, Vector3(half.x * 1.3, EAVES, long), Vector3(-0.8, EAVES * 0.5, mid))
	t.box(plaster, Vector3(half.x * 2.0, 5.4, long - 0.6), Vector3(0.0, 2.7, mid - 0.3))
	t.box(tiles, Vector3(half.x * 2.0 + 0.3, 0.3, long - 0.4), Vector3(0.0, 5.5, mid - 0.3))
	for side: float in [-1.0, 1.0]:
		var rot := Basis(Vector3.BACK, -side * 0.42)
		var at := Vector3(-0.8 + side * half.x * 0.34, EAVES + 1.25, mid - 0.4)
		t.box(tiles, Vector3(half.x * 0.78, 0.28, long - 0.8), at, rot)
		for k in 5:
			var along := lerpf(-half.z + 2.4, z - 4.0, k / 4.0)
			var wall := side * half.x
			_arch(t, Vector3(wall, 1.6, along), Vector2(1.0, 2.6), side, [stone, glass])
			t.box(stone, BUTTRESS, Vector3(wall - side * 0.02, 2.6, along + 1.9))
	# the front: a wave of a gable with stone balls on it
	var cols := 21
	var left := -half.x + LEFT
	var right := bell - 1.0
	var points := PackedVector3Array()
	var pick := PackedInt32Array()
	for r in 2:
		for c in cols:
			var f := c / float(cols - 1)
			var top := EAVES + 0.6 + 2.3 * _wavy(f)
			points.append(Vector3(lerpf(left, right, f), 0.0 if r == 0 else top, z + 0.06))
			if r > 0 and c > 0:
				pick.append(0)
	t.skin(points, cols, [plaster], pick)
	var cap := PackedVector3Array()
	for c in cols:
		cap.append(points[cols + c] + Vector3.FORWARD * 0.2)
	t.tube(stone, cap, 0.24, 6)
	t.box(
		plaster,
		Vector3(right - left, EAVES + 0.6, 0.5),
		Vector3((left + right) * 0.5, EAVES * 0.5 + 0.3, z - 0.22)
	)
	for f: float in [0.24, 0.42, 0.6]:
		var at := Vector3(lerpf(left, right, f), EAVES + 0.95 + 2.3 * _wavy(f), z - 0.1)
		t.cylinder(stone, 0.16, 0.1, 0.4, at + Vector3.UP * 0.1, 8)
		t.ball(stone, 0.24, at + Vector3.UP * 0.5, Vector3.ONE, 8)
	var middle := lerpf(left, right, 0.42)
	# the round window, deep in its rings
	for k in 3:
		var ring := PackedVector3Array()
		for a in 25:
			var out := HillFurniture.round_at(TAU * a / 24.0, 1.32 - k * 0.2)
			ring.append(Vector3(middle + out.x, 6.4 + out.z, z + 0.16 - k * 0.04))
		t.tube(stone, ring, 0.12, 6)
	t.cylinder(
		glass, 0.95, 0.95, 0.1, Vector3(middle, 6.4, z + 0.08), 20, Basis(Vector3.RIGHT, PI * 0.5)
	)
	_clock_tower(t, Vector3(-half.x + LEFT * 0.5, 0.0, z - LEFT * 0.5 + 0.12), cache)
	_bell_tower(t, Vector3(bell, 0.0, z - TOWER + 0.1), cache)


## The front's top from its left end to its right, 0 to 1.
static func _wavy(f: float) -> float:
	return pow(sin(PI * clampf(f * 1.12, 0.0, 1.0)), 1.6) + 0.12 * sin(f * TAU * 2.0)


## A round-headed opening in a side wall; `side` is the way it looks.
static func _arch(
	t: ToyMesh, foot: Vector3, size: Vector2, side: float, mats: Array[Material]
) -> void:
	var turn := Basis(Vector3.UP, side * PI * 0.5)
	t.box(mats[0], Vector3(size.x + 0.5, size.y, 0.2), foot + Vector3.UP * size.y * 0.5, turn)
	t.cylinder(
		mats[0],
		size.x * 0.5 + 0.25,
		size.x * 0.5 + 0.25,
		0.2,
		foot + Vector3.UP * size.y,
		14,
		turn * Basis(Vector3.RIGHT, PI * 0.5)
	)
	var out := Vector3(side * 0.08, 0.0, 0.0)
	t.box(mats[1], Vector3(size.x, size.y, 0.12), foot + out + Vector3.UP * size.y * 0.5, turn)
	t.cylinder(
		mats[1],
		size.x * 0.5,
		size.x * 0.5,
		0.12,
		foot + out + Vector3.UP * size.y,
		14,
		turn * Basis(Vector3.RIGHT, PI * 0.5)
	)


## A white doorway before the front, its scroll and its two balls. A parcel of
## its own, so that nobody walks through it.
static func _porch(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var pale := ToyMesh.paint(cache, "si_pale", PALE, 0.85)
	var door := ToyMesh.paint(cache, "si_door", BRONZE.darkened(0.35), 0.8)
	var high := half.y * 2.0 - 0.3
	var z := half.z + 0.02
	t.box(pale, Vector3(half.x * 2.0 - 0.2, high, half.z * 2.0), Vector3.UP * high * 0.5)
	t.box(pale, Vector3(half.x * 2.0 + 0.3, 0.3, half.z * 2.0 + 0.3), Vector3.UP * (high + 0.1))
	t.box(door, Vector3(1.9, 1.9, 0.1), Vector3(0.0, 0.95, z))  # coord-ok: a size
	var flat := Basis(Vector3.RIGHT, PI * 0.5)
	t.cylinder(door, 0.95, 0.95, 0.1, Vector3(0.0, 1.9, z), 16, flat)
	t.ball(pale, 0.55, Vector3.UP * (high + 0.4), SCROLL, 10)
	for side: float in [-1.0, 1.0]:
		t.box(pale, Vector3(0.36, high, 0.14), Vector3(side * 1.5, high * 0.5, z))
		t.ball(pale, 0.22, Vector3(side * (half.x - 0.3), high + 0.5, 0.0), Vector3.ONE, 8)


## Square, with a clock on its face and an iron cage with a bell over it.
static func _clock_tower(t: ToyMesh, foot: Vector3, cache: Dictionary[String, Material]) -> void:
	var plaster := ToyMesh.paint(cache, "si_plaster", PLASTER, 0.95)
	var stone := ToyMesh.paint(cache, "si_stone", STONE, 0.9)
	var pale := ToyMesh.paint(cache, "si_pale", PALE, 0.85)
	var iron := ToyMesh.paint(cache, "si_iron", IRON, 0.5, 0.4)
	var high := 13.4
	t.box(plaster, Vector3(LEFT, high, LEFT), foot + Vector3.UP * high * 0.5)
	for y: float in [9.6, high]:
		t.box(stone, Vector3(LEFT + 0.36, 0.3, LEFT + 0.36), foot + Vector3.UP * y)
	var face := foot + Vector3(0.0, 11.4, LEFT * 0.5 + 0.02)
	var flat := Basis(Vector3.RIGHT, PI * 0.5)
	t.cylinder(stone, 1.15, 1.15, 0.14, face, 20, flat)
	t.cylinder(pale, 0.95, 0.95, 0.2, face, 20, flat)
	t.box(iron, Vector3(0.08, 0.66, 0.04), face + Vector3(0.0, 0.3, 0.12))  # coord-ok: a size
	t.box(iron, Vector3(0.46, 0.08, 0.04), face + Vector3(-0.2, 0.0, 0.12))  # coord-ok: a size
	var cage := foot + Vector3.UP * (high + 0.15)
	for k in 6:
		var out := HillFurniture.round_at(TAU * k / 6.0, 1.0)
		var bars := PackedVector3Array(
			[cage + out, cage + out * 0.86 + Vector3.UP * 2.4, cage + Vector3.UP * 3.9]
		)
		t.tube(iron, bars, 0.06, 5)
	for y: float in [0.9, 2.3]:
		t.lathe(iron, _band(0.98 if y < 1.0 else 0.9), cage + Vector3.UP * y, 12)
	t.cylinder(
		ToyMesh.paint(cache, "si_bell", BRONZE, 0.4, 0.6),
		0.46,
		0.2,
		0.7,
		cage + Vector3.UP * 1.7,
		10
	)
	t.tube(iron, PackedVector3Array([cage + Vector3.UP * 3.8, cage + Vector3.UP * 5.0]), 0.05, 5)


static func _band(r: float) -> PackedVector2Array:
	return PackedVector2Array(
		[
			Vector2(r - 0.05, -0.06),
			Vector2(r + 0.06, -0.06),
			Vector2(r + 0.06, 0.06),
			Vector2(r - 0.05, 0.06)
		]
	)


## Eight sides in three storeys, each a little slimmer: rough stone, the open
## belfry, a balustrade, a dome and the figure on it.
static func _bell_tower(t: ToyMesh, foot: Vector3, cache: Dictionary[String, Material]) -> void:
	var plaster := ToyMesh.paint(cache, "si_plaster", PLASTER, 0.95)
	var stone := ToyMesh.paint(cache, "si_stone", STONE, 0.9)
	var pale := ToyMesh.paint(cache, "si_pale", PALE, 0.85)
	var dark := ToyMesh.paint(cache, "si_dark", DARK, 0.9)
	t.box(plaster, Vector3(TOWER * 2.0, 8.6, TOWER * 2.0), foot + Vector3.UP * 4.3)
	_eight(t, foot, 8.4, 14.6, TOWER, plaster)
	_eight(t, foot, 14.6, 19.6, TOWER - 0.25, stone)
	for y: float in [8.6, 14.6, 19.6]:
		var r := TOWER * 1.08 + 0.12
		var lip := PackedVector2Array(
			[
				Vector2(r - 0.5, -0.24),
				Vector2(r, -0.1),
				Vector2(r + 0.14, 0.12),
				Vector2(r - 0.6, 0.24)
			]
		)
		t.lathe(pale, lip, foot + Vector3.UP * y, 8, Basis(Vector3.UP, -PI / 8.0))
	for k in 8:
		var turn := Basis(Vector3.UP, TAU * k / 8.0)
		var face := turn * Vector3.BACK * (TOWER - 0.2)
		var mouth := foot + face + Vector3.UP * 16.5
		t.box(dark, Vector3(1.0, 2.6, 0.12), mouth, turn)  # coord-ok: a size
		var lid := turn * Basis(Vector3.RIGHT, PI * 0.5)
		t.cylinder(dark, 0.5, 0.5, 0.12, mouth + Vector3.UP * 1.3, 12, lid)
		var rail := foot + turn * Vector3.BACK * (TOWER - 0.35) + Vector3.UP * 20.4
		t.box(pale, Vector3(2.3, 0.14, 0.2), rail + Vector3.UP * 0.4, turn)  # coord-ok: a size
		for j in 5:
			t.cylinder(pale, 0.09, 0.07, 0.75, rail + turn * Vector3((j - 2) * 0.42, 0.0, 0.0), 6)
		var corner := Basis(Vector3.UP, TAU * (k + 0.5) / 8.0) * Vector3.BACK * TOWER
		t.ball(pale, 0.24, foot + corner + Vector3.UP * 21.1, Vector3.ONE, 7)
	_eight(t, foot, 19.7, 21.8, TOWER - 1.0, pale)
	var dome := PackedVector2Array(
		[
			Vector2(TOWER - 0.8, 0.0),
			Vector2(TOWER - 0.95, 0.7),
			Vector2(1.5, 1.6),
			Vector2(0.8, 2.1),
			Vector2(0.5, 2.7),
			Vector2(0.55, 2.9),
			Vector2(0.0, 2.95)
		]
	)
	var top := foot + Vector3.UP * 21.8
	t.lathe(stone, dome, top, 16)
	t.lathe(
		pale,
		PackedVector2Array([Vector2(0.42, 0.0), Vector2(0.26, 0.9), Vector2(0.12, 1.4)]),
		top + Vector3.UP * 2.9,
		9
	)
	t.ball(pale, 0.2, top + Vector3.UP * 4.45, Vector3.ONE, 8)


## A prism of eight flat sides, `r` from its middle to each.
static func _eight(
	t: ToyMesh, foot: Vector3, low: float, high: float, r: float, mat: Material
) -> void:
	var side := Vector3(2.0 * r * tan(PI / 8.0) + 0.04, high - low, 0.4)
	for k in 8:
		var turn := Basis(Vector3.UP, TAU * k / 8.0)
		var at := foot + turn * Vector3.BACK * (r - 0.2) + Vector3.UP * (low + high) * 0.5
		t.box(mat, side, at, turn)


# --- the white palace -------------------------------------------------------


static func _palace(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var white := ToyMesh.paint(cache, "si_white", WHITE, 0.98)
	var stone := ToyMesh.paint(cache, "si_gold", Color("#d9bd84"), 0.9)
	var glass := ToyMesh.paint(cache, "si_glass", GLASS, 0.3)
	var tiles := ToyMesh.paint(cache, "si_tile", TILE, 0.9)
	var blue := ToyMesh.paint(cache, "si_blue", BLUE, 0.6)
	var red := ToyMesh.paint(cache, "si_red", RED, 0.7)
	var high := 8.4
	var z := half.z + LOGGIA  # the upper floor stands out on the columns
	t.box(white, Vector3(half.x * 2.0, high, half.z * 2.0), Vector3.UP * high * 0.5)
	var over := Vector3(half.x * 2.0, high - 3.5, LOGGIA)
	t.box(white, over, Vector3(0.0, (high + 3.5) * 0.5, z - LOGGIA * 0.5))
	t.box(red, Vector3(half.x * 2.0, 0.16, 0.5), Vector3(0.0, 3.3, z - 0.3))
	t.box(blue, Vector3(half.x * 2.0, 0.2, 0.46), Vector3(0.0, 3.45, z - 0.3))
	t.box(tiles, Vector3(half.x * 2.0, 0.16, 0.7), Vector3(0.0, 3.62, z))
	var beams := roundi(half.x * 2.0 / 1.6)
	for k in beams:
		var x := (k + 0.5) * half.x * 2.0 / beams - half.x
		t.box(
			blue, Vector3(0.16, 0.18, LOGGIA - 0.5), Vector3(x, 3.42, half.z + LOGGIA * 0.5 - 0.2)
		)
	for k in 4:  # windows of two and three lights, out of older houses
		var lights := 2 + k % 2
		var x: float = half.x * [-0.78, -0.26, 0.26, 0.78][k]
		var wide := lights * 0.66 + 0.5
		t.box(stone, Vector3(wide, 2.3, 0.24), Vector3(x, 5.9, z))
		for j in lights:
			var at := Vector3(x + (j - (lights - 1) * 0.5) * 0.66, 5.7, z + 0.08)
			t.box(glass, Vector3(0.48, 1.4, 0.12), at)  # coord-ok: a size
			t.cylinder(
				glass, 0.24, 0.24, 0.12, at + Vector3.UP * 0.7, 10, Basis(Vector3.RIGHT, PI * 0.5)
			)
	var roof := Vector3(half.x * 2.0 + 0.5, 0.26, half.z * 2.0 + LOGGIA + 0.4)
	t.box(tiles, roof, Vector3(0.0, high + 0.1, LOGGIA * 0.5))
	# the tower on its end, with teeth
	var side := 4.6
	var keep := Vector3(-half.x + side * 0.5, 0.0, -half.z + side * 0.5)
	t.box(white, Vector3(side, 13.0, side), keep + Vector3.UP * 6.5)
	for k in 12:
		var step := HillFurniture.round_at(TAU * k / 12.0, 1.0)
		var reach := (side * 0.5 - 0.3) / maxf(absf(step.x), absf(step.z))
		t.box(white, Vector3(0.6, 0.9, 0.6), keep + step * reach + Vector3.UP * 13.4)  # coord-ok: a size
	_arch(t, keep + Vector3(side * 0.5, 9.4, 0.0), Vector2(0.9, 1.6), 1.0, [stone, glass])
