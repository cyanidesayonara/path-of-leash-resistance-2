class_name BikeDocks
extends RefCounted
## Where the bikes stand (docs/specs/barri-style.md, Street furniture): the
## city's shared red ones, the metropolitan ones of the towns round it, red
## with a blue basket and a blue cover over the back wheel, or a plain rack of
## the neighbors' own. One mesh, inside its solid's box, front wheels to -z.

const SHARES := ["city", "metro", "rack"]
const RED := Color("#c23a32")
const METRO_RED := Color("#d8322b")
const METRO_BLUE := Color("#2b2f86")
const DOCK := Color("#33363b")
const STEEL := Color("#9a9fa3")
const RUBBER := Color("#1d1f21")
const SPOKES := Color("#7d8285")
const OWN: Array[Color] = [Color("#3f7a86"), Color("#d8d2c4"), Color("#5f7a4a"), Color("#c98a3a")]
const SLOTS := 5
const EMPTY := 3  # the slot left without a bike
const WHEEL := 0.32  # m
const FRONT := -0.5  # m, the wheels' places along the bike
const REAR := 0.52
## Part sizes in meters.
const LEG := Vector3(0.1, 0.72, 0.1)
## The metropolitan terminal: a blue slab as wide as its name, banded in red.
const TERMINAL := Vector3(0.56, 1.0, 0.18)
const BAND := Vector3(0.58, 0.12, 0.2)
const BAND_UP := 0.2  # m over its middle
const SADDLE := Vector3(0.15, 0.06, 0.25)
const PLATE := Vector3(0.34, 0.38, 0.03)
const SIGN := Color("#2f5fa8")


static func mesh(half: Vector3, share: String, cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * half.y)
	var steel := ToyMesh.paint(cache, "bike_steel", STEEL, 0.45, 0.5)
	var dark := ToyMesh.paint(cache, "metro_dock", DOCK, 0.6)
	var span := (half.x * 2.0 - 1.2) / (SLOTS - 1)
	for i in SLOTS:
		var x := -half.x + 0.85 + i * span
		if share == "rack":
			var hoop := PackedVector3Array()
			for k in 9:
				var a := PI * k / 8.0
				hoop.append(Vector3(x + 0.2, 0.42 + 0.33 * sin(a), FRONT - 0.32 * cos(a)))
			hoop.insert(0, Vector3(x + 0.2, 0.0, FRONT - 0.32))
			hoop.append(Vector3(x + 0.2, 0.0, FRONT + 0.32))
			t.tube(steel, hoop, 0.025, 7)
		elif share == "metro":
			_metro_dock(t, Vector3(x + 0.2, 0.0, FRONT - 0.02), cache)
		if i != EMPTY:
			_bike(t, x, share, i, cache)
	if share == "city":
		var back := -half.z + 0.1
		t.box(steel, Vector3(half.x * 2.0 - 0.5, 0.08, 0.1), Vector3(0.15, 0.72, back))
		for x: float in [-half.x + 0.55, half.x - 0.2]:
			t.box(steel, LEG, Vector3(x, 0.36, back))
	if share == "rack":
		# a rail through the hoops, and the parking sign at its end
		t.box(steel, Vector3(half.x * 2.0, 0.05, 0.06), Vector3(0.0, 0.03, FRONT))
		var sign_at := Vector3(-half.x + 0.17, half.y * 2.0 - 0.2, FRONT)
		var blue := ToyMesh.paint(cache, "bike_sign", SIGN, 0.5)
		t.tube(steel, PackedVector3Array([Vector3(sign_at.x, 0.0, FRONT), sign_at]), 0.03, 7)
		t.box(blue, PLATE, sign_at + Vector3.BACK * 0.04)
	elif share == "city":
		var red := ToyMesh.paint(cache, "bike_city", RED, 0.45)
		var at := Vector3(-half.x + 0.16, half.y, -half.z + 0.14)
		t.box(red, Vector3(0.28, half.y * 2.0, 0.24), at)
	else:
		var at := _terminal(half) + Vector3.UP * half.y
		var tall := half.y * 2.0
		t.box(
			ToyMesh.paint(cache, "bike_blue", METRO_BLUE, 0.45), TERMINAL * Vector3(1, tall, 1), at
		)
		t.box(ToyMesh.paint(cache, "bike_metro", METRO_RED, 0.45), BAND, at + Vector3.UP * BAND_UP)
		t.box(dark, BAND, Vector3(at.x, 0.06, at.z))
	return t.mesh()


## The name on the terminal: "amb gos" is "with a dog".
static func dress(node: Node3D, s: Solid, style: BarriStyle) -> void:
	if style.bikes != "metro":
		return
	var text := Label3D.new()
	text.name = "Sign"
	text.text = "AmbiGos"
	var face := FontVariation.new()
	face.base_font = ThemeDB.fallback_font
	face.variation_embolden = 0.9
	text.font = face
	text.font_size = 96
	text.outline_size = 0
	text.pixel_size = 0.00125
	text.modulate = PlazaFurniture.CREAM
	text.shaded = true
	text.double_sided = false
	text.position = _terminal(s.half) + Vector3(0.0, 0.4, TERMINAL.z * 0.5 + 0.006)
	text.visibility_range_end = GreyboxBuilder.RANGE_LOOSE
	text.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(text)


## Its middle, from the middle of the solid.
static func _terminal(half: Vector3) -> Vector3:
	return Vector3(TERMINAL.x * 0.5 + 0.01 - half.x, 0.0, BAND.z * 0.5 + 0.01 - half.z)


## A round dock, leaning toward the wheel it holds, with a blue cap.
static func _metro_dock(t: ToyMesh, foot: Vector3, cache: Dictionary[String, Material]) -> void:
	var lean := Basis(Vector3.RIGHT, 0.16)
	var parts: Array[Array] = [
		[ToyMesh.paint(cache, "metro_dock", DOCK, 0.6), 0.09, 0.62, 0.31],
		[ToyMesh.paint(cache, "bike_steel", STEEL, 0.45, 0.5), 0.093, 0.08, 0.65],
		[ToyMesh.paint(cache, "bike_blue", METRO_BLUE, 0.45), 0.085, 0.03, 0.7],
	]
	for part in parts:
		var paint: Material = part[0]
		var r: float = part[1]
		var tall: float = part[2]
		var up: float = part[3]
		t.cylinder(paint, r, r, tall, foot + lean.y * up, 12, lean)


static func _bike(
	t: ToyMesh, x: float, share: String, n: int, cache: Dictionary[String, Material]
) -> void:
	var look := METRO_RED if share == "metro" else RED
	var key := "bike_" + share
	if share == "rack":
		look = OWN[n % OWN.size()]
		key += str(n % OWN.size())
	var frame := ToyMesh.paint(cache, key, look, 0.45)
	var steel := ToyMesh.paint(cache, "bike_steel", STEEL, 0.45, 0.5)
	var rubber := ToyMesh.paint(cache, "bike_rubber", RUBBER, 0.85)
	var spokes := ToyMesh.paint(cache, "bike_spokes", SPOKES, 0.6, 0.3)
	var flat := Basis(Vector3.BACK, PI * 0.5)
	for z: float in [FRONT, REAR]:
		var ring := PackedVector2Array()
		for k in 7:
			var a := TAU * k / 6.0
			ring.append(Vector2(WHEEL - 0.028 + 0.026 * cos(a), 0.024 * sin(a)))
		var hub := Vector3(x, WHEEL, z)
		t.lathe(rubber, ring, hub, 18, flat)
		for k in 4:
			var turn := Basis(Vector3.RIGHT, PI * k / 4.0)
			t.box(spokes, Vector3(0.008, WHEEL * 1.8, 0.012), hub, turn)
	# a low frame to step through: head tube, one stout down tube, seat tube
	var low := Vector3(x, 0.3, 0.06)
	var head := Vector3(x, 0.8, -0.32)
	var seat := Vector3(x, 0.78, 0.24)
	t.tube(frame, PackedVector3Array([head, low, seat]), 0.036, 7)
	t.tube(frame, PackedVector3Array([low, Vector3(x, WHEEL, REAR)]), 0.022, 6)
	for side: float in [-0.045, 0.045]:
		var fork := Vector3(x + side, WHEEL, FRONT)
		t.tube(frame, PackedVector3Array([head + Vector3.DOWN * 0.08, fork]), 0.014, 5)
	t.tube(steel, PackedVector3Array([head, Vector3(x, 1.02, -0.26)]), 0.017, 6)
	t.tube(steel, _bars(x), 0.014, 5)
	t.box(rubber, SADDLE, Vector3(x, 0.87, 0.27))
	if share == "metro":
		_cover(t, x, ToyMesh.paint(cache, "bike_blue", METRO_BLUE, 0.45))
	elif share == "city":
		_guard(t, x, frame, 0.06)
	if share != "rack" or n % 2 == 0:
		var bin := "bike_blue" if share == "metro" else key
		var tint := METRO_BLUE if share == "metro" else look
		_basket(t, x, ToyMesh.paint(cache, bin, tint, 0.5))


static func _bars(x: float) -> PackedVector3Array:
	return PackedVector3Array(
		[
			Vector3(x - 0.25, 1.05, -0.12),
			Vector3(x - 0.12, 1.02, -0.26),
			Vector3(x + 0.12, 1.02, -0.26),
			Vector3(x + 0.25, 1.05, -0.12),
		]
	)


## The metropolitan bike's mark: a big blue shell over the back wheel's top.
static func _cover(t: ToyMesh, x: float, blue: Material) -> void:
	var rim := WHEEL + 0.045
	for side: float in [-1.0, 1.0]:
		var hub := Vector3(x + side * 0.05, WHEEL, REAR)
		for k in 6:
			var a := deg_to_rad(-6.0 + 32.0 * k)
			var b := deg_to_rad(-6.0 + 32.0 * (k + 1))
			var p := hub + Vector3(0.0, sin(a), cos(a)) * minf(rim, _reach(a))
			var q := hub + Vector3(0.0, sin(b), cos(b)) * minf(rim, _reach(b))
			var corners: Array[Vector3] = [hub, p, q, hub]
			t.sheet(blue, corners, Vector3.RIGHT * side)
	_guard(t, x, blue, 0.11)


## A strip `wide` bent round the back wheel's top.
static func _guard(t: ToyMesh, x: float, paint: Material, wide: float) -> void:
	var rim := WHEEL + 0.045
	for k in 6:
		var a := deg_to_rad(-6.0 + 32.0 * (k + 0.5))
		var out := Vector3(0.0, sin(a), cos(a))
		var at := Vector3(x, WHEEL, REAR) + out * (rim - 0.012)
		t.box(paint, Vector3(wide, 0.02, rim * 0.57), at, Basis(Vector3.RIGHT, PI * 0.5 - a))


## How far the shell may go out at `a` before it leaves the solid's box.
static func _reach(a: float) -> float:
	return 0.36 / maxf(cos(a), 0.1)


## A wire basket ahead of the bars, open at the top.
static func _basket(t: ToyMesh, x: float, paint: Material) -> void:
	for k in 3:
		var y := 0.74 + k * 0.1
		var wide := 0.13 + k * 0.015
		var loop := PackedVector3Array(
			[
				Vector3(x - wide, y, -0.38),
				Vector3(x - wide, y, -0.62 - k * 0.02),
				Vector3(x + wide, y, -0.62 - k * 0.02),
				Vector3(x + wide, y, -0.38),
			]
		)
		t.tube(paint, loop, 0.011, 5)
	for side: float in [-0.13, -0.045, 0.045, 0.13]:
		var wire := PackedVector3Array(
			[
				Vector3(x + side, 0.74, -0.38),
				Vector3(x + side, 0.74, -0.62),
				Vector3(x + side * 1.2, 0.96, -0.66)
			]
		)
		t.tube(paint, wire, 0.01, 5)
