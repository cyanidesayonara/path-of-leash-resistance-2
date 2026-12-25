class_name Sweeper
extends RefCounted
## La Neteja's machine (docs/specs/chases.md) and what it runs over: a stout
## street sweeper with headlamps for eyes and a bristle moustache, the
## bins and bags put out for it and a hired scooter somebody dropped. Modelled
## facing +z, feet at 0. SweeperView has what moves.

## Santtu, 2026-12-25: "a little bit bigger, more imposing": everything below
## times this. Its roof is twice a human's height off the ground.
const BIG := 1.55
const NAME := "NET I POLIT"  # "neat and tidy"
const CREAM := Color("#f3ead8")
const TEAL := Color("#1f9e99")
const DARK := Color("#2b2f38")
const GLASS := Color("#29384a")
const RUBBER := Color("#1c1d20")
const BRISTLE := Color("#7a4a2c")
const BRISTLE_LIT := Color("#a86c3c")
const STEEL := Color("#aab2b8")
const LID := Color("#d9cfba")
const PINK := Color("#c8536a")
const BIN := Color("#5d6a70")
const LIDS: Array[Color] = [
	Color("#f0b429"), Color("#2f7fc1"), Color("#3f9a5a"), Color("#9a6a43"), Color("#e07a3f")
]
const SACKS: Array[Color] = [
	Color("#2c2f36"), Color("#e9e4da"), Color("#4c6fae"), Color("#33363d"), Color("#d98aa0")
]
const HOPPER := Vector3(1.62, 1.3, 1.75)
const HOPPER_AT := Vector3(0.0, 1.34, -0.74)
const BAND := Vector3(1.66, 0.22, 1.79)
const BAND_AT := Vector3(0.0, 1.02, -0.74)
const CHASSIS := Vector3(1.4, 0.34, 3.0)
const CHASSIS_AT := Vector3(0.0, 0.52, -0.05)
const CAB := Vector3(1.5, 0.72, 1.2)
const CAB_AT := Vector3(0.0, 0.98, 0.78)
const ROOF := Vector3(1.56, 0.14, 1.36)
const ROOF_AT := Vector3(0.0, 2.1, 0.76)
const PANE := Vector3(1.34, 0.74, 1.06)
const PANE_AT := Vector3(0.0, 1.68, 0.76)
const POST := Vector3(0.08, 0.76, 0.08)
const POST_AT := Vector3(0.68, 1.68, 1.28)
const MOUTH := Vector3(1.05, 0.26, 0.3)
const MOUTH_AT := Vector3(0.0, 0.36, 1.45)
const SEAT_BACK := Vector3(0.6, 0.6, 0.14)
const SEAT_AT := Vector3(0.0, 1.6, 0.36)
## Where what moves is hung.
const EYE := Vector3(0.44, 1.06, 1.4)
const EYE_R := 0.22
const TASH := Vector3(0.0, 0.72, 1.52)
const DISC := Vector3(0.78, 0.12, 1.5)
const DISC_R := 0.56
const BEACON := Vector3(0.0, 2.26, 0.7)
const PIPE := Vector3(-0.7, 2.25, -1.45)
const JET := Vector3(0.55, 0.4, 1.7)
const AXLES: Array[float] = [0.75, -1.05]
const WHEEL := 0.34
const WHEEL_X := 0.68
const EAR := Vector3(0.8, 1.3, 0.5)
const RIB := Vector3(0.8, 0.3, 0.03)
## Size, then where: a bin's lid, the lid's crown and its handle.
const BIN_LID: Array[Vector3] = [Vector3(0.66, 0.09, 0.68), Vector3(0.0, 0.94, 0.0)]
const BIN_CROWN: Array[Vector3] = [Vector3(0.5, 0.05, 0.5), Vector3(0.0, 1.0, 0.0)]
const BIN_GRIP: Array[Vector3] = [Vector3(0.5, 0.06, 0.07), Vector3(0.0, 0.9, -0.36)]
## Shape, then where: a sack's belly, its bulge and one of the knot's ears.
const SACK_BELLY: Array[Vector3] = [Vector3(1.05, 0.82, 0.98), Vector3(0.0, 0.27, 0.0)]
const SACK_BULGE: Array[Vector3] = [Vector3(1.1, 0.8, 1.0), Vector3(0.14, 0.18, 0.18)]
const SACK_KNOT := Vector3(0.0, 0.6, 0.0)
const SACK_EAR := Vector3(1.1, 0.8, 0.45)
const DECK: Array[Vector3] = [Vector3(0.17, 0.06, 0.75), Vector3(0.0, 0.14, 0.0)]
const STEM: Array[Vector3] = [Vector3(0.0, 0.12, 0.4), Vector3(0.0, 1.05, 0.52)]
const BARS: Array[Vector3] = [Vector3(-0.24, 1.04, 0.5), Vector3(0.24, 1.04, 0.5)]
const TEXT_AT := Vector3(0.835, 1.5, -0.74)


static func body(cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	var cream := ToyMesh.paint(cache, "sw_cream", CREAM, 0.45)
	var teal := ToyMesh.paint(cache, "sw_teal", TEAL, 0.45)
	var dark := ToyMesh.paint(cache, "sw_dark", DARK, 0.8)
	var glass := ToyMesh.paint(cache, "sw_glass", GLASS, 0.1, 0.2)
	var steel := ToyMesh.paint(cache, "sw_steel", STEEL, 0.35, 0.6)
	t.box(dark, CHASSIS, CHASSIS_AT)
	t.box(cream, HOPPER, HOPPER_AT)
	t.box(teal, BAND, BAND_AT)
	t.box(teal, CAB, CAB_AT)
	t.box(glass, PANE, PANE_AT)
	t.box(dark, SEAT_BACK, SEAT_AT)
	t.box(cream, ROOF, ROOF_AT)
	for side: float in [-1.0, 1.0]:
		for z: float in [1.0, 0.2]:
			var post := POST_AT * Vector3(side, 1.0, z)
			t.box(cream, POST, post)
		# the hose from each brush up over the shoulder into the hopper
		var hose := PackedVector3Array()
		for k in 9:
			var f := k / 8.0
			var up := 0.45 + sin(f * PI * 0.62) * 1.2
			hose.append(
				Vector3(side * lerpf(0.72, 0.86, minf(f * 4.0, 1.0)), up, lerpf(1.35, -0.5, f))
			)
		t.tube(dark, hose, 0.085, 8)
		# a mirror like an ear
		var arm := Vector3(side * 0.86, 1.86, 1.32)
		t.ball(teal, 0.13, arm, EAR, 9)
	t.box(dark, MOUTH, MOUTH_AT)
	t.cylinder(steel, 0.05, 0.05, 0.5, PIPE + Vector3.DOWN * 0.25, 8)
	# ribs on the hopper's back door
	for k in 4:
		var rib := HOPPER_AT + Vector3(0.0, -0.36 + k * 0.26, -HOPPER.z * 0.5 - 0.02)
		t.box(teal, BAND * RIB, rib)
	return t.mesh()


static func wheel(cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	var turn := Basis(Vector3.BACK, PI * 0.5)
	var tire := ToyMesh.paint(cache, "sw_tire", RUBBER, 0.9)
	t.cylinder(tire, WHEEL, WHEEL, 0.26, Vector3.ZERO, 16, turn)
	var hub := ToyMesh.paint(cache, "sw_cream", CREAM, 0.45)
	t.cylinder(hub, WHEEL * 0.5, WHEEL * 0.5, 0.28, Vector3.ZERO, 6, turn)
	return t.mesh()


## A disc brush, its bristles splayed, seen from above as it spins.
static func disc(cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	var cap := ToyMesh.paint(cache, "sw_teal", TEAL, 0.45)
	t.cylinder(cap, 0.24, 0.18, 0.14, Vector3.UP * 0.14, 12)
	var two: Array[Material] = [
		ToyMesh.paint(cache, "sw_bristle", BRISTLE, 0.95),
		ToyMesh.paint(cache, "sw_bristle_lit", BRISTLE_LIT, 0.95),
	]
	for k in 26:
		var a := TAU * k / 26.0
		var out := Vector3(cos(a), 0.0, sin(a))
		var over := Vector3(-out.z, 0.0, out.x)
		var tip := out * DISC_R + over * 0.12 + Vector3.DOWN * 0.1
		var root := out * 0.17 + Vector3.UP * 0.1
		var corners: Array[Vector3] = [
			root - over * 0.03, tip - over * 0.07, tip + over * 0.05, root
		]
		t.sheet(two[k % 2], corners, (Vector3.UP + out * 0.4).normalized())
		corners.reverse()
		t.sheet(two[k % 2], corners, (Vector3.DOWN + out * 0.4).normalized())
	return t.mesh()


## The brush it wears under its lamps: two droops of bristle.
static func moustache(cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	var two: Array[Material] = [
		ToyMesh.paint(cache, "sw_bristle", BRISTLE, 0.95),
		ToyMesh.paint(cache, "sw_bristle_lit", BRISTLE_LIT, 0.95),
	]
	for side: float in [-1.0, 1.0]:
		for k in 15:
			var f := k / 14.0
			var root := Vector3(side * lerpf(0.02, 0.66, f), 0.1 - f * f * 0.16, 0.0)
			var long := lerpf(0.34, 0.2, f)
			var way := Vector3(side * lerpf(0.1, 0.75, f), -1.0, 0.24).normalized()
			t.ball(two[k % 2], 0.085, root + way * long * 0.4, Vector3(0.75, long * 7.0, 1.1), 6)
	return t.mesh()


static func eye(cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	var ring := ToyMesh.paint(cache, "sw_steel", STEEL, 0.35, 0.6)
	var face := Basis(Vector3.RIGHT, PI * 0.5)
	t.cylinder(ring, EYE_R * 1.15, EYE_R * 1.15, 0.12, Vector3.BACK * -0.02, 18, face)
	return t.mesh()


## A wheeled bin as the porters leave them out, lid `n`'s color.
static func bin(cache: Dictionary[String, Material], n: int) -> ArrayMesh:
	var t := ToyMesh.new()
	var gray := ToyMesh.paint(cache, "sw_bin", BIN, 0.7)
	var lid := ToyMesh.paint(cache, "sw_lid_%d" % (n % LIDS.size()), LIDS[n % LIDS.size()], 0.55)
	var tire := ToyMesh.paint(cache, "sw_tire", RUBBER, 0.9)
	var walls := PackedVector2Array(
		[Vector2(0.0, 0.06), Vector2(0.33, 0.06), Vector2(0.43, 0.9), Vector2(0.0, 0.9)]
	)
	t.lathe(gray, walls, Vector3.ZERO, 4)
	t.box(lid, BIN_LID[0], BIN_LID[1])
	t.box(lid, BIN_CROWN[0], BIN_CROWN[1])
	t.box(gray, BIN_GRIP[0], BIN_GRIP[1])
	var turn := Basis(Vector3.BACK, PI * 0.5)
	for side: float in [-1.0, 1.0]:
		t.cylinder(tire, 0.11, 0.11, 0.07, Vector3(side * 0.25, 0.11, -0.24), 12, turn)
	return t.mesh()


## A knotted sack.
static func sack(cache: Dictionary[String, Material], n: int) -> ArrayMesh:
	var t := ToyMesh.new()
	var col := SACKS[n % SACKS.size()]
	var skin := ToyMesh.paint(cache, "sw_sack_%d" % (n % SACKS.size()), col, 0.35)
	t.ball(skin, 0.36, SACK_BELLY[1], SACK_BELLY[0], 11)
	t.ball(skin, 0.2, SACK_BULGE[1], SACK_BULGE[0], 8)
	t.cylinder(skin, 0.12, 0.04, 0.14, SACK_KNOT, 7)
	for side: float in [-1.0, 1.0]:
		t.ball(skin, 0.07, Vector3(side * 0.08, 0.7, 0.0), SACK_EAR, 6)
	return t.mesh()


## A hired scooter, lying where it was dropped.
static func scooter(cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	var paint := ToyMesh.paint(cache, "sw_hire", PINK, 0.4)
	var dark := ToyMesh.paint(cache, "sw_dark", DARK, 0.8)
	var tire := ToyMesh.paint(cache, "sw_tire", RUBBER, 0.9)
	t.frame = Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.UP * 0.1)
	t.box(dark, DECK[0], DECK[1])
	t.tube(paint, PackedVector3Array(STEM), 0.035, 8)
	t.tube(dark, PackedVector3Array(BARS), 0.025, 6)
	var turn := Basis(Vector3.BACK, PI * 0.5)
	for z: float in [-0.45, 0.45]:
		t.cylinder(tire, 0.12, 0.12, 0.05, Vector3(0.0, 0.12, z), 14, turn)
	return t.mesh()


static func letters(on: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		var text := Label3D.new()
		text.text = NAME
		var face := FontVariation.new()
		face.base_font = ThemeDB.fallback_font
		face.variation_embolden = 0.9
		text.font = face
		text.font_size = 96
		text.pixel_size = 0.0022
		text.outline_size = 0
		text.modulate = TEAL
		text.double_sided = false
		text.rotation.y = side * PI * 0.5
		text.position = TEXT_AT * Vector3(side, 1.0, 1.0)
		text.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		on.add_child(text)
