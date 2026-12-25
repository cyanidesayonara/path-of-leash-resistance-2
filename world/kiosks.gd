class_name Kiosks
extends RefCounted
## The plaza's news kiosk, the beach's plank hut and the clock tower's foot
## (docs/specs/barri-style.md, Street furniture): bodies inside the solid's
## box, roofs and awnings over a standing human. PlazaFurniture picks one.

## News, ice cream, newsstand: what the city's kiosks say.
const SIGNS: Array[String] = ["PREMSA", "GELATS", "QUIOSC"]
const BOARD := Color("#2f5f7a")
const POSTER := Vector3(0.04, 1.3, 0.92)
const POSTER_ART := Vector3(0.02, 0.72, 0.78)
const COVER := Vector3(0.18, 0.26, 0.02)
const TOWER_DOOR := Vector3(0.8, 1.7, 0.06)
const SIGN_BOARD := Vector3(1.9, 0.38, 0.05)
const FRONT_POST := 0.1  # m, a kiosk's corner posts
const COUNTER := 1.02  # m above its foot
const LINTEL := 2.02  # m, top of a kiosk's opening
const AWNING_DROP := 0.18  # m, never below a standing human


## A news kiosk: panelled in the barri's shutter colour, a counter under a
## lit opening, racks of covers inside and posters on the ends. On the
## beach the same box is a plank hut with bottles on the shelf.
static func body(
	t: ToyMesh, half: Vector3, beach: bool, style: BarriStyle, cache: Dictionary[String, Material]
) -> void:
	var w := half.x * 2.0
	var d := half.z * 2.0
	var y0 := -half.y
	var shutter := style.shutters[0].darkened(0.12)
	var wall: Material = ToyMesh.paint(cache, "_kiosk_body", shutter, 0.62)
	var frame: Material = ToyMesh.paint(cache, "_kiosk_frame", shutter.darkened(0.24), 0.55)
	if beach:
		wall = ToyMesh.paint(cache, "_timber", PlazaFurniture.TIMBER, 0.85)
		frame = ToyMesh.paint(cache, "_timber_pale", PlazaFurniture.TIMBER_PALE, 0.82)
	var dark := ToyMesh.paint(cache, "_kiosk_dark", PlazaFurniture.DARK, 0.9)
	var counter := ToyMesh.paint(cache, "_marble", PlazaFurniture.MARBLE, 0.45)
	var p := FRONT_POST
	t.box(dark, Vector3(w - 0.06, 0.12, d - 0.06), Vector3(0, y0 + 0.06, 0))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			t.box(
				frame,
				Vector3(p, half.y * 2.0 - 0.12, p),
				Vector3(sx * (half.x - p * 0.5), 0.06, sz * (half.z - p * 0.5))
			)
	# the walls: a solid back and ends, the front open above the counter
	var low := COUNTER - 0.12
	var low_y := y0 + 0.12 + low * 0.5
	var full := half.y * 2.0 - 0.16
	if beach:
		_planks(t, wall, frame, w - p, low, Vector3(0, low_y, half.z - 0.07), Basis.IDENTITY)
		_planks(t, wall, frame, w - p, full, Vector3(0, 0.04, -half.z + 0.07), Basis.IDENTITY)
		for sx: float in [-1.0, 1.0]:
			var side := Basis(Vector3.UP, PI * 0.5)
			_planks(t, wall, frame, d - p, full, Vector3(sx * (half.x - 0.07), 0.04, 0), side)
	else:
		t.box(wall, Vector3(w - p, low, 0.08), Vector3(0, low_y, half.z - 0.08))
		t.box(wall, Vector3(w - p, full, 0.08), Vector3(0, 0.04, -half.z + 0.08))
		for k in 3:  # raised panels under the counter
			var x := (float(k) - 1.0) * (w - 0.3) / 3.0
			t.box(
				frame, Vector3(w / 3.0 - 0.2, low - 0.24, 0.05), Vector3(x, low_y, half.z - 0.045)
			)
		for sx: float in [-1.0, 1.0]:
			t.box(wall, Vector3(0.08, full, d - p), Vector3(sx * (half.x - 0.08), 0.04, 0))
			t.box(
				ToyMesh.paint(cache, "_poster_frame", PlazaFurniture.CREAM, 0.6),
				POSTER,
				Vector3(sx * (half.x - 0.035), y0 + 1.35, 0)
			)
			_poster(t, sx * (half.x - 0.012), y0 + 1.35, sx, cache)
	t.box(counter, Vector3(w - 0.04, 0.06, 0.42), Vector3(0, y0 + COUNTER, half.z - 0.22))
	# the inside: dark, with two shelves
	t.box(dark, Vector3(w - 0.2, LINTEL - COUNTER, 0.04), Vector3(0, y0 + 1.52, -half.z + 0.42))
	for row in 2:
		var y := y0 + COUNTER + 0.14 + float(row) * 0.42
		t.box(frame, Vector3(w - 0.24, 0.03, 0.26), Vector3(0, y, -half.z + 0.56))
		if beach:
			_bottles(t, w, y + 0.015, -half.z + 0.56, row, cache)
		else:
			_covers(t, w, y + 0.015, -half.z + 0.56, row, cache)
	if not beach:  # the morning's papers, stacked on the counter
		var paper := ToyMesh.paint(cache, "_newsprint", PlazaFurniture.CREAM, 0.9)
		for k in 3:
			var x := -0.75 + float(k) * 0.42
			var turn := Basis(Vector3.UP, 0.08 * (float(k) - 1.0))
			t.box(
				paper,
				Vector3(0.3, 0.05 + 0.03 * float(k), 0.24),
				Vector3(x, y0 + COUNTER + 0.06 + 0.015 * float(k), half.z - 0.2),
				turn
			)
	# the fascia the sign sits on
	var fh := half.y * 2.0 - LINTEL - 0.08
	t.box(frame, Vector3(w - 0.02, fh, d - 0.02), Vector3(0, half.y - 0.08 - fh * 0.5, 0))
	t.box(counter, Vector3(w, 0.08, d), Vector3(0, half.y - 0.04, 0))


## A wall of upright boards in two tones, centred on `at`.
static func _planks(
	t: ToyMesh, a: Material, b: Material, w: float, h: float, at: Vector3, rot: Basis
) -> void:
	var n := maxi(3, roundi(w / 0.19))
	var step := w / float(n)
	for k in n:
		var x := -w * 0.5 + (float(k) + 0.5) * step
		t.box(b if k % 3 == 1 else a, Vector3(step - 0.015, h, 0.06), at + rot.x * x, rot)


static func _covers(
	t: ToyMesh, w: float, y: float, z: float, row: int, cache: Dictionary[String, Material]
) -> void:
	var lean := Basis(Vector3.RIGHT, -0.2)
	for k in 9:
		var i := (k * 5 + row * 2) % PlazaFurniture.PRINT.size()
		var x := -w * 0.5 + 0.24 + float(k) * (w - 0.48) / 8.0
		t.box(
			ToyMesh.paint(cache, "_print_%d" % i, PlazaFurniture.PRINT[i], 0.7),
			COVER,
			Vector3(x, y + 0.13, z + 0.05),
			lean
		)


static func _bottles(
	t: ToyMesh, w: float, y: float, z: float, row: int, cache: Dictionary[String, Material]
) -> void:
	for k in 11:
		var i := (k * 3 + row) % PlazaFurniture.PRINT.size()
		var x := -w * 0.5 + 0.22 + float(k) * (w - 0.44) / 10.0
		t.lathe(
			ToyMesh.paint(cache, "_glass_%d" % i, PlazaFurniture.PRINT[i].darkened(0.15), 0.18),
			PackedVector2Array(
				[
					Vector2(0.036, 0),
					Vector2(0.036, 0.15),
					Vector2(0.014, 0.2),
					Vector2(0.014, 0.27),
					Vector2(0, 0.27)
				]
			),
			Vector3(x, y, z),
			7
		)


## A concert bill on the kiosk's end: blocks of colour and lines of type.
static func _poster(
	t: ToyMesh, x: float, y: float, side: float, cache: Dictionary[String, Material]
) -> void:
	var ink := ToyMesh.paint(cache, "_kiosk_dark", PlazaFurniture.DARK, 0.9)
	var i := 0 if side < 0.0 else 2
	var field := ToyMesh.paint(cache, "_print_%d" % i, PlazaFurniture.PRINT[i], 0.7)
	var sun := ToyMesh.paint(cache, "_print_1", PlazaFurniture.PRINT[1], 0.7)
	t.box(field, POSTER_ART, Vector3(x, y + 0.18, 0))
	t.cylinder(sun, 0.2, 0.2, 0.022, Vector3(x, y + 0.24, 0.08), 16, Basis(Vector3.BACK, PI * 0.5))
	for k in 3:
		var long := 0.66 - 0.16 * float(k)
		t.box(ink, Vector3(0.02, 0.05, long), Vector3(x, y - 0.3 - 0.1 * float(k), 0))


## The Torre del Rellotge's foot: stone courses and an iron door.
static func tower_base(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var stone := ToyMesh.paint(cache, "_tower_block", PlazaFurniture.LIMESTONE.lightened(0.15), 0.9)
	var trim := ToyMesh.paint(cache, "_tower_kerb", PlazaFurniture.LIMESTONE, 0.92)
	var iron := ToyMesh.paint(cache, "_pf_iron", PlazaFurniture.IRON, 0.5, 0.35)
	t.box(trim, Vector3(half.x * 2.0, 0.3, half.z * 2.0), Vector3(0, -half.y + 0.15, 0))
	var courses := 5
	var h := (half.y * 2.0 - 0.5) / float(courses)
	for k in courses:
		var inset := 0.08 + 0.03 * float(k % 2)
		t.box(
			stone,
			Vector3(half.x * 2.0 - inset, h - 0.015, half.z * 2.0 - inset),
			Vector3(0, -half.y + 0.3 + (float(k) + 0.5) * h, 0)
		)
	t.box(trim, Vector3(half.x * 2.0, 0.2, half.z * 2.0), Vector3(0, half.y - 0.1, 0))
	t.box(iron, TOWER_DOOR, Vector3(0, -half.y + 1.15, half.z - 0.04))


## The kiosk's roof, striped awning, sign and lamp.
static func roof_over(
	node: Node3D, s: Solid, beach: bool, style: BarriStyle, cache: Dictionary[String, Material]
) -> void:
	var half := s.half
	var t := ToyMesh.new()
	if beach:
		_thatch(t, half, cache)
		var board := ToyMesh.paint(cache, "_sign_board", BOARD, 0.7)
		t.box(board, SIGN_BOARD, Vector3(0, half.y + 0.36, half.z + 0.29))
	else:
		var roof := ToyMesh.paint(cache, "_kiosk_roof", style.shutters[0].darkened(0.4), 0.5)
		var trim := ToyMesh.paint(cache, "_marble", PlazaFurniture.MARBLE, 0.45)
		var eave := Vector3(half.x * 2.0 + 0.24, 0.07, half.z * 2.0 + 0.24)
		t.box(trim, eave, Vector3(0, half.y + 0.035, 0))
		_hip(t, roof, half.x + 0.06, half.z + 0.06, 0.5, 0.42, half.y + 0.07)
	var stripe := style.shutters[0] if not beach else PlazaFurniture.PRINT[2]
	var cloth := ToyMesh.cloth(cache, "_awning_a", stripe.lightened(0.08))
	var pale := ToyMesh.cloth(cache, "_awning_b", PlazaFurniture.CREAM)
	var out := 0.95
	var high := -half.y + LINTEL + 0.17
	var low := -half.y + HumanSim.HEIGHT + AWNING_DROP + 0.12
	var n := 12
	var w := half.x * 2.0 - 0.06
	for k in n:
		var x0 := -w * 0.5 + w * float(k) / n
		var x1 := x0 + w / n
		var mat := cloth if k % 2 == 0 else pale
		var a := Vector3(x0, high, half.z)
		var b := Vector3(x1, high, half.z)
		var c := Vector3(x1, low, half.z + out)
		var e := Vector3(x0, low, half.z + out)
		var up := (e - a).cross(b - a).normalized()
		t.sheet(mat, [a, b, c, e], up)
		# the valance, cut to a point
		var mid := Vector3((x0 + x1) * 0.5, low - 0.12, half.z + out)
		t.sheet(mat, [e, c, c + Vector3.DOWN * 0.06, mid], Vector3.BACK)
		t.sheet(mat, [e, mid, e + Vector3.DOWN * 0.06, e], Vector3.BACK)
	var iron := ToyMesh.paint(cache, "_pf_iron", PlazaFurniture.IRON, 0.5, 0.35)
	for sx: float in [-1.0, 1.0]:
		var x := sx * (w * 0.5 - 0.04)
		t.tube(
			iron,
			PackedVector3Array([Vector3(x, low - 0.02, half.z), Vector3(x, low, half.z + out)]),
			0.014
		)
	t.tube(
		iron,
		PackedVector3Array(
			[Vector3(-w * 0.5, low, half.z + out), Vector3(w * 0.5, low, half.z + out)]
		),
		0.016
	)
	var top := MeshInstance3D.new()
	top.name = "Top"
	top.mesh = t.mesh()
	top.visibility_range_end = GreyboxBuilder.RANGE_LARGE
	node.add_child(top)
	var sells := SIGNS[absi(s.id.hash()) % SIGNS.size()]
	if s.id.begins_with("churro"):
		sells = "XURROS"
	elif s.id.begins_with("ticket"):
		sells = "ENTRADES"
	node.add_child(_sign(half, beach, sells))
	var lamp := MeshInstance3D.new()
	lamp.name = "Lamp"
	var tube := BoxMesh.new()
	tube.size = Vector3(half.x * 1.4, 0.04, 0.08)
	lamp.mesh = tube
	lamp.material_override = StreetFurniture.lamp_glass()
	lamp.position = Vector3(0.0, -half.y + LINTEL - 0.04, half.z - 0.3)
	lamp.visibility_range_end = GreyboxBuilder.RANGE_SMALL
	node.add_child(lamp)


## What it sells, lettered on the fascia.
static func _sign(half: Vector3, beach: bool, sells: String) -> Label3D:
	var text := Label3D.new()
	text.name = "Sign"
	text.text = "XIRINGUITO" if beach else sells
	# the game's own face, set as the fallback by the theme, made heavier
	var face := FontVariation.new()
	face.base_font = ThemeDB.fallback_font
	face.variation_embolden = 0.9
	text.font = face
	text.font_size = 96
	text.outline_size = 0
	text.pixel_size = 0.0024
	text.modulate = PlazaFurniture.CREAM
	text.shaded = true
	text.double_sided = false
	text.position = Vector3(0.0, half.y - 0.21, half.z + 0.005)
	if beach:  # the straw hides the fascia: a board on the roof instead
		text.position = Vector3(0.0, half.y + 0.36, half.z + 0.32)
	text.visibility_range_end = GreyboxBuilder.RANGE_LOOSE
	text.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return text


## A hipped roof: a rectangle at `y` rising `rise` to a ridge `share` of
## its length.
static func _hip(
	t: ToyMesh, mat: Material, hx: float, hz: float, rise: float, share: float, y: float
) -> void:
	var r := hx * share
	var e: Array[Vector3] = [
		Vector3(-hx, y, hz), Vector3(hx, y, hz), Vector3(hx, y, -hz), Vector3(-hx, y, -hz)
	]
	var a := Vector3(-r, y + rise, 0)
	var b := Vector3(r, y + rise, 0)
	t.sheet(mat, [e[0], e[1], b, a], Vector3(0, hz, rise).normalized())
	t.sheet(mat, [e[2], e[3], a, b], Vector3(0, hz, -rise).normalized())
	t.sheet(mat, [e[1], e[2], b, b], Vector3(rise, hx - r, 0).normalized())
	t.sheet(mat, [e[3], e[0], a, a], Vector3(-rise, hx - r, 0).normalized())
	t.tube(mat, PackedVector3Array([a, b]), 0.04)


## Two tiers of straw over the beach hut, ragged at the eaves.
static func _thatch(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	for tier in 2:
		var k := float(tier)
		var straw := ToyMesh.paint(
			cache,
			"_straw_%d" % tier,
			PlazaFurniture.STRAW.lightened(0.1 * k).darkened(0.12 * (1.0 - k)),
			0.98
		)
		var y := half.y + 0.02 + 0.26 * k
		var hx := half.x + 0.34 - 0.42 * k
		var hz := half.z + 0.34 - 0.36 * k
		_hip(t, straw, hx, hz, 0.62 - 0.1 * k, 0.45, y)
		var n := 26
		for i in n:  # the fringe, tuft by tuft
			var f := (float(i) + 0.5) / n
			var drop := 0.13 + 0.05 * float((i * 7) % 5) / 4.0
			for side: float in [-1.0, 1.0]:
				t.box(
					straw,
					Vector3(hx * 2.0 / n - 0.012, drop, 0.05),
					Vector3(-hx + f * hx * 2.0, y - drop * 0.4, side * hz)
				)
				if i % 2 == 0:
					t.box(
						straw,
						Vector3(0.05, drop, hz * 4.0 / n - 0.012),
						Vector3(side * hx, y - drop * 0.4, -hz + f * hz * 2.0)
					)
