class_name BadalonaTown
extends RefCounted
## The two buildings on Badalona's square (docs/specs/badalona.md), sculpted after
## the portfolio walk's, which were drawn from photos: the town hall under its low
## gable, with a balcony, a clock and flags, and the brick market hall with its
## long curved front. Modelled facing +z, their feet on the frame's floor.

const HALL := "bad_town_hall"
const MARKET := "bad_mercat"
const WALLS := 0.5  # share of the parcel's height its walls surely fill
const ASHLAR := Color("#e8dcc0")
const TRIM := Color("#f1e8d4")
const JOINT := Color("#d5c8ac")
const DOORS := Color("#4a2622")
const DARK := Color("#26313a")
const IRON := Color("#2f3438")
const LEAF := Color("#5b7a52")
const RED := Color("#b23a34")
const GOLD := Color("#d9b24a")
const BLUE := Color("#2f5f9a")
const WHITE := Color("#f4f1ea")
const BRICK := Color("#b5714b")
const BRICK_LOW := Color("#8c4d3a")
const CAST := Color("#dcb99e")
const LEDGE := Color("#bda892")
const ROOF := Color("#cbbfa9")
const TILE := Color("#b5663f")
const GREEN := Color("#3f7a4f")
const BACK := 0.5  # m the fronts stand back, for what stands out from them
const EAVES := 14.0  # m
const PEAK := 15.6
const FLOOR := 5.4  # m, the balcony's
const FRONT := 4.6  # m, the market's ledge
const SILL := 5.3
const HEAD := 7.7
const CROWN := 10.8  # m, the middle of the market's curve
const SHOULDER := 8.5  # and its ends
const STAFFS: Array[float] = [-2.7, -1.3, 1.3, 2.7]  # m, the flags' poles
const GOODS: Array[Color] = [
	Color("#d9382c"), Color("#f0a321"), Color("#7aa23c"), Color("#e9d24e"), Color("#6b2f5c")
]


static func is_part(id: String) -> bool:
	return id == HALL or id == MARKET


static func mesh(s: Solid, cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	var foot := Vector3.DOWN * s.half.y
	if s.id == HALL:
		t.frame = Transform3D(Basis.IDENTITY, foot)
		_hall(t, s.half, cache)
		var out := t.mesh()
		var at := Vector3(0.0, 11.55, s.half.z - BACK + 0.09)
		var stand := Transform3D(Basis.IDENTITY, at + foot)
		Lettering.onto(out, "CASA DE LA VILA", 0.34, 0.06, stand, _mat(cache, "sign", DOORS))
		return out
	# the market looks west, on the square
	t.frame = Transform3D(Basis(Vector3.UP, -PI * 0.5), foot)
	_market(t, Vector3(s.half.z, s.half.y, s.half.x), cache)
	var hall := t.mesh()
	var over := t.frame.translated_local(Vector3(0.0, 8.95, s.half.x - BACK + 0.05))
	Lettering.onto(hall, "MERCAT", 0.8, 0.12, over, _mat(cache, "trim", TRIM))
	return hall


static func _mat(cache: Dictionary[String, Material], key: String, col: Color) -> Material:
	return ToyMesh.paint(cache, "_vila_" + key, col, 0.88)


## A round-headed opening laid on a front at depth `z`: `half` its width, up to
## `spring` and round over it.
static func _arch(t: ToyMesh, mat: Material, at: Vector3, half: float, spring: float) -> void:
	var tall := spring - at.y
	t.box(mat, Vector3(half * 2.0, tall, 0.08), at + Vector3.UP * tall * 0.5)
	var lying := Basis(Vector3.RIGHT, PI * 0.5)
	t.cylinder(mat, half, half, 0.08, Vector3(at.x, spring, at.z), 18, lying)


## A raised band over an arch.
static func _hood(t: ToyMesh, mat: Material, at: Vector3, r: float, thick: float) -> void:
	var line := PackedVector3Array()
	for k in 13:
		var a := PI * k / 12.0
		line.append(at + Vector3(-cos(a) * r, sin(a) * r, 0.0))
	t.tube(mat, line, thick, 5)


# --- the town hall ----------------------------------------------------------


static func _hall(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var wall := _mat(cache, "ashlar", ASHLAR)
	var trim := _mat(cache, "trim", TRIM)
	var joint := _mat(cache, "joint", JOINT)
	var wide := half.x * 2.0
	var z := half.z - BACK
	var deep := z + half.z
	t.box(wall, Vector3(wide, EAVES, deep), Vector3(0.0, EAVES * 0.5, (z - half.z) * 0.5))
	t.box(_mat(cache, "tile", TILE), Vector3(wide - 0.8, 0.1, deep - 0.8), Vector3.UP * EAVES)
	# the gable, and the stepped parapet behind it
	var left := Vector3(-half.x, EAVES, z)
	var right := Vector3(half.x, EAVES, z)
	var top := Vector3(0.0, PEAK, z)
	t.sheet(wall, [left, top, right, right], Vector3.BACK)
	for step: Array in [[0.0, 3.6, PEAK + 0.7], [3.6, 6.9, PEAK + 0.2], [6.9, half.x, PEAK - 0.5]]:
		var from: float = step[0]
		var to: float = step[1]
		var y: float = step[2]
		for side: float in [-1.0, 1.0]:
			var mid := side * (from + to) * 0.5
			var size := Vector3(to - from, y - EAVES, 0.4)
			t.box(wall, size, Vector3(mid, (y + EAVES) * 0.5, z - 0.22))
			t.box(trim, Vector3(to - from + 0.1, 0.14, 0.56), Vector3(mid, y + 0.04, z - 0.22))
	var slope := atan2(PEAK - EAVES, half.x)
	var run := Vector2(half.x, PEAK - EAVES).length()
	for side: float in [-1.0, 1.0]:
		var turned := Basis(Vector3.BACK, -side * slope)
		var mid := Vector3(side * half.x * 0.5, (EAVES + PEAK) * 0.5, z)
		t.box(trim, Vector3(run + 0.2, 0.2, 0.5), mid + Vector3.BACK * 0.2, turned)
		t.box(trim, Vector3(run, 0.16, 0.24), mid + Vector3(0.0, -0.22, 0.1), turned)  # coord-ok
	# courses of stone, and the bands between the floors
	for k in 16:
		t.box(joint, Vector3(wide - 1.6, 0.035, 0.05), Vector3(0.0, 0.95 + 0.8 * k, z))
	for y: float in [FLOOR - 0.4, 12.4]:
		t.box(trim, Vector3(wide, 0.2, 0.3), Vector3(0.0, y, z + 0.06))
	t.box(_mat(cache, "plinth", LEDGE), Vector3(wide, 0.6, 0.2), Vector3(0.0, 0.3, z + 0.04))
	for side: float in [-1.0, 1.0]:  # a rough column at each corner
		var at := Vector3(side * (half.x - 0.5), 0.0, z + 0.02)
		t.cylinder(trim, 0.46, 0.4, 12.2, at + Vector3.UP * 6.1, 12)
		t.cylinder(_mat(cache, "leaf", LEAF), 0.4, 0.62, 0.8, at + Vector3.UP * 12.5, 9)
		t.box(trim, Vector3(1.3, 0.24, 0.9), at + Vector3.UP * 13.0)  # coord-ok
	_openings(t, z, cache)
	_balcony(t, z, cache)
	_arms(t, z, cache)
	_flags(t, z, cache)


## Three doorways behind iron gates; over them a tall window and two smaller,
## and three small ones in a row over each of those.
static func _openings(t: ToyMesh, z: float, cache: Dictionary[String, Material]) -> void:
	var trim := _mat(cache, "trim", TRIM)
	var wood := _mat(cache, "doors", DOORS)
	var iron := _mat(cache, "iron", IRON)
	var glass := ToyMesh.paint(cache, "_vila_glass", DARK, 0.25)
	for x: float in [-6.2, 0.0, 6.2]:
		_arch(t, trim, Vector3(x, 0.0, z + 0.03), 1.72, 2.8)
		_arch(t, wood, Vector3(x, 0.0, z + 0.06), 1.45, 2.8)
		_hood(t, trim, Vector3(x, 2.8, z + 0.1), 1.95, 0.12)
		for k in 13:
			var bar := Vector3(x - 1.32 + 0.22 * k, 1.4, z + 0.13)
			t.box(iron, Vector3(0.035, 2.8, 0.035), bar)  # coord-ok
		for y: float in [0.7, 2.8]:
			t.box(iron, Vector3(2.8, 0.07, 0.06), Vector3(x, y, z + 0.13))  # coord-ok
		for k in 5:
			var a := PI * (k + 1) / 6.0
			var tip := Vector3(x - cos(a) * 1.4, 2.8 + sin(a) * 1.4, z + 0.13)
			t.tube(iron, PackedVector3Array([Vector3(x, 2.8, z + 0.13), tip]), 0.02, 4)
	_window(t, Vector3(0.0, FLOOR + 0.1, z), Vector2(1.4, 8.6), 0.42, cache)
	for side: float in [-1.0, 1.0]:
		_window(t, Vector3(side * 6.2, 6.0, z), Vector2(0.78, 8.0), 0.3, cache)
		t.box(trim, Vector3(3.9, 0.16, 0.24), Vector3(side * 6.2, 9.7, z + 0.06))  # coord-ok
		for k: float in [-1.0, 0.0, 1.0]:
			var x := side * 6.2 + k * 1.2
			_arch(t, glass, Vector3(x, 9.8, z + 0.02), 0.38, 10.75)
			_hood(t, trim, Vector3(x, 10.75, z + 0.06), 0.54, 0.06)


## A window from `at` up, `size` its half width and where it rounds over.
static func _window(
	t: ToyMesh, at: Vector3, size: Vector2, gap: float, cache: Dictionary[String, Material]
) -> void:
	var trim := _mat(cache, "trim", TRIM)
	var wood := _mat(cache, "doors", DOORS)
	_arch(t, wood, at + Vector3.BACK * 0.02, size.x, size.y)
	_arch(
		t,
		ToyMesh.paint(cache, "_vila_glass", DARK, 0.25),
		at + Vector3.BACK * 0.05,
		size.x - 0.1,
		size.y
	)
	for k: float in [-0.34, 0.34]:
		var bar := Vector3(at.x + size.x * k, (at.y + size.y) * 0.5, at.z + 0.08)
		t.box(wood, Vector3(0.08, size.y - at.y, 0.06), bar)
	t.box(wood, Vector3(size.x * 2.0, 0.12, 0.08), Vector3(at.x, size.y, at.z + 0.08))
	_hood(t, trim, Vector3(at.x, size.y, at.z + 0.06), size.x + gap, 0.09)


## The balcony over the middle door, with a branched lamp at each end.
static func _balcony(t: ToyMesh, z: float, cache: Dictionary[String, Material]) -> void:
	var trim := _mat(cache, "trim", TRIM)
	var iron := _mat(cache, "iron", IRON)
	var wide := 7.4
	var out := 1.15
	t.box(trim, Vector3(wide, 0.24, out), Vector3(0.0, FLOOR, z + out * 0.5))
	for side: float in [-1.0, 1.0]:
		t.box(trim, Vector3(0.34, 0.55, 0.8), Vector3(side * 3.2, FLOOR - 0.36, z + 0.4))  # coord-ok
		t.box(iron, Vector3(0.05, 0.05, out), Vector3(side * 3.65, FLOOR + 1.1, z + out * 0.5))
	for y: float in [0.25, 1.1]:
		t.box(iron, Vector3(wide - 0.1, 0.06, 0.05), Vector3(0.0, FLOOR + y, z + out - 0.08))
	for k in 33:
		var x := lerpf(-wide * 0.5 + 0.06, wide * 0.5 - 0.06, k / 32.0)
		t.box(iron, Vector3(0.025, 0.95, 0.025), Vector3(x, FLOOR + 0.62, z + out - 0.08))  # coord-ok
	for side: float in [-1.0, 1.0]:
		var foot := Vector3(side * 3.35, FLOOR + 0.1, z + out - 0.2)
		t.cylinder(iron, 0.13, 0.05, 2.0, foot + Vector3.UP, 8)
		for k in 5:
			var arm := Vector3(sin(TAU * k / 5.0), 0.0, cos(TAU * k / 5.0)) * 0.36
			var tip := foot + arm + Vector3.UP * 2.15
			t.tube(iron, PackedVector3Array([foot + Vector3.UP * 1.9, tip]), 0.025, 5)
			t.ball(RoundHotel.lamp_lit(cache), 0.14, tip + Vector3.UP * 0.14, Vector3.ONE, 8)


## The town's colors in a wreath, and the clock over them.
static func _arms(t: ToyMesh, z: float, cache: Dictionary[String, Material]) -> void:
	var red := _mat(cache, "red", RED)
	var gold := _mat(cache, "gold", GOLD)
	var leaf := _mat(cache, "leaf", LEAF)
	var white := _mat(cache, "white", WHITE)
	var iron := _mat(cache, "iron", IRON)
	t.box(_mat(cache, "trim", TRIM), Vector3(5.2, 0.66, 0.1), Vector3(0.0, 11.7, z + 0.03))  # coord-ok
	for k in 6:
		var bar := Vector3(0.125, 0.76, 0.08)  # coord-ok
		t.box(gold if k % 2 else red, bar, Vector3(-0.31 + 0.125 * k, 13.1, z + 0.05))
	for k in 16:
		var a := TAU * (k + 0.5) / 16.0
		t.ball(leaf, 0.11, Vector3(sin(a) * 0.68, 13.1 + cos(a) * 0.62, z + 0.05), Vector3.ONE, 6)
	var face := Vector3(0.0, 14.5, z + 0.05)
	var lying := Basis(Vector3.RIGHT, PI * 0.5)
	t.cylinder(iron, 0.62, 0.62, 0.12, face, 24, lying)
	t.cylinder(white, 0.53, 0.53, 0.16, face, 24, lying)
	for k in 12:
		var a := TAU * k / 12.0
		var mark := face + Vector3(sin(a) * 0.43, cos(a) * 0.43, 0.08)
		t.box(iron, Vector3(0.035, 0.1, 0.02), mark, Basis(Vector3.BACK, -a))  # coord-ok
	for hand: Array in [[-1.0, 0.24], [0.95, 0.36]]:
		var a: float = hand[0]
		var long: float = hand[1]
		var tip := face + Vector3(sin(a) * long, cos(a) * long, 0.1)
		t.tube(iron, PackedVector3Array([face + Vector3.BACK * 0.1, tip]), 0.022, 4)


## Four flags on the parapet; the bands are the town's, the country's and so on.
static func _flags(t: ToyMesh, z: float, cache: Dictionary[String, Material]) -> void:
	var hues: Dictionary[String, Color] = {"r": RED, "g": GOLD, "b": BLUE, "w": WHITE}
	var all: Array[String] = ["bwbw", "rgr", "grgrgrgrg", "b"]
	for i in all.size():
		var foot := Vector3(STAFFS[i], PEAK + 0.7, z - 0.22)
		var pole := _mat(cache, "white", WHITE)
		t.cylinder(pole, 0.045, 0.035, 3.1, foot + Vector3.UP * 1.55, 6)
		var bands := all[i]
		var high := 1.0 / bands.length()
		for j in bands.length():
			var hue := bands[j]
			var cloth := ToyMesh.cloth(cache, "_vila_flag_" + hue, hues[hue])
			for k in 4:
				var y := foot.y + 3.0 - high * j - 0.035 * k * k
				var a := Vector3(foot.x + 0.04 + 0.34 * k, y, foot.z + 0.05 * sin(k * 1.6 + i))
				var b := a + Vector3(0.34, -0.035 * (2 * k + 1), 0.05 * cos(k * 1.6 + i))
				var down := Vector3.DOWN * high
				t.sheet(cloth, [a, b, b + down, a + down], Vector3.BACK)


# --- the market hall --------------------------------------------------------


## How high the front's skyline is, `f` of the way out from its middle.
static func _skyline(f: float) -> float:
	return lerpf(CROWN, SHOULDER, f * f)


static func _market(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var low := _mat(cache, "brick_low", BRICK_LOW)
	var high := _mat(cache, "brick", BRICK)
	var ledge := _mat(cache, "ledge", LEDGE)
	var roof := _mat(cache, "roof", ROOF)
	var z := half.z - BACK
	var body := Vector3(half.x * 2.0, 0.0, half.z * 2.0 - BACK)
	var mid := Vector3(0.0, 0.0, -BACK * 0.5)
	t.box(low, body + Vector3.UP * FRONT, mid + Vector3.UP * FRONT * 0.5)
	var rise := SHOULDER - FRONT
	t.box(high, body + Vector3.UP * rise, mid + Vector3.UP * (FRONT + rise * 0.5))
	t.box(ledge, body + Vector3(0.1, 0.2, 0.5), mid + Vector3.UP * FRONT)  # coord-ok
	# both ends under one long curve, and the roof that follows it
	var strips := 20
	var back := -half.z
	for k in strips:
		var f0 := k * 2.0 / strips - 1.0
		var f1 := (k + 1) * 2.0 / strips - 1.0
		var a := Vector3(f0 * half.x, _skyline(f0), z)
		var b := Vector3(f1 * half.x, _skyline(f1), z)
		var foot_a := Vector3(a.x, SHOULDER, z)
		var foot_b := Vector3(b.x, SHOULDER, z)
		t.sheet(high, [foot_a, a, b, foot_b], Vector3.BACK)
		var deep := Vector3.BACK * (back - z)
		t.sheet(high, [foot_a + deep, a + deep, b + deep, foot_b + deep], Vector3.FORWARD)
		var out := Vector3(a.y - b.y, b.x - a.x, 0.0).normalized()
		t.sheet(roof, [a, b, b + deep, a + deep], out)
		var tilt := atan2(b.y - a.y, b.x - a.x)
		var span := Vector3((b - a).length() + 0.06, 0.18, 0.7)
		t.box(ledge, span, (a + b) * 0.5 + Vector3.BACK * 0.05, Basis(Vector3.BACK, tilt))
	for x: float in [-1.0, -0.27, 0.27, 1.0]:
		_pier(t, x * (half.x - 0.65), z, _skyline(x), cache)
	var bay := half.x * 0.62
	_wheel(t, Vector3(0.0, 6.6, z), cache)
	for side: float in [-1.0, 1.0]:
		_bars(t, Vector3(side * bay, (SILL + HEAD) * 0.5, z), half.x * 0.52, cache)
	_doorway(t, Vector3(0.0, 0.0, z), 1.5, 3.3, cache)
	for side: float in [-1.0, 1.0]:
		_doorway(t, Vector3(side * bay, 0.0, z), 1.9, 2.9, cache)
		_goods(t, Vector3(side * bay, 0.0, z), side, cache)
	# and a barred window in every bay down the sides
	var bays := maxi(2, roundi(body.z / 4.6))
	for k in bays:
		var at := lerpf(back, z, (k + 0.5) / bays)
		for side: float in [-1.0, 1.0]:
			var glass := ToyMesh.paint(cache, "_vila_glass", DARK, 0.25)
			var x := side * half.x
			var y := (SILL + HEAD) * 0.5
			t.box(glass, Vector3(0.1, HEAD - SILL, 3.0), Vector3(x, y, at))
			for j in 5:
				var bar := Vector3(x, y, at - 1.5 + 0.75 * j)
				t.box(_mat(cache, "white", WHITE), Vector3(0.16, HEAD - SILL, 0.06), bar)
			var sill := Vector3(0.24, 0.16, 3.2)  # coord-ok
			t.box(_mat(cache, "cast", CAST), sill, Vector3(x, SILL - 0.08, at))


## A brick pier up through the front, with blocks of cast stone and a medallion.
static func _pier(
	t: ToyMesh, x: float, z: float, sky: float, cache: Dictionary[String, Material]
) -> void:
	var cast := _mat(cache, "cast", CAST)
	var top := sky + 0.6
	t.box(
		_mat(cache, "brick_low", BRICK_LOW), Vector3(1.3, FRONT, 0.34), Vector3(x, FRONT * 0.5, z)
	)
	var rise := top - FRONT
	t.box(_mat(cache, "brick", BRICK), Vector3(1.1, rise, 0.4), Vector3(x, FRONT + rise * 0.5, z))
	t.box(cast, Vector3(1.5, 0.6, 0.6), Vector3(x, FRONT + 0.4, z))  # coord-ok
	t.box(cast, Vector3(1.3, 0.45, 0.54), Vector3(x, HEAD + 0.2, z))  # coord-ok
	t.box(cast, Vector3(1.24, 1.2, 0.66), Vector3(x, top - 0.5, z))  # coord-ok
	var lying := Basis(Vector3.RIGHT, PI * 0.5)
	var seal := Vector3(x, top - 0.52, z + 0.32)
	t.cylinder(_mat(cache, "ledge", LEDGE), 0.42, 0.42, 0.08, seal, 18, lying)
	t.cylinder(cast, 0.3, 0.3, 0.12, seal, 18, lying)


## The square window over the door: rings, and spokes out to its frame.
static func _wheel(t: ToyMesh, at: Vector3, cache: Dictionary[String, Material]) -> void:
	var red := _mat(cache, "red", RED)
	var side := 1.85
	t.box(red, Vector3(side * 2.0 + 0.2, side * 2.0 + 0.2, 0.1), at)
	var glass := ToyMesh.paint(cache, "_vila_glass", DARK, 0.25)
	t.box(glass, Vector3(side * 2.0, side * 2.0, 0.14), at)
	for r: float in [0.55, 1.2, 1.8]:
		var line := PackedVector3Array()
		for k in 25:
			var a := TAU * k / 24.0
			line.append(at + Vector3(sin(a) * r, cos(a) * r, 0.1))
		t.tube(red, line, 0.045, 4)
	for k in 8:
		var way := Vector3(sin(TAU * k / 8.0), cos(TAU * k / 8.0), 0.0)
		var far := side / maxf(absf(way.x), absf(way.y))
		var spoke := PackedVector3Array(
			[at + way * 0.55 + Vector3.BACK * 0.1, at + way * far + Vector3.BACK * 0.1]
		)
		t.tube(red, spoke, 0.035, 4)


## A wide window behind white bars, on a sill of cast stone.
static func _bars(
	t: ToyMesh, at: Vector3, wide: float, cache: Dictionary[String, Material]
) -> void:
	var white := _mat(cache, "white", WHITE)
	var high := HEAD - SILL
	t.box(ToyMesh.paint(cache, "_vila_glass", DARK, 0.25), Vector3(wide, high, 0.1), at)
	for k in 9:
		var x := lerpf(-wide, wide, k / 8.0) * 0.5
		t.box(white, Vector3(0.07, high, 0.18), at + Vector3.RIGHT * x)
	for k in 4:
		t.box(white, Vector3(wide, 0.07, 0.16), at + Vector3.UP * high * (k / 3.0 - 0.5))
	var sill := at + Vector3.DOWN * (high * 0.5 + 0.08)
	t.box(_mat(cache, "cast", CAST), Vector3(wide + 0.2, 0.18, 0.34), sill)


## A dark doorway with light inside it and a green awning out over it.
static func _doorway(
	t: ToyMesh, at: Vector3, half: float, high: float, cache: Dictionary[String, Material]
) -> void:
	var dark := _mat(cache, "inside", Color("#3a2a22"))
	t.box(dark, Vector3(half * 2.0, high, 0.12), at + Vector3.UP * high * 0.5)
	var lamp := Vector3(half * 1.7, 0.1, 0.06)
	t.box(RoundHotel.lamp_lit(cache), lamp, at + Vector3(0.0, high - 0.4, 0.07))
	var cloth := ToyMesh.cloth(cache, "_vila_awning", GREEN)
	var a := at + Vector3(-half - 0.35, high + 0.5, 0.06)
	var b := a + Vector3.RIGHT * (half * 2.0 + 0.7)
	var out := Vector3(0.0, -0.62, 1.7)  # coord-ok
	t.sheet(cloth, [a, b, b + out, a + out], Vector3(0.0, 1.7, 0.62).normalized())  # coord-ok
	var hem := Vector3.DOWN * 0.24
	t.sheet(cloth, [a + out, b + out, b + out + hem, a + out + hem], Vector3.BACK)


## What the side doorways sell, heaped on a counter.
static func _goods(
	t: ToyMesh, at: Vector3, side: float, cache: Dictionary[String, Material]
) -> void:
	var wood := _mat(cache, "wood", Color("#8a6440"))
	t.box(wood, Vector3(3.0, 0.8, 0.4), at + Vector3(0.0, 0.4, 0.22))  # coord-ok
	for k in 4:
		var pick := (k + (2 if side > 0.0 else 0)) % GOODS.size()
		var ripe := _mat(cache, "goods%d" % pick, GOODS[pick])
		for j in 6:
			var x := -1.1 + 0.73 * k + 0.2 * (j % 3 - 1)
			var heap := Vector3(x, 0.87 + (0.12 if j == 4 else 0.0), 0.16 + 0.17 * floorf(j / 3.0))
			t.ball(ripe, 0.12, at + heap, Vector3.ONE, 7)
