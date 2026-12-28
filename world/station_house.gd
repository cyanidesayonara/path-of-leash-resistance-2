class_name StationHouse
extends RefCounted
## The railway station at the end of Badalona's Rambla (docs/specs/badalona.md),
## after the one of 1899: exposed brick in three parts, round arches at the
## street, flatter ones on the first floor and square windows at the top, the
## middle a little proud and taller, with the station's name on it and a clock
## under a stepped gable. A glass canopy over the doors to the street, and on
## the side of the tracks a platform under an iron roof.

const HOUSE := "bad_station"
const WALLS := 0.62  # share of the parcel's height its walls surely fill
const BRICKS := preload("res://world/shaders/brick_wall.gdshader")
const BRICK := Color("#7f3733")
const CREAM := Color("#e2d6bc")
const STONE := Color("#9b948a")
const GREEN := Color("#2b4a3c")
const IRON := Color("#27302c")
const PANE := Color("#2b3a45")
const DIAL := Color("#f3efe4")
const SKY := Color("#9fb4ba")
const BLUE := Color("#1f4a8c")
const TIMBER := Color("#a9743f")
const YELLOW := Color("#e3b62e")
const PLATFORM := Color("#a39f96")
const BACK := 0.24  # m the walls stand in from the parcel, for what stands out
const TALL := 10.4  # m, a wing
const PROUD := 0.2  # m, the middle before the wings
const MIDDLE := 8.1  # m wide
const NAME := 1.7  # m, the wall over the middle's cornice, for its name
const LETTERS := 0.95  # m
const BAYS := 3  # to a wing, and to the middle
const GROUND := 1.95  # m, the middle of an arched window
const FIRST := 5.75
const SMALL := 8.95  # m, the square windows'
const COURSES: Array[float] = [4.12, 7.8]
const RISE := 0.4  # how flat a first floor's arch is, of a round one
const QUOIN := 0.44  # m, a corner's stone
const CANOPY := 1.0  # m out over the street
const CANOPY_Y := 3.2
const DEEP := 3.3  # m, the platform
const UP := 1.25  # m, as high as the line's wall
const ROOF := 3.05  # m over the platform
const POSTS := 7
const LIGHT := Vector3(0.82, 0.82, 0.05)  # m, a square window's glass
const GLASS := Vector3(0.0, -0.98, 0.06)  # m, a window's foot from its middle
const SPOKE := Vector3(0.05, 0.66, 0.05)  # m, in a door's fanlight
const REST := Vector3(2.2, 0.36, 0.06)  # m, a bench's back
const BRACKET := Vector3(0.16, 0.2, 0.2)  # m, under the cornice
const TACTILE := Vector3(1.0, 1.0, 3.4)  # of the yellow edge, the ribbed strip behind it
const SIGN := Vector3(3.6, 0.62, 0.08)  # m, the platform's name boards
## The gable's steps: wide, tall, and up from its foot.
const STEPS: Array[Vector2] = [Vector2(4.8, 0.2), Vector2(3.4, 0.6), Vector2(2.5, 1.0)]


static func paint(cache: Dictionary[String, Material], key: String, col: Color) -> Material:
	if not cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = BRICKS
		m.set_shader_parameter("brick", col)
		cache[key] = m
	return cache[key]


static func mesh(s: Solid, cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	var far := s.half.z - DEEP  # the wall to the tracks
	var near := BACK - s.half.z
	var half := Vector2(s.half.x - BACK, (far - near) * 0.5)
	var foot := Transform3D(Basis.IDENTITY, Vector3(0.0, -s.half.y, (far + near) * 0.5))
	t.frame = foot
	var brick := paint(cache, "_station_brick", BRICK)
	t.box(brick, Vector3(half.x * 2.0, TALL, half.y * 2.0), Vector3.UP * TALL * 0.5)
	var middle := Vector3(MIDDLE, TALL + NAME, (half.y + PROUD) * 2.0)
	t.box(brick, middle, Vector3.UP * middle.y * 0.5)
	for turn in 4:
		t.frame = foot * Transform3D(Basis(Vector3.UP, turn * PI * 0.5), Vector3.ZERO)
		if turn % 2 == 0:
			_front(t, half, UP if turn == 0 else 0.0, cache)
		else:
			_wing(t, 0.0, half.y * 2.0, half.x, 0.0, cache)
	t.frame = foot
	_top(t, half, cache)
	t.frame = foot.translated_local(Vector3.BACK * half.y)
	_platform(t, half.x, cache)
	var out := t.mesh()
	_letter(out, foot, half, cache)
	return out


static func _mat(
	cache: Dictionary[String, Material], key: String, col: Color, rough := 0.86
) -> Material:
	return ToyMesh.paint(cache, "_station_" + key, col, rough)


## Its name: over the middle on both sides, and on the boards on the platform.
static func _letter(
	out: ArrayMesh, foot: Transform3D, half: Vector2, cache: Dictionary[String, Material]
) -> void:
	var blue := _mat(cache, "blue", BLUE, 0.5)
	for side: float in [0.0, PI]:
		var face := foot * Transform3D(Basis(Vector3.UP, side), Vector3.ZERO)
		var at := Vector3(0.0, TALL + (NAME - LETTERS) * 0.5 + 0.12, half.y + PROUD + 0.08)
		Lettering.onto(out, "BADALONA", LETTERS, 0.08, face.translated_local(at), blue)
	var white := _mat(cache, "dial", DIAL, 0.5)
	for at in _signs(half.x):
		for side: float in [0.0, PI]:
			var board := foot.translated_local(at + Vector3.BACK * half.y)
			board = board * Transform3D(Basis(Vector3.UP, side), Vector3.ZERO)
			var low := Vector3(0.0, -0.18, SIGN.z * 0.5)
			Lettering.onto(out, "BADALONA", 0.36, 0.03, board.translated_local(low), white)


static func _signs(half: float) -> Array[Vector3]:
	var y := UP + ROOF - 0.75
	return [Vector3(-half * 0.55, y, DEEP - 0.7), Vector3(half * 0.55, y, DEEP - 0.7)]


## A long side, facing the frame's +z: a wing, the middle and a wing, the
## floor inside `up` over the frame's.
static func _front(
	t: ToyMesh, half: Vector2, up: float, cache: Dictionary[String, Material]
) -> void:
	var wide := half.x - MIDDLE * 0.5
	for side: float in [-1.0, 1.0]:
		_wing(t, side * (MIDDLE + wide) * 0.5, wide, half.y, up, cache)
	var d := half.y + PROUD
	_stories(t, 0.0, MIDDLE, d, cache)
	for i in BAYS:
		var u := (i - 1) * MIDDLE / BAYS
		_door(t, Vector3(u, up, d), cache)
		_upper(t, u, d, cache)
	if up == 0.0:
		_canopy(t, d, cache)
	_gable(t, d, cache)


## A plain length of wall: windows in bays, `wide` about `mid`.
static func _wing(
	t: ToyMesh, mid: float, wide: float, d: float, up: float, cache: Dictionary[String, Material]
) -> void:
	_stories(t, mid, wide, d, cache)
	for i in BAYS:
		var u := mid + (i - 1) * wide / (BAYS + 0.12)
		_window(t, Vector3(u, GROUND + up * 0.58, d), 1.0, cache)
		_upper(t, u, d, cache)


## A stone foot, a course under each floor, and cut stones up both corners.
static func _stories(
	t: ToyMesh, mid: float, wide: float, d: float, cache: Dictionary[String, Material]
) -> void:
	var cream := _mat(cache, "cream", CREAM)
	t.box(_mat(cache, "stone", STONE), Vector3(wide, 0.7, 0.16), Vector3(mid, 0.35, d + 0.04))
	for y in COURSES:
		t.box(cream, Vector3(wide, 0.24, 0.2), Vector3(mid, y, d + 0.06))
		t.box(cream, Vector3(wide, 0.08, 0.12), Vector3(mid, y - 0.34, d + 0.03))
	for side: float in [-1.0, 1.0]:
		for k in floori((TALL - 0.9) / QUOIN):
			var long := 0.62 if k % 2 == 0 else 0.4
			var u := mid + side * (wide - long) * 0.5
			var size := Vector3(long, QUOIN - 0.05, 0.1)
			t.box(cream, size, Vector3(u, 0.7 + (k + 0.5) * QUOIN, d + 0.03))


static func _upper(t: ToyMesh, u: float, d: float, cache: Dictionary[String, Material]) -> void:
	var cream := _mat(cache, "cream", CREAM)
	_window(t, Vector3(u, FIRST, d), RISE, cache)
	t.box(cream, LIGHT + Vector3(0.36, 0.36, 0.07), Vector3(u, SMALL, d + 0.03))  # coord-ok
	t.box(cream, Vector3(1.36, 0.1, 0.24), Vector3(u, SMALL - 0.62, d + 0.08))  # coord-ok
	t.box(_mat(cache, "pane", PANE, 0.15), LIGHT, Vector3(u, SMALL, d + 0.08))
	t.box(cream, Vector3(0.05, LIGHT.y, 0.05), Vector3(u, SMALL, d + 0.1))


## An arched window in a cream frame, with a sill, a keystone and a fanlight.
static func _window(
	t: ToyMesh, at: Vector3, rise: float, cache: Dictionary[String, Material]
) -> void:
	var cream := _mat(cache, "cream", CREAM)
	var up := 1.5 if rise == 1.0 else 1.72
	_arch(t, cream, at + Vector3(0.0, -1.02, 0.02), 0.72, up, rise)  # coord-ok
	_arch(t, _mat(cache, "pane", PANE, 0.15), at + GLASS, 0.52, up, rise)
	t.box(cream, Vector3(0.06, 1.95, 0.05), at + Vector3(0.0, -0.06, 0.1))  # coord-ok
	for y: float in [-0.4, up - 1.02]:
		t.box(cream, Vector3(1.02, 0.06, 0.05), at + Vector3(0.0, y, 0.1))  # coord-ok
	t.box(cream, Vector3(1.6, 0.12, 0.28), at + Vector3(0.0, -1.08, 0.1))  # coord-ok
	var top := up - 1.02 + 0.62 * rise
	t.box(cream, Vector3(0.22, 0.36, 0.2), at + Vector3(0.0, top, 0.06))  # coord-ok


static func _door(t: ToyMesh, at: Vector3, cache: Dictionary[String, Material]) -> void:
	var green := _mat(cache, "green", GREEN, 0.6)
	_arch(t, _mat(cache, "cream", CREAM), at + Vector3.BACK * 0.02, 0.94, 1.9, 1.0)
	_arch(t, _mat(cache, "pane", PANE, 0.15), at + Vector3.BACK * 0.06, 0.72, 1.9, 1.0)
	for side: float in [-1.0, 1.0]:
		t.box(green, Vector3(0.62, 0.85, 0.06), at + Vector3(side * 0.36, 0.43, 0.1))  # coord-ok
		for edge: float in [0.05, 0.66]:
			t.box(green, Vector3(0.09, 1.9, 0.06), at + Vector3(side * edge, 0.95, 0.1))  # coord-ok
		var spoke := Basis(Vector3.BACK, side * 0.7)
		t.box(green, SPOKE, at + Vector3(-side * 0.21, 2.18, 0.1), spoke)
	t.box(green, Vector3(1.42, 0.12, 0.08), at + Vector3(0.0, 1.92, 0.1))  # coord-ok


## A plate with an arched head: `half` its width, straight up to `spring` over
## its foot, and over that `rise` of a half round.
static func _arch(
	t: ToyMesh, mat: Material, at: Vector3, half: float, spring: float, rise: float
) -> void:
	t.box(mat, Vector3(half * 2.0, spring, 0.1), at + Vector3.UP * spring * 0.5)
	var lying := Basis.from_scale(Vector3(1.0, rise, 1.0)) * Basis(Vector3.RIGHT, PI * 0.5)
	t.cylinder(mat, half, half, 0.1, at + Vector3.UP * spring, 24, lying)


## Glass on iron ribs over the doors to the street.
static func _canopy(t: ToyMesh, d: float, cache: Dictionary[String, Material]) -> void:
	var iron := _mat(cache, "iron", IRON, 0.5)
	var half := MIDDLE * 0.5 - 0.2
	var edge := d + CANOPY
	for k in 10:
		var x := half * (k / 4.5 - 1.0)
		var rib := PackedVector3Array(
			[Vector3(x, CANOPY_Y + 0.3, d), Vector3(x, CANOPY_Y - 0.02, edge)]
		)
		t.tube(iron, rib, 0.028, 5)
	t.box(iron, Vector3(half * 2.0, 0.14, 0.06), Vector3(0.0, CANOPY_Y - 0.04, edge))
	var glass := ToyMesh.cloth(cache, "_station_glass", SKY)
	var roof: Array[Vector3] = [
		Vector3(-half, CANOPY_Y + 0.33, d),
		Vector3(half, CANOPY_Y + 0.33, d),
		Vector3(half, CANOPY_Y + 0.01, edge),
		Vector3(-half, CANOPY_Y + 0.01, edge)
	]
	t.sheet(glass, roof, Vector3.UP)


## The name's wall over the middle, clear of every window, and over it the clock
## in a stepped gable with a round head.
static func _gable(t: ToyMesh, d: float, cache: Dictionary[String, Material]) -> void:
	var cream := _mat(cache, "cream", CREAM)
	var panel := Vector3(MIDDLE - 1.0, NAME - 0.32, 0.1)
	t.box(cream, panel, Vector3(0.0, TALL + NAME * 0.5 + 0.12, d + 0.02))
	var foot := TALL + NAME
	t.box(cream, Vector3(MIDDLE + 0.3, 0.2, 0.5), Vector3(0.0, foot + 0.06, d - 0.05))
	for step in STEPS:
		t.box(cream, Vector3(step.x, 0.44, 0.34), Vector3(0.0, foot + 0.12 + step.y, d - 0.1))
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * (MIDDLE * 0.5 - 0.2), foot + 0.45, d - 0.1)
		t.box(cream, Vector3(0.42, 0.6, 0.36), at)  # coord-ok
		t.ball(cream, 0.2, at + Vector3.UP * 0.45, Vector3.ONE, 10)
	var lying := Basis(Vector3.RIGHT, PI * 0.5)
	var clock := Vector3(0.0, foot + 1.35, d - 0.1)
	t.cylinder(cream, 1.12, 1.12, 0.34, clock, 32, lying)
	t.cylinder(_mat(cache, "iron", IRON, 0.5), 0.8, 0.8, 0.4, clock, 32, lying)
	t.cylinder(_mat(cache, "dial", DIAL, 0.5), 0.72, 0.72, 0.44, clock, 32, lying)
	var iron := _mat(cache, "iron", IRON, 0.5)
	var face := clock + Vector3.BACK * 0.24
	for hour in 12:
		var turned := Basis(Vector3.BACK, hour * TAU / 12.0)
		t.box(iron, Vector3(0.05, 0.13, 0.03), face + turned * Vector3.UP * 0.6, turned)  # coord-ok
	for hand: Vector2 in [Vector2(0.36, -0.9), Vector2(0.54, 0.65)]:
		var turned := Basis(Vector3.BACK, hand.y)
		t.box(iron, Vector3(0.06, hand.x, 0.03), face + turned * Vector3.UP * hand.x * 0.5, turned)


## The wings' cornice on small brackets, a parapet with stubby finials, a flat roof.
static func _top(t: ToyMesh, half: Vector2, cache: Dictionary[String, Material]) -> void:
	var cream := _mat(cache, "cream", CREAM)
	var over := Vector3(half.x * 2.0, 0.0, half.y * 2.0)
	t.box(cream, over + Vector3(0.3, 0.2, 0.3), Vector3.UP * TALL)  # coord-ok
	t.box(cream, over + Vector3(0.46, 0.16, 0.46), Vector3.UP * (TALL + 0.18))  # coord-ok
	var deep := (half.y + PROUD) * 2.0
	t.box(cream, Vector3(MIDDLE + 0.3, 0.3, deep + 0.3), Vector3.UP * (TALL + 0.04))
	var wide := half.x - MIDDLE * 0.5
	for side: float in [-1.0, 1.0]:
		var end := Vector3(side * (half.x - 0.1), TALL + 0.5, 0.0)
		t.box(cream, Vector3(0.2, 0.5, half.y * 2.0 - 0.4), end)
		for wing: float in [-1.0, 1.0]:
			var z := side * (half.y - 0.1)
			var mid := wing * (half.x + MIDDLE * 0.5) * 0.5
			t.box(cream, Vector3(wide, 0.5, 0.2), Vector3(mid, TALL + 0.5, z))
			for k in 3:
				var at := Vector3(wing * (half.x - 0.25 - k * (wide - 0.5) * 0.5), TALL + 0.62, z)
				t.box(cream, Vector3(0.44, 0.72, 0.34), at)  # coord-ok
				t.box(cream, Vector3(0.56, 0.12, 0.44), at + Vector3.UP * 0.4)  # coord-ok
			for k in floori(wide / 0.62):
				var x := wing * (half.x - (k + 0.5) * 0.62)
				t.box(cream, BRACKET, Vector3(x, TALL - 0.18, side * (half.y + 0.08)))
	var roof := _mat(cache, "roof", BRICK.lerp(STONE, 0.4), 0.95)
	t.box(roof, over - Vector3(0.4, -0.06, 0.4), Vector3.UP * (TALL + 0.3))  # coord-ok


## From the wall at z 0 out to the line's own wall: the platform, its iron posts
## with a bracket each way, the roof, two benches and the name on two boards.
static func _platform(t: ToyMesh, half: float, cache: Dictionary[String, Material]) -> void:
	var iron := _mat(cache, "green", GREEN, 0.6)
	var floor_at := Vector3(0.0, UP * 0.5, DEEP * 0.5)
	t.box(_mat(cache, "platform", PLATFORM), Vector3(half * 2.0, UP, DEEP), floor_at)
	var edge := Vector3(half * 2.0, 0.03, 0.14)
	t.box(_mat(cache, "yellow", YELLOW, 0.6), edge, Vector3(0.0, UP, DEEP - 0.2))
	t.box(_mat(cache, "stone", STONE), edge * TACTILE, Vector3(0.0, UP, DEEP - 0.62))
	var over := UP + ROOF
	var out := DEEP - 0.7
	for k in POSTS:
		var x := (half - 0.6) * (k * 2.0 / (POSTS - 1) - 1.0)
		t.cylinder(iron, 0.07, 0.09, ROOF, Vector3(x, UP + ROOF * 0.5, out), 10)
		t.box(iron, Vector3(0.3, 0.3, 0.3), Vector3(x, UP + 0.15, out))  # coord-ok
		t.box(iron, Vector3(0.09, 0.14, DEEP - 0.1), Vector3(x, over + 0.02, DEEP * 0.5))
		for way: float in [-1.0, 1.0]:
			var arm := PackedVector3Array(
				[Vector3(x, over - 0.7, out), Vector3(x + way * 0.6, over - 0.02, out)]
			)
			t.tube(iron, arm, 0.035, 5)
	t.box(iron, Vector3(half * 2.0, 0.16, 0.1), Vector3(0.0, over, out))
	var lean := Basis(Vector3.RIGHT, 0.06)
	var roof := Vector3(half * 2.0, 0.07, DEEP)
	t.box(
		_mat(cache, "sheet", IRON.lerp(SKY, 0.35)),
		roof,
		Vector3(0.0, over + 0.16, DEEP * 0.5),
		lean
	)
	var hem := Vector3(half * 2.0, 0.26, 0.05)
	t.box(_mat(cache, "cream", CREAM), hem, Vector3(0.0, over + 0.02, DEEP - 0.03))
	for at in _signs(half):
		t.box(_mat(cache, "blue", BLUE, 0.5), SIGN, at)
		for way: float in [-1.0, 1.0]:
			var hung := Vector3(way * SIGN.x * 0.4, 0.5, 0.0)
			t.box(iron, Vector3(0.04, 0.5, 0.04), at + hung)  # coord-ok
	for way: float in [-1.0, 1.0]:
		var seat := Vector3(way * half * 0.55, UP + 0.45, 0.55)
		t.box(_mat(cache, "wood", TIMBER), Vector3(2.2, 0.07, 0.42), seat)  # coord-ok
		t.box(_mat(cache, "wood", TIMBER), REST, seat + Vector3(0.0, 0.4, -0.2))  # coord-ok
		for leg: float in [-0.9, 0.9]:
			t.box(iron, Vector3(0.07, 0.42, 0.38), seat + Vector3(leg, -0.22, 0.0))  # coord-ok
