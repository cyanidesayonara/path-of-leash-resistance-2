class_name PortTown
extends RefCounted
## The Barceloneta's own sights (docs/specs/barceloneta.md), sculpted: the
## brick warehouse on the harbor, the fishermen's clock tower, the cable car's
## tower, the market under its bent roof; and in the water and on the sand the
## boats, the leaning cubes and the golden fish. Buildings are modelled in
## their node's frame with their feet on its floor.

const PALAU := "barc_palau_mar"
const CLOCK := "barc_rellotge"
const CABLE := "barc_torre_mar"
const MARKET := "barc_mercat"
const KINDS: Array[String] = ["sail_boat", "beached_boat", "star_cubes", "golden_fish"]
const WALLS := 0.5  # share of the parcel's height its walls surely fill
const BRICK := Color("#a9644a")
const TRIM := Color("#e2cfae")
const STONE := Color("#cdb990")
const TILE := Color("#a35d43")
const DARK := Color("#2b323b")
const IRON := Color("#8b9498")
const RUST := Color("#7a4f3a")
const CABIN := Color("#c23b2e")
const WHITE := Color("#eef0ec")
const GOLD := Color("#d29a45")
const WOOD := Color("#a9835a")
const GLASS := Color("#7ea3ad")
const PANEL := Color("#27405e")
const LEDGE := 1.1  # m, the foot of the market's glass
const LAMP := Color("#ffe6a8")
const STALLS: Array[Color] = [
	Color("#c94b36"), Color("#e6b63c"), Color("#5f9a4b"), Color("#e08a3a")
]
const HULLS: Array[Color] = [Color("#eef0ec"), Color("#2f5f7a"), Color("#e8e2d4"), Color("#a5483a")]
const TOWER_TOP := 40.0  # m, the cable car's landing
const NECK := 1.9  # m from its middle to a leg up there
const CUBES := 4
const SIGN_AT := 4.3  # m, the foot of the market's name


static func is_part(id: String) -> bool:
	return id in [PALAU, CLOCK, CABLE, MARKET]


static func mesh(s: Solid, cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * s.half.y)
	match s.id:
		PALAU:
			t.frame.basis = Basis(Vector3.UP, -PI * 0.5)  # its front is on the water
			_palau(t, Vector3(s.half.z, s.half.y, s.half.x), cache)
		CLOCK:
			_clock(t, s.half, cache)
		CABLE:
			_cable(t, s.half, cache)
		MARKET:
			_market(t, s.half, cache)
			var hall := t.mesh()
			var over := Vector3(-s.half.x - 0.1, SIGN_AT - s.half.y, 0.0)
			var stand := Transform3D(Basis(Vector3.UP, -PI * 0.5), over)
			Lettering.onto(hall, "MERCAT", 0.9, 0.12, stand, _paint(cache, "cabin", CABIN))
			return hall
	return t.mesh()


static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if not s.kind.id in KINDS:
		return null
	var hull := absi(s.id.hash()) % HULLS.size()
	var key := "port %s %d" % [s.kind.id, hull if s.kind.id.ends_with("boat") else 0]
	if not meshes.has(key):
		var t := ToyMesh.new()
		t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * s.half.y)
		match s.kind.id:
			"sail_boat":
				_sail_boat(t, s.half, hull, cache)
			"beached_boat":
				_beached(t, s.half, hull, cache)
			"star_cubes":
				_cubes(t, s.half, cache)
			"golden_fish":
				_fish(t, s.half, cache)
		meshes[key] = t.mesh()
	return meshes[key]


static func _paint(
	cache: Dictionary[String, Material], label: String, col: Color, rough := 0.85
) -> Material:
	return ToyMesh.paint(cache, "_port_" + label, col, rough)


# --- the harbor's buildings -------------------------------------------------


## The warehouse: brick, four floors of arched windows, an arcade on the quay
## and a tiled roof with a ridge.
static func _palau(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var brick := _paint(cache, "brick", BRICK, 0.95)
	var trim := _paint(cache, "trim", TRIM)
	var tile := _paint(cache, "tile", TILE, 0.95)
	var high := half.y * 2.0
	var long := half.x * 2.0
	t.box(brick, Vector3(long, high, half.z * 2.0), Vector3.UP * high * 0.5)
	var pitch := half.z * 1.08
	for side: float in [-1.0, 1.0]:
		var tilt := Basis(Vector3.RIGHT, side * 0.36)
		var at := Vector3(0.0, high + 1.7, side * half.z * 0.5)
		t.box(tile, Vector3(long + 0.6, 0.3, pitch), at, tilt)
	for side: float in [-1.0, 1.0]:  # the gable ends, stepped in behind the tiles
		for k in 4:
			var wide := half.z * 2.0 * (1.0 - 0.24 * k) - 0.5
			var at := Vector3(side * (half.x - 0.2), high + 0.42 + 0.84 * k, 0.0)
			t.box(brick, Vector3(0.36, 0.86, wide), at)
	var storey := high / 4.0
	var front := t.frame
	for side: float in [-1.0, 1.0]:
		t.frame.basis = front.basis * Basis(Vector3.UP, side * PI * 0.5)
		for k in 9:  # three by three over a blind ground floor
			var foot := Vector3((k % 3 - 1) * half.z * 0.6, 0.0, half.x + 0.02)
			@warning_ignore("integer_division")
			foot.y = (k / 3 + 1) * storey + 0.7
			_window(t, foot, Vector2(1.4, storey * 0.5), cache)
	t.frame = front
	var bays := int(long / 3.6)
	for face: float in [0.0, 1.0]:
		t.frame.basis = front.basis * Basis(Vector3.UP, face * PI)
		var z := half.z + 0.02
		for y: float in [storey, high - 0.2]:
			t.box(trim, Vector3(long + 0.1, 0.34, 0.24), Vector3(0.0, y, z))
		for k in bays:
			var x := (k + 0.5) * long / bays - half.x
			for floor_n in 4:
				var wide := 2.3 if floor_n == 0 else 1.4
				var tall := storey * (0.62 if floor_n == 0 else 0.5)
				var foot := floor_n * storey + (0.1 if floor_n == 0 else 0.7)
				_window(
					t, Vector3(x, foot, half.z + 0.02), Vector2(wide, tall), cache, floor_n == 0
				)
			t.box(
				trim,
				Vector3(0.3, high - storey, 0.14),
				Vector3(x + long / bays * 0.5, high * 0.625, z)
			)
	t.frame = front


## A window with a round head, or a `door`, in a wall that faces +z.
static func _window(
	t: ToyMesh, foot: Vector3, size: Vector2, cache: Dictionary[String, Material], door := false
) -> void:
	var trim := _paint(cache, "trim", TRIM)
	var r := size.x * 0.5
	var tall := size.y
	if door:
		Openings.door(t, foot, size, cache, true)
	else:
		Openings.window(t, foot, size, cache, true)
	var arch := PackedVector3Array()
	for k in 9:
		var a := PI * k / 8.0
		arch.append(foot + Vector3(cos(a) * (r + 0.08), tall + sin(a) * (r + 0.08), 0.0))
	t.tube(trim, arch, 0.12, 4)


## The old light of the port: a square tower that narrows, a clock on each
## side and a lantern that gave way to the clocks.
static func _clock(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var wall := _paint(cache, "stone", STONE)
	var trim := _paint(cache, "white", WHITE)
	var dark := _paint(cache, "dark", DARK, 0.3)
	var wide := half.x * 2.0
	t.box(wall, Vector3(wide, 4.4, wide), Vector3.UP * 2.2)
	t.box(trim, Vector3(wide + 0.3, 0.36, wide + 0.3), Vector3.UP * 4.5)
	t.box(wall, Vector3(wide * 0.7, 11.0, wide * 0.7), Vector3.UP * 10.0)
	t.box(trim, Vector3(wide * 0.82, 0.4, wide * 0.82), Vector3.UP * 11.2)
	t.box(trim, Vector3(wide * 0.86, 0.5, wide * 0.86), Vector3.UP * 15.7)
	t.cylinder(wall, wide * 0.24, wide * 0.24, 2.4, Vector3.UP * 17.0, 8)
	t.cylinder(dark, wide * 0.2, wide * 0.2, 1.3, Vector3.UP * 18.7, 8)
	t.cylinder(trim, wide * 0.3, 0.1, 1.2, Vector3.UP * 19.9, 8)
	t.cylinder(dark, 0.05, 0.03, 1.4, Vector3.UP * 21.0, 5)
	for k in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * k)
		var lay := turn * Basis(Vector3.RIGHT, PI * 0.5)
		var out := wide * 0.35
		t.cylinder(trim, 1.24, 1.24, 0.16, turn * Vector3(0.0, 13.5, out + 0.06), 20, lay)
		t.cylinder(dark, 1.3, 1.3, 0.08, turn * Vector3(0.0, 13.5, out + 0.04), 20, lay)
		var hand := turn * Vector3(0.0, 13.9, out + 0.17)
		t.box(dark, Vector3(0.12, 0.86, 0.05), hand, turn)  # coord-ok: sculpted
		var short := turn * Vector3(0.26, 13.5, out + 0.17)
		t.box(dark, Vector3(0.6, 0.12, 0.05), short, turn)  # coord-ok: sculpted
		var straight := t.frame
		t.frame.basis = straight.basis * turn
		Openings.door(t, Vector3(0.0, 0.1, half.x), Vector2(1.4, 2.7), cache)
		for y: float in [5.9, 8.3]:
			Openings.window(t, Vector3(0.0, y, out), Vector2(1.0, 1.5), cache)
		t.frame = straight


## The cable car's tower: a waiting hall, four lattice legs leaning together,
## a landing at the top with a red cabin at it.
static func _cable(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var wall := _paint(cache, "trim", TRIM)
	var iron := _paint(cache, "iron", IRON, 0.5)
	var dark := _paint(cache, "dark", DARK, 0.3)
	var red := _paint(cache, "cabin", CABIN, 0.5)
	var hall := half.y * 2.0
	t.box(wall, Vector3(half.x * 2.0, hall, half.z * 2.0), Vector3.UP * hall * 0.5)
	t.box(iron, Vector3(half.x * 2.0 + 0.6, 0.3, half.z * 2.0 + 0.6), Vector3.UP * hall)
	for k in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * k)
		var straight := t.frame
		t.frame.basis = straight.basis * turn
		for x: float in [-3.0, 0.0, 3.0]:
			if x == 0.0:
				Openings.door(t, Vector3(x, 0.05, half.z), Vector2(2.0, hall * 0.7), cache)
			else:
				var size := Vector2(1.8, hall * 0.48)
				Openings.window(t, Vector3(x, hall * 0.22, half.z), size, cache)
		t.frame = straight
	var low := half.x - 0.6
	var steps := 9
	for k in 4:
		var leg := PackedVector3Array()
		for j in steps + 1:
			leg.append(_corner(low, hall, k, float(j) / steps))
		t.tube(iron, leg, 0.24, 5)
		for j in steps:
			var a: Vector3 = _corner(low, hall, k, float(j) / steps)
			var b: Vector3 = _corner(low, hall, (k + 1) % 4, float(j + 1) / steps)
			var c: Vector3 = _corner(low, hall, (k + 1) % 4, float(j) / steps)
			var d: Vector3 = _corner(low, hall, k, float(j + 1) / steps)
			t.tube(iron, PackedVector3Array([a, b]), 0.1, 4)
			t.tube(iron, PackedVector3Array([c, d]), 0.1, 4)
			t.tube(iron, PackedVector3Array([d, b]), 0.1, 4)
	t.box(iron, Vector3(7.4, 0.4, 7.4), Vector3.UP * TOWER_TOP)  # coord-ok: sculpted
	t.box(wall, Vector3(5.6, 2.8, 5.6), Vector3.UP * (TOWER_TOP + 1.6))  # coord-ok: sculpted
	t.box(dark, Vector3(5.7, 1.2, 5.7), Vector3.UP * (TOWER_TOP + 1.8))  # coord-ok: sculpted
	t.box(iron, Vector3(6.8, 0.3, 6.8), Vector3.UP * (TOWER_TOP + 3.1))  # coord-ok: sculpted
	t.cylinder(iron, 0.12, 0.04, 6.0, Vector3.UP * (TOWER_TOP + 6.0), 5)
	var car := Vector3(-5.6, TOWER_TOP + 0.9, 0.0)
	t.box(red, Vector3(2.6, 2.2, 1.9), car)  # coord-ok: sculpted
	t.box(dark, Vector3(2.7, 0.9, 1.7), car + Vector3.UP * 0.3)  # coord-ok: sculpted
	t.tube(iron, PackedVector3Array([car + Vector3.UP * 1.1, car + Vector3.UP * 3.0]), 0.09, 4)
	var arm := PackedVector3Array([car + Vector3.UP * 3.0, Vector3.UP * (TOWER_TOP + 3.0)])
	t.tube(iron, arm, 0.12, 4)


## Where leg `k` of the tower is, `f` of the way up from its hall.
static func _corner(low: float, hall: float, k: int, f: float) -> Vector3:
	var r := lerpf(low, NECK, pow(f, 0.8))
	var at := Basis(Vector3.UP, PI * 0.5 * k) * Vector3(r, 0.0, r)
	return at + Vector3.UP * lerpf(hall, TOWER_TOP, f)


## The market: glass between old iron columns, and over it a roof of bent
## ribbons that carry panels for the sun.
static func _market(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var iron := _paint(cache, "iron", IRON, 0.5)
	var rust := _paint(cache, "rust", RUST)
	var glass := _paint(cache, "glass", GLASS, 0.15)
	var wall := _paint(cache, "trim", TRIM)
	var panel := _paint(cache, "panel", PANEL, 0.25)
	var high := half.y * 2.0
	t.box(wall, Vector3(half.x * 2.0, 1.1, half.z * 2.0), Vector3.UP * 0.55)
	t.box(glass, Vector3(half.x * 2.0 - 0.5, high, half.z * 2.0 - 0.5), Vector3.UP * high * 0.5)
	var bays := 10
	for k in bays + 1:
		var x := k * half.x * 2.0 / bays - half.x
		for side: float in [-1.0, 1.0]:
			var post := Vector3(clampf(x, -half.x + 0.15, half.x - 0.15), high * 0.5, side * half.z)
			t.box(iron, Vector3(0.26, high, 0.26), post)
	for k in 7:
		var z := k * half.z * 2.0 / 6.0 - half.z
		for side: float in [-1.0, 1.0]:
			t.box(iron, Vector3(0.26, high, 0.26), Vector3(side * half.x, high * 0.5, z))
	for y: float in [3.0, high]:
		t.box(iron, Vector3(half.x * 2.0 + 0.2, 0.24, half.z * 2.0 + 0.2), Vector3.UP * y)
	var flat_on := t.frame
	for k in 4:  # a way in on every side, under a canopy
		var out := half.z if k % 2 == 0 else half.x
		t.frame.basis = flat_on.basis * Basis(Vector3.UP, PI * 0.5 * k)
		t.box(rust, Vector3(5.2, 3.3, 0.18), Vector3(0.0, 1.65, out - 0.03))  # coord-ok: sculpted
		for x: float in [-1.15, 1.15]:
			Openings.door(t, Vector3(x, 0.02, out + 0.02), Vector2(2.2, 3.0), cache, false, RUST)
		_stalls(t, out, half.x if k % 2 == 0 else half.z, cache)
		t.box(rust, Vector3(6.4, 0.2, 0.7), Vector3(0.0, 3.4, out + 0.05))  # coord-ok: sculpted
	t.frame = flat_on
	var ribbons := 5
	for k in ribbons:  # each its own bend, side by side across the market
		var z := (k + 0.5) * half.z * 2.0 / ribbons - half.z
		var wide := half.z * 2.0 / ribbons - 0.5
		var last := Vector3.ZERO
		for j in 17:
			var f := j / 16.0
			var lift := sin(f * PI) * (2.4 + 0.9 * (k % 3)) + 0.8 * sin(f * TAU + k * 1.3)
			var at := Vector3((f * 2.0 - 1.0) * (half.x + 1.2), high + 0.7 + lift, z)
			if j > 0:
				var mid := (at + last) * 0.5
				var tilt := Basis(Vector3.BACK, atan2(at.y - last.y, at.x - last.x))
				var piece := Vector3(at.distance_to(last) + 0.06, 0.26, wide)
				t.box(rust if k % 2 == 0 else iron, piece, mid, tilt)
				if j in range(5, 13) and k % 2 == 1:
					var flat := Vector3(piece.x - 0.24, 0.08, wide - 0.6)
					t.box(panel, flat, mid + tilt.y * 0.18, tilt)
			last = at


## The stalls behind the glass, seen from the street on either side of a door:
## striped awnings, heaps of fruit and fish on ice, and lamps over them.
static func _stalls(
	t: ToyMesh, out: float, wide: float, cache: Dictionary[String, Material]
) -> void:
	var lamp := ToyMesh.paint(cache, "_port_lamp", LAMP, 0.4)
	var z := out - 0.2
	var n := maxi(2, int((wide - 3.6) / 2.6))
	for side: float in [-1.0, 1.0]:
		for k in n:
			var step := (wide - 3.6) / n
			var x := side * (3.1 + step * (k + 0.5))
			var hue := (k + (0 if side < 0.0 else 2)) % STALLS.size()
			for j in 7:  # the awning's stripes
				var stripe := _paint(cache, "stall%d" % hue, STALLS[hue])
				var at := Vector3(x + (j - 3) * step * 0.12, 2.62, z)
				var drop := Vector3(step * 0.12, 0.4, 0.1)
				t.box(stripe if j % 2 == 0 else _paint(cache, "white", WHITE), drop, at)
			for j in 3:  # crates on the ledge, each of one fruit
				var kind := (hue + j + 1) % STALLS.size()
				var at := Vector3(x + (j - 1) * step * 0.29, LEDGE + 0.12, out - 0.12)
				t.box(_paint(cache, "wood", WOOD), Vector3(step * 0.26, 0.24, 0.2), at)
				for f in 5:
					var on := at + Vector3((f - 2) * step * 0.05, 0.13 + 0.05 * (f % 2), 0.02)
					t.ball(_paint(cache, "stall%d" % kind, STALLS[kind]), step * 0.036, on)
			t.ball(lamp, 0.13, Vector3(x, 3.6, z))


# --- boats ------------------------------------------------------------------


## A small sailing boat at its berth, sail furled, along x.
static func _sail_boat(
	t: ToyMesh, half: Vector3, hull: int, cache: Dictionary[String, Material]
) -> void:
	var paint := _paint(cache, "hull%d" % hull, HULLS[hull], 0.4)
	var white := _paint(cache, "white", WHITE)
	var wood := _paint(cache, "wood", WOOD)
	var dark := _paint(cache, "dark", DARK, 0.3)
	_hull(t, half.x, half.z, half.y * 2.0, paint, wood)
	t.box(white, Vector3(2.8, 0.6, 1.3), Vector3(0.5, half.y * 2.0 + 0.2, 0.0))  # coord-ok: sculpted
	t.box(dark, Vector3(2.2, 0.22, 1.36), Vector3(0.5, half.y * 2.0 + 0.26, 0.0))  # coord-ok: sculpted
	var mast := Vector3(0.9, half.y * 2.0, 0.0)
	var top := mast + Vector3.UP * 9.4
	t.cylinder(white, 0.09, 0.05, 9.4, mast + Vector3.UP * 4.7, 6)
	var end := mast + Vector3(-3.3, 1.4, 0.0)  # coord-ok: sculpted
	var boom := PackedVector3Array([mast + Vector3.UP * 1.3, end])
	t.tube(white, boom, 0.06, 5)
	var sail := PackedVector3Array(
		[
			mast + Vector3(-0.1, 1.5, 0.0),  # coord-ok: sculpted
			mast + Vector3(-1.6, 1.66, 0.0),  # coord-ok: sculpted
			mast + Vector3(-3.1, 1.52, 0.0)  # coord-ok: sculpted
		]
	)
	t.tube(paint, sail, 0.16, 6)
	for x: float in [half.x - 0.1, -half.x + 0.1]:
		var stay := PackedVector3Array([top, Vector3(x, half.y * 2.0 + 0.1, 0.0)])
		t.tube(dark, stay, 0.018, 3)


## A fishing boat pulled up out of the water, its nets heaped in it.
static func _beached(
	t: ToyMesh, half: Vector3, hull: int, cache: Dictionary[String, Material]
) -> void:
	var paint := _paint(cache, "hull%d" % hull, HULLS[hull], 0.4)
	var wood := _paint(cache, "wood", WOOD)
	var net := _paint(cache, "net", GLASS.darkened(0.25), 0.95)
	var buoy := _paint(cache, "cabin", CABIN, 0.5)
	_hull(t, half.x, half.z, half.y * 2.0, paint, wood)
	for k in 5:
		var at := Vector3(-0.9 + 0.36 * k, half.y * 2.0 - 0.04, 0.14 * (k % 3 - 1))
		t.ball(net, 0.34, at, Vector3(1.0, 0.5, 1.0))  # coord-ok: sculpted
	for k in 3:
		t.ball(buoy, 0.11, Vector3(-0.7 + 0.5 * k, half.y * 2.0 + 0.14, 0.2 * (k % 2)))


## Planks from a square stern to a bow that rises, with a deck inside.
static func _hull(
	t: ToyMesh, long: float, wide: float, high: float, paint: Material, deck: Material
) -> void:
	var ribs := 9
	for i in ribs - 1:
		var f := (i + 0.5) / (ribs - 1.0)
		var x := lerpf(-long, long, f)
		var w := wide * sqrt(maxf(0.04, 1.0 - pow(maxf(f - 0.3, 0.0) / 0.7, 2.2)))
		var tall := high * (0.92 + 0.12 * f * f)
		var size := Vector3(long * 2.0 / (ribs - 1.0) + 0.01, tall, w * 2.0)
		t.box(paint, size, Vector3(x, tall * 0.5, 0.0))
		t.box(deck, Vector3(size.x, 0.05, w * 2.0 - 0.18), Vector3(x, tall + 0.01, 0.0))


# --- on the sand ------------------------------------------------------------


## Four rusty rooms piled up by somebody who had stopped looking: each is
## turned a little from the one below and leans its own way.
static func _cubes(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var rust := _paint(cache, "rust", RUST)
	var pane := _paint(cache, "glass", GLASS, 0.15)
	var edge := half.x * 2.0 - 0.7
	var tall := half.y * 2.0 / CUBES
	var leans: Array[Vector3] = [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.05, 0.12, -0.07),  # coord-ok: sculpted
		Vector3(-0.08, -0.1, 0.05),  # coord-ok: sculpted
		Vector3(0.09, 0.22, 0.09)  # coord-ok: sculpted
	]
	var slips: Array[float] = [0.0, 0.1, -0.12, 0.14]
	for k in CUBES:
		var turn := Basis.from_euler(leans[k])
		var at := Vector3(slips[k], tall * (k + 0.5), -slips[k] * 0.5)
		t.box(rust, Vector3(edge, tall, edge), at, turn)
		for side in 4:
			var face := turn * Basis(Vector3.UP, PI * 0.5 * side)
			var out := at + face * Vector3(0.0, 0.0, edge * 0.5)
			t.box(pane, Vector3(edge * 0.62, tall * 0.56, 0.08), out, face)
			t.box(rust, Vector3(0.1, tall * 0.56, 0.14), out, face)


## The fish: a woven body of golden bands over a frame, no head and hardly a
## tail, on a long stone foot, swimming west and up.
static func _fish(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var gold := _paint(cache, "gold", GOLD, 0.35)
	var iron := _paint(cache, "iron", IRON, 0.5)
	var stone := _paint(cache, "stone", STONE)
	t.box(stone, Vector3(half.x * 2.0, 1.2, half.z * 2.0), Vector3.UP * 0.6)
	for x: float in [-0.62, -0.2, 0.22, 0.6]:
		for side: float in [-1.0, 1.0]:
			var foot := Vector3(x * half.x, 1.2, side * half.z * 0.7)
			var head := Vector3(x * half.x, 5.6, side * half.z * 0.24)
			t.tube(iron, PackedVector3Array([foot, head]), 0.12, 5)
	var ribs := 22
	var rings: Array[PackedVector3Array] = []
	for i in ribs:
		var f := float(i) / (ribs - 1.0)  # tail to nose
		var fat := pow(sin(PI * clampf(f * 0.86 + 0.09, 0.0, 1.0)), 0.8)
		var tail := smoothstep(0.14, 0.0, f)
		var mid := Vector3(
			lerpf(half.x, -half.x, f), 6.6 + 1.5 * sin(f * 3.4 - 0.6) + 1.2 * tail, 0.0
		)
		var ring := PackedVector3Array()
		for k in 13:
			var a := TAU * k / 12.0
			var y := sin(a) * (2.9 * fat + 1.7 * tail)
			ring.append(mid + Vector3(0.0, y, cos(a) * half.z * 0.78 * fat))
		rings.append(ring)
		t.tube(gold, ring, 0.17, 4)
	for k in 12:  # the weave, one way and the other round
		for way: int in [-1, 1]:
			var line := PackedVector3Array()
			for i in ribs:
				line.append(rings[i][posmod(k + way * (i >> 1), 12)])
			t.tube(gold, line, 0.12, 4)
