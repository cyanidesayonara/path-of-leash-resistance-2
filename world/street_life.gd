class_name StreetLife
extends RefCounted
## What a street in use has against its walls (docs/specs/street-life.md):
## crates, bags put out too early, parked mopeds and bicycles, a menu board,
## gas bottles, pots, a greengrocer's stand, a sofa nobody wanted. Each is
## one mesh inside its collider, front to +z, in a few versions that its id
## picks. `tools/street_life.py` puts them where nobody has to walk.

const KINDS: Array[String] = [
	"crates",
	"bin_bags",
	"moped",
	"street_bike",
	"menu_board",
	"gas_bottles",
	"planter",
	"fruit_stand",
	"old_sofa",
	"postcards"
]
const VERSIONS := 5
const PLASTIC: Array[Color] = [
	Color("#2f7d4f"), Color("#c8402f"), Color("#2f5f9c"), Color("#e2a32c"), Color("#7a4f9c")
]
const PAINTS: Array[Color] = [
	Color("#c9382e"), Color("#e8e4da"), Color("#2c5f73"), Color("#e6b13a"), Color("#3a3d42")
]
const FRUIT: Array[Color] = [
	Color("#ee8a1d"), Color("#c92f2a"), Color("#7fae33"), Color("#f0c530"), Color("#6c3560")
]
const BAGS: Array[Color] = [Color("#23262b"), Color("#33563f"), Color("#2d3b57")]
const SOFAS: Array[Color] = [
	Color("#a4553f"), Color("#5d7a63"), Color("#c2a05a"), Color("#6b5a86"), Color("#8b8f94")
]
const LEAF: Array[Color] = [Color("#4f7f3c"), Color("#6b9546"), Color("#3f6d4a")]
const WOOD := Color("#a87f4f")
const DARK := Color("#26282b")
const CHROME := Color("#b9bec2")
const TIRE := Color("#1d1e20")
const CLAY := Color("#b8623c")
const BUTANE := Color("#ee7a1f")
const SLATE := Color("#2b302f")
const CHALK := Color("#efece2")
const LAMP := Color("#f7efcf")
const CROWN := Vector3(0, 0.74, 0)  # a clipped bush's top
const SEAT := Color("#2a2523")


static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if not s.kind.id in KINDS:
		return null
	var n := version_of(s)
	var key := "life %s %d" % [s.kind.id, n]
	if not meshes.has(key):
		var t := ToyMesh.new()
		t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * s.half.y)  # built from the pavement up
		match s.kind.id:
			"crates":
				_crates(t, n, cache)
			"bin_bags":
				_bags(t, n, cache)
			"moped":
				_moped(t, n, cache)
			"street_bike":
				_bike(t, n, cache)
			"menu_board":
				_board(t, n, cache)
			"gas_bottles":
				_bottles(t, cache)
			"planter":
				_planter(t, n, cache)
			"fruit_stand":
				_stand(t, n, cache)
			"old_sofa":
				_sofa(t, n, cache)
			"postcards":
				_postcards(t, n, cache)
		meshes[key] = t.mesh()
	return meshes[key]


static func version_of(s: Solid) -> int:
	var cap := 2 if (WebPerf.is_web() or WebPerf.is_phone()) else VERSIONS
	return absi(s.id.hash()) % cap


static func _paint(
	cache: Dictionary[String, Material], c: Color, rough := 0.7, metal := 0.0
) -> Material:
	return ToyMesh.paint(cache, "life %s %.2f" % [c.to_html(false), rough], c, rough, metal)


## Open crates one on another, the top one full.
static func _crates(t: ToyMesh, n: int, cache: Dictionary[String, Material]) -> void:
	var y := 0.0
	for k in 3:
		var skin := _paint(cache, PLASTIC[(n + k * 2) % PLASTIC.size()], 0.55)
		var turn := Basis(Vector3.UP, 0.09 * sin(n * 2.0 + k * 3.0))
		_crate(t, skin, Vector3(0.56, 0.27, 0.38), Vector3(0.0, y, 0.0), turn)  # coord-ok
		y += 0.275
	var ball := _paint(cache, FRUIT[n % FRUIT.size()], 0.45)
	for k in 12:
		var at := Vector3(
			-0.2 + 0.133 * (k % 4), y - 0.03 + 0.014 * (k % 3), -0.11 + 0.11 * (k >> 2)
		)
		t.ball(ball, 0.058, at, Vector3.ONE, 6)


static func _crate(t: ToyMesh, skin: Material, size: Vector3, foot: Vector3, turn: Basis) -> void:
	var h := size * 0.5
	t.box(skin, Vector3(size.x, 0.02, size.z), foot + Vector3.UP * 0.02, turn)
	for k in 2:
		var y := size.y * (0.28 + 0.52 * k)
		for side: float in [-1.0, 1.0]:
			var long := turn * Vector3(0.0, 0.0, side * (h.z - 0.012)) + Vector3.UP * y
			t.box(skin, Vector3(size.x, size.y * 0.34, 0.022), foot + long, turn)
			var short := turn * Vector3(side * (h.x - 0.012), 0.0, 0.0) + Vector3.UP * y
			t.box(skin, Vector3(0.022, size.y * 0.34, size.z), foot + short, turn)
	for i in 4:
		var c := Vector3(h.x - 0.018, h.y, h.z - 0.018)
		c *= Vector3(1 if i & 1 else -1, 1, 1 if i & 2 else -1)
		t.box(skin, Vector3(0.036, size.y, 0.036), foot + turn * c, turn)


static func _bags(t: ToyMesh, n: int, cache: Dictionary[String, Material]) -> void:
	var spots: Array[Vector3] = [
		Vector3(-0.27, 0, 0.0), Vector3(0.2, 0, 0.1), Vector3(0.05, 0, -0.13)  # coord-ok
	]
	for k in 3:
		var skin := _paint(cache, BAGS[(n + k) % BAGS.size()], 0.32)
		var r := 0.2 + 0.025 * ((n + k * 2) % 3)
		var at := spots[k] + Vector3.UP * r * 0.88
		var profile := PackedVector2Array(
			[
				Vector2(0, -r * 0.88),
				Vector2(r * 0.8, -r * 0.86),
				Vector2(r * 1.04, -r * 0.35),
				Vector2(r * 0.9, r * 0.3),
				Vector2(r * 0.42, r * 0.82),
				Vector2(r * 0.13, r * 0.98),
				Vector2(r * 0.3, r * 1.32),
				Vector2(0, r * 1.2)
			]
		)
		(
			t
			. lathe(
				skin,
				profile,
				at,
				7,
				Basis(Vector3.UP, k * 1.3).scaled(Vector3(1.06, 1, 0.94)),  # coord-ok
			)
		)
	if n % 2 == 0:
		var box := _paint(cache, Color("#b08a5a"), 0.9)
		var lean := Basis(Vector3.RIGHT, -0.24) * Basis(Vector3.UP, 0.1)
		t.box(box, Vector3(0.5, 0.42, 0.035), Vector3(0.18, 0.25, 0.27), lean)  # coord-ok


## A small one, its nose along +x.
static func _moped(t: ToyMesh, n: int, cache: Dictionary[String, Material]) -> void:
	var skin := _paint(cache, PAINTS[n], 0.3)
	var dark := _paint(cache, DARK, 0.75)
	var tire := _paint(cache, TIRE, 0.9)
	var chrome := _paint(cache, CHROME, 0.3, 0.7)
	var seat := _paint(cache, SEAT, 0.65)
	var turn := Basis(Vector3.RIGHT, PI * 0.5)
	for x: float in [-0.56, 0.6]:
		t.cylinder(tire, 0.235, 0.235, 0.11, Vector3(x, 0.235, 0.0), 16, turn)
		t.cylinder(chrome, 0.12, 0.12, 0.12, Vector3(x, 0.235, 0.0), 10, turn)
	# the tail, the floor, the leg shield and the fenders
	(
		t
		. box(
			skin,
			Vector3(0.74, 0.27, 0.3),  # coord-ok
			Vector3(-0.44, 0.565, 0.0),  # coord-ok
			Basis(Vector3.BACK, -0.06),
		)
	)
	t.ball(skin, 0.17, Vector3(-0.76, 0.58, 0.0), Vector3(0.8, 0.85, 0.88), 10)  # coord-ok
	t.box(dark, Vector3(0.52, 0.09, 0.27), Vector3(0.12, 0.33, 0.0))  # coord-ok
	(
		t
		. box(
			skin,
			Vector3(0.07, 0.58, 0.4),  # coord-ok
			Vector3(0.42, 0.62, 0.0),  # coord-ok
			Basis(Vector3.BACK, 0.26),
		)
	)
	(
		t
		. box(
			skin,
			Vector3(0.36, 0.05, 0.15),  # coord-ok
			Vector3(0.62, 0.5, 0.0),  # coord-ok
			Basis(Vector3.BACK, -0.12),
		)
	)
	(
		t
		. box(
			skin,
			Vector3(0.3, 0.05, 0.15),  # coord-ok
			Vector3(-0.74, 0.47, 0.0),  # coord-ok
			Basis(Vector3.BACK, 0.3),
		)
	)
	(
		t
		. box(
			seat,
			Vector3(0.68, 0.1, 0.27),  # coord-ok
			Vector3(-0.4, 0.755, 0.0),  # coord-ok
			Basis(Vector3.BACK, 0.03),
		)
	)
	(
		t
		. tube(
			chrome,
			[
				Vector3(0.6, 0.24, 0.0),  # coord-ok
				Vector3(0.4, 0.84, 0.0),  # coord-ok
				Vector3(0.36, 0.97, 0.0),  # coord-ok
			],
			0.03,
		)
	)
	(
		t
		. box(
			skin,
			Vector3(0.17, 0.14, 0.22),  # coord-ok
			Vector3(0.37, 0.95, 0.0),  # coord-ok
			Basis(Vector3.BACK, 0.2),
		)
	)
	(
		t
		. ball(
			_paint(cache, LAMP, 0.2),
			0.065,
			Vector3(0.455, 0.95, 0.0),  # coord-ok
			Vector3(0.6, 1, 1),  # coord-ok
			9,
		)
	)
	t.ball(
		_paint(cache, Color("#c02a24"), 0.3),
		0.05,
		Vector3(-0.86, 0.6, 0.0),  # coord-ok
		Vector3(0.6, 0.8, 1.4),  # coord-ok
		7
	)
	(
		t
		. tube(
			dark,
			[
				Vector3(0.33, 0.98, -0.28),  # coord-ok
				Vector3(0.37, 1.0, 0.0),  # coord-ok
				Vector3(0.33, 0.98, 0.28),  # coord-ok
			],
			0.022
		)
	)
	for z: float in [-0.24, 0.24]:
		t.tube(chrome, [Vector3(0.36, 1.0, z), Vector3(0.38, 1.04, z * 1.08)], 0.01, 4)
		t.ball(dark, 0.045, Vector3(0.38, 1.05, z * 1.08), Vector3(0.3, 0.8, 1), 7)  # coord-ok
	t.tube(chrome, [Vector3(-0.2, 0.2, 0.15), Vector3(-0.8, 0.27, 0.16)], 0.035)  # coord-ok
	t.tube(chrome, [Vector3(-0.02, 0.3, 0.0), Vector3(-0.06, 0.02, 0.16)], 0.016, 5)  # coord-ok
	if n % 2 == 1:
		t.box(dark, Vector3(0.3, 0.27, 0.34), Vector3(-0.7, 0.93, 0.0))  # coord-ok
	else:
		t.ball(
			_paint(cache, PAINTS[(n + 1) % 5], 0.25),
			0.13,
			Vector3(-0.35, 0.9, 0.0),  # coord-ok
			Vector3.ONE,
			10
		)


static func _bike(t: ToyMesh, n: int, cache: Dictionary[String, Material]) -> void:
	var skin := _paint(cache, PAINTS[(n + 2) % 5], 0.35)
	var dark := _paint(cache, DARK, 0.75)
	var tire := _paint(cache, TIRE, 0.9)
	var chrome := _paint(cache, CHROME, 0.3, 0.7)
	var back := Vector3(-0.53, 0.33, 0.0)  # coord-ok
	var front := Vector3(0.53, 0.33, 0.0)  # coord-ok
	for hub: Vector3 in [back, front]:
		var ring := PackedVector3Array()
		for k in 21:
			ring.append(hub + Vector3(cos(TAU * k / 20.0), sin(TAU * k / 20.0), 0.0) * 0.31)
		t.tube(tire, ring, 0.02, 5)
		for k in 6:
			var d := Vector3(cos(PI * k / 6.0), sin(PI * k / 6.0), 0.0) * 0.3
			t.tube(chrome, [hub - d, hub + d], 0.003, 3)
	var crank := Vector3(-0.08, 0.29, 0.0)  # coord-ok
	var saddle := Vector3(-0.22, 0.8, 0.0)  # coord-ok
	var head := Vector3(0.36, 0.78, 0.0)  # coord-ok
	for bar: PackedVector3Array in [
		[crank, saddle],
		[saddle + Vector3.DOWN * 0.08, head],
		[crank, head],
		[crank, back],
		[saddle + Vector3.DOWN * 0.1, back],
		[head + Vector3(-0.03, 0.12, 0), front]  # coord-ok
	]:
		t.tube(skin, bar, 0.018, 6)
	t.box(dark, Vector3(0.25, 0.05, 0.13), saddle + Vector3.UP * 0.04)  # coord-ok
	(
		t
		. tube(
			dark,
			[
				Vector3(0.28, 0.96, -0.22),  # coord-ok
				Vector3(0.33, 0.93, 0.0),  # coord-ok
				Vector3(0.28, 0.96, 0.22),  # coord-ok
			],
			0.015
		)
	)
	t.cylinder(
		chrome, 0.09, 0.09, 0.02, crank + Vector3.BACK * 0.04, 12, Basis(Vector3.RIGHT, PI * 0.5)
	)
	t.tube(
		dark,
		[crank + Vector3(-0.1, -0.12, 0.08), crank, crank + Vector3(0.1, 0.12, -0.08)],  # coord-ok
		0.014,
		5
	)
	if n % 2 == 0:
		var wicker := _paint(cache, WOOD, 0.9)
		_crate(t, wicker, Vector3(0.28, 0.2, 0.32), Vector3(0.6, 0.72, 0.0), Basis.IDENTITY)  # coord-ok
	else:
		_crate(
			t,
			_paint(cache, PLASTIC[n], 0.55),
			Vector3(0.34, 0.22, 0.3),  # coord-ok
			Vector3(-0.56, 0.7, 0.0),  # coord-ok
			Basis.IDENTITY
		)


## The day's menu in chalk, on both sides.
static func _board(t: ToyMesh, n: int, cache: Dictionary[String, Material]) -> void:
	var wood := _paint(cache, WOOD.darkened(0.12 * (n % 3)), 0.8)
	var slate := _paint(cache, SLATE, 0.9)
	var chalk := _paint(cache, CHALK, 0.95)
	var hue := _paint(cache, FRUIT[n], 0.95)
	for side: float in [-1.0, 1.0]:
		var lean := Basis(Vector3.RIGHT, -0.2 * side)
		var mid := Vector3(0.0, 0.46, side * 0.1)
		t.box(wood, Vector3(0.52, 0.92, 0.03), mid, lean)  # coord-ok
		(
			t
			. box(
				slate,
				Vector3(0.44, 0.78, 0.012),  # coord-ok
				mid + lean * Vector3(0, 0.03, side * 0.016),  # coord-ok
				lean,
			)
		)
		for k in 6:
			var wide := 0.3 if k == 0 else 0.16 + 0.05 * ((n * 3 + k * 5) % 4)
			var at := Vector3(0.0 if k == 0 else wide * 0.5 - 0.18, 0.33 - 0.115 * k, side * 0.024)
			var ink := hue if k in [0, 5] else chalk
			t.box(ink, Vector3(wide, 0.034 if k else 0.06, 0.004), mid + lean * at, lean)


## Two of the orange ones the gas man has not picked up.
static func _bottles(t: ToyMesh, cache: Dictionary[String, Material]) -> void:
	var skin := _paint(cache, BUTANE, 0.45)
	var steel := _paint(cache, CHROME, 0.45, 0.6)
	for x: float in [-0.18, 0.18]:
		var profile := PackedVector2Array(
			[
				Vector2(0, 0.0),
				Vector2(0.13, 0.0),
				Vector2(0.13, 0.05),
				Vector2(0.152, 0.09),
				Vector2(0.152, 0.38),
				Vector2(0.13, 0.45),
				Vector2(0.05, 0.49),
				Vector2(0.04, 0.55),
				Vector2(0, 0.55)
			]
		)
		t.lathe(skin, profile, Vector3(x, 0.0, x * 0.2), 14)
		for k in 3:
			var a := TAU * k / 3.0 + x
			var out := Vector3(cos(a), 0.0, sin(a)) * 0.1 + Vector3(x, 0.0, x * 0.2)
			t.tube(skin, [out + Vector3.UP * 0.45, out + Vector3.UP * 0.58], 0.012, 5)
		t.cylinder(skin, 0.115, 0.115, 0.03, Vector3(x, 0.59, x * 0.2), 14)
		t.cylinder(steel, 0.03, 0.03, 0.06, Vector3(x, 0.56, x * 0.2), 8)


static func _planter(t: ToyMesh, n: int, cache: Dictionary[String, Material]) -> void:
	var pot := _paint(cache, CLAY if n % 2 == 0 else PAINTS[n].lightened(0.1), 0.85)
	var soil := _paint(cache, Color("#4a3628"), 0.95)
	var leaf := _paint(cache, LEAF[n % LEAF.size()], 0.8)
	var other := _paint(cache, LEAF[(n + 1) % LEAF.size()], 0.8)
	t.lathe(
		pot,
		PackedVector2Array(
			[
				Vector2(0, 0),
				Vector2(0.19, 0),
				Vector2(0.27, 0.38),
				Vector2(0.3, 0.38),
				Vector2(0.3, 0.45),
				Vector2(0.25, 0.45),
				Vector2(0.24, 0.4),
				Vector2(0, 0.4)
			]
		),
		Vector3.ZERO,
		14
	)
	t.cylinder(soil, 0.24, 0.24, 0.02, Vector3.UP * 0.41, 12)
	if n < 2:  # clipped to a ball
		(
			t
			. tube(
				_paint(cache, WOOD.darkened(0.3), 0.9),
				[Vector3(0, 0.4, 0), Vector3(0, 0.6, 0)],  # coord-ok
				0.025,
			)
		)
		for k in 7:
			var a := TAU * k / 6.0
			var at := (
				Vector3(cos(a) * 0.12, 0.65 + 0.03 * (k % 3), sin(a) * 0.12) if k < 6 else CROWN
			)  # coord-ok
			t.ball(leaf if k % 2 else other, 0.17, at, Vector3.ONE, 7)
		return
	var blades := 16
	for k in blades:  # or left to it
		var a := TAU * k / blades * 2.4
		var tall := 0.32 + 0.16 * float((k * 7 + n) % 5) / 4.0
		var out := Vector3(cos(a), 0.0, sin(a))
		var root := Vector3.UP * 0.4 + out * 0.07
		var mid := root + out * 0.08 + Vector3.UP * tall * 0.65
		var tip := root + out * 0.19 + Vector3.UP * tall
		var wide := out.cross(Vector3.UP) * 0.038
		for face: float in [1.0, -1.0]:
			var w := wide * face
			var mat := leaf if k % 3 else other
			t.sheet(mat, [root - w * 0.6, mid - w, mid + w, root + w * 0.6], out * face)
			t.sheet(mat, [mid - w, tip, tip, mid + w], (out + Vector3.UP * 0.4).normalized() * face)


## Boxes of fruit sloped toward the street under a striped cloth.
static func _stand(t: ToyMesh, n: int, cache: Dictionary[String, Material]) -> void:
	var wood := _paint(cache, WOOD, 0.85)
	var dark := _paint(cache, WOOD.darkened(0.35), 0.85)
	for x: float in [-1.02, 1.02]:
		for z: float in [-0.38, 0.36]:
			t.box(
				dark,
				Vector3(0.05, 0.62 if z > 0.0 else 0.9, 0.05),
				Vector3(x, 0.31 if z > 0.0 else 0.45, z)
			)
	for row in 2:
		var lean := Basis(Vector3.RIGHT, 0.36)
		var mid := Vector3(0.0, 0.62 + 0.24 * row, 0.21 - 0.4 * row)
		for k in 4:
			var at := mid + Vector3(-0.78 + 0.52 * k, 0.0, 0.0)
			_crate(t, wood, Vector3(0.5, 0.15, 0.38), at, lean)  # coord-ok
			var skin := _paint(cache, FRUIT[(n + k + row * 2) % FRUIT.size()], 0.45)
			for i in 12:
				var in_box := Vector3(
					-0.17 + 0.113 * (i % 4), 0.11 + 0.012 * (i % 2), -0.11 + 0.11 * (i >> 2)
				)
				t.ball(skin, 0.06, at + lean * in_box, Vector3.ONE, 5)
		var card := _paint(cache, CHALK, 0.9)
		for k in 3:
			var at := mid + Vector3(-0.52 + 0.52 * k, 0.2, 0.02)
			t.box(card, Vector3(0.13, 0.09, 0.008), at, Basis(Vector3.RIGHT, 0.1))  # coord-ok
	t.box(wood, Vector3(2.12, 0.05, 0.06), Vector3(0, 0.55, 0.38))  # coord-ok


static func _sofa(t: ToyMesh, n: int, cache: Dictionary[String, Material]) -> void:
	var cloth := _paint(cache, SOFAS[n], 0.95)
	var worn := _paint(cache, SOFAS[n].lightened(0.12), 0.95)
	var foot := _paint(cache, DARK, 0.8)
	t.box(cloth, Vector3(1.62, 0.26, 0.74), Vector3(0, 0.22, 0.0))  # coord-ok
	(
		t
		. box(
			cloth,
			Vector3(1.62, 0.5, 0.2),  # coord-ok
			Vector3(0, 0.54, -0.27),  # coord-ok
			Basis(Vector3.RIGHT, -0.12),
		)
	)
	for x: float in [-1.0, 1.0]:
		t.box(cloth, Vector3(0.2, 0.42, 0.74), Vector3(x * 0.72, 0.38, 0.0))  # coord-ok
		t.cylinder(
			cloth,
			0.12,
			0.12,
			0.74,
			Vector3(x * 0.72, 0.56, 0.0),
			10,
			Basis(Vector3.RIGHT, PI * 0.5)
		)
		for z: float in [-0.3, 0.3]:
			t.box(foot, Vector3(0.06, 0.1, 0.06), Vector3(x * 0.7, 0.05, z))  # coord-ok
	(
		t
		. box(
			worn,
			Vector3(0.6, 0.14, 0.56),  # coord-ok
			Vector3(-0.31, 0.4, 0.07),  # coord-ok
			Basis(Vector3.BACK, 0.04),
		)
	)
	# the other cushion never made it back to its place
	(
		t
		. box(
			worn,
			Vector3(0.6, 0.14, 0.56),  # coord-ok
			Vector3(0.33, 0.46, 0.1),  # coord-ok
			Basis(Vector3.RIGHT, -0.5),
		)
	)


static func _postcards(t: ToyMesh, n: int, cache: Dictionary[String, Material]) -> void:
	var steel := _paint(cache, CHROME, 0.35, 0.6)
	t.cylinder(steel, 0.24, 0.22, 0.04, Vector3.UP * 0.02, 12)
	t.cylinder(steel, 0.02, 0.02, 1.6, Vector3.UP * 0.8, 8)
	for level in 5:
		for k in 6:
			var a := TAU * k / 6.0
			var turn := Basis(Vector3.UP, a)
			var card := _paint(
				cache, (FRUIT + PAINTS + PLASTIC)[(level * 7 + k * 5 + n * 3) % 15], 0.5
			)
			var at := turn * Vector3(0, 0.0, 0.17) + Vector3.UP * (0.55 + 0.22 * level)  # coord-ok
			var lean := turn * Basis(Vector3.RIGHT, -0.14)
			t.box(_paint(cache, CHALK, 0.6), Vector3(0.155, 0.15, 0.008), at, lean)  # coord-ok
			(
				t
				. box(
					card,
					Vector3(0.135, 0.125, 0.01),  # coord-ok
					at + lean * Vector3(0, 0, 0.003),  # coord-ok
					lean,
				)
			)
