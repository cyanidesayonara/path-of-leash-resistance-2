class_name SeafrontTown
extends RefCounted
## Badalona's seafront going west (docs/specs/badalona.md), sculpted: the bars
## between the railway and the promenade, the hotel at the port with its white
## fins, the beach bars on the sand, the red footbridge's lattice and the
## lighthouse. Modelled facing +z with their feet on the frame's floor. Every
## name on a sign is nobody's.

const HOTEL := "bad_hotel"
const WORKS := "bad_works"
const WORKS_WALL := 7.0  # m, up to the eaves
const PLASTER := Color("#e6dcc6")
const BRICK := Color("#a65a40")
const TILE := Color("#b2563a")
const BAR := "bad_bar_"
const BRIDGE := "bad_vermell"
const KINDS: Array[String] = ["xiringuito", "lighthouse", "bridge_rail"]
const WALLS := 0.3  # share of the parcel's height its walls surely fill
## What is written over a front, how big, and how high (m over its foot).
const NAMES: Dictionary[String, Array] = {
	"bad_works": ["ANÍS DEL GOS", 300, 4.1, RED],
	"bad_hotel": ["HOTEL MARINADA", 112, 9.14, DARK],
	"bad_bar_1": ["CLUB DE REM", 104, 3.62],
	"bad_bar_2": ["L'ESPLÈNDID", 100, 3.62],
	"bad_bar_3": ["EL PESCAIRE", 100, 3.62],
	"bad_bar_4": ["LA TERRASSETA", 92, 3.62],
}
const WHITE := Color("#f0efe9")
const CREAM := Color("#e4dccb")
const GLASS := Color("#4f7386")
const DARK := Color("#2e3a42")
const SASH := Color("#4b5f58")
const LOUVER := Color("#b08a5e")
const POOL := Color("#43b6c4")
const GREEN := Color("#6f8f4f")
const TIMBER := Color("#b48d61")
const REED := Color("#cdae74")
const RED := Color("#a8392c")
const BEACON := Color("#2f7d4f")
const AWNINGS: Array[Color] = [
	Color("#2a5aa8"), Color("#3d73c7"), Color("#2f6b4f"), Color("#b5700a")
]
const STOREY := 3.2  # m
const PODIUM := 3  # floors
const ARCH := 2.1  # m wide, in the walls of the bridge's steps
const AWNING := 1.1  # m out over the tables
const BOARD := 6.4  # m, a bar's name
const PANEL := 1.1  # m, one cross of the bridge's lattice


static func is_part(id: String) -> bool:
	return id == HOTEL or id == WORKS or id.begins_with(BAR)


static func mesh(s: Solid, cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * s.half.y)
	if s.id == HOTEL:
		_hotel(t, s.half, cache)
	elif s.id == WORKS:
		_works(t, s.half, cache)
	else:
		_bar(t, s, cache)
	return t.mesh()


static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if not s.kind.id in KINDS:
		return null
	var key := "seafront %s %.2f" % [s.kind.id, s.half.x]
	if not meshes.has(key):
		var t := ToyMesh.new()
		t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * s.half.y)
		match s.kind.id:
			"xiringuito":
				_xiringuito(t, s.half, cache)
			"lighthouse":
				_lighthouse(t, s.half, cache)
			"bridge_rail":
				_lattice(t, s.half, cache)
		meshes[key] = t.mesh()
	return meshes[key]


# --- the hotel --------------------------------------------------------------


## Three floors of white behind timber louvers, and on the port's side a tower
## of blue glass between white fins that lean like sails, a pool on its roof.
static func _hotel(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var white := ToyMesh.paint(cache, "_sea_white", WHITE, 0.7)
	var glass := ToyMesh.paint(cache, "_sea_glass", GLASS, 0.15, 0.3)
	var dark := ToyMesh.paint(cache, "_sea_dark", DARK, 0.3)
	var louver := ToyMesh.paint(cache, "_sea_louver", LOUVER, 0.85)
	var green := ToyMesh.paint(cache, "_sea_green", GREEN, 0.95)
	var pool := ToyMesh.paint(cache, "_sea_pool", POOL, 0.1)
	var low := STOREY * PODIUM
	var wide := half.x * 2.0
	var deep := half.z * 2.0 - 0.1
	# the lobby set back behind its piers, then the podium
	t.box(RoundHotel.lamp_lit(cache), Vector3(wide - 3.0, 0.16, deep - 2.0), Vector3.UP * 3.0)
	t.box(dark, Vector3(wide - 2.4, STOREY, deep - 1.8), Vector3.UP * STOREY * 0.5)
	var piers := roundi(wide / 3.0)
	for k in piers + 1:
		var x := lerpf(-half.x + 0.3, half.x - 0.3, k / float(piers))
		for z: float in [-1.0, 1.0]:
			var foot := Vector3(x, STOREY * 0.5, z * (deep * 0.5 - 0.3))
			t.box(white, Vector3(0.5, STOREY, 0.6), foot)
	t.box(white, Vector3(wide, low - STOREY, deep), Vector3.UP * (low + STOREY) * 0.5)
	for floor_no in PODIUM - 1:
		var y := STOREY * (floor_no + 1.5)
		t.box(dark, Vector3(wide - 1.2, 1.7, deep + 0.1), Vector3.UP * y)
		t.box(dark, Vector3(wide + 0.1, 1.7, deep - 1.2), Vector3.UP * y)
		var slats := roundi((wide - 1.4) / 0.62)
		for k in slats:
			var x := lerpf(-half.x + 0.9, half.x - 0.9, (k + 0.5) / slats)
			t.box(louver, Vector3(0.16, 1.9, 0.12), Vector3(x, y, deep * 0.5 + 0.14))  # coord-ok: a size
		for side: float in [-1.0, 1.0]:  # the ends' bands of glass, in panes
			for k in 5:
				var at := Vector3(side * (half.x + 0.03), y, (k - 2) * (deep - 1.3) * 0.25)
				t.box(white, Vector3(0.12, 1.8, 0.1), at)  # coord-ok: a size
	for side: float in [-1.0, 1.0]:  # and the lobby's
		for k in 6:
			var at := Vector3(side * (half.x - 1.18), STOREY * 0.5, (k - 2.5) * (deep - 1.9) * 0.2)
			t.box(white, Vector3(0.1, STOREY, 0.1), at)
	for k in 7:
		var at := Vector3(lerpf(0.0, half.x - 1.4, k / 6.0), low + 0.3, 1.6 * sin(k * 2.1))
		t.ball(green, 0.75, at, Vector3(1.2, 0.7, 1.0), 8)  # coord-ok: a size
	# the tower
	var span := wide * 0.54
	var mid := -half.x + span * 0.5
	var top := half.y * 2.0 - 1.0
	t.box(dark, Vector3(span - 1.0, 0.9, deep - 1.2), Vector3(mid, low + 0.45, 0.0))
	var tall := top - low - 0.9
	var center := Vector3(mid, low + 0.9 + tall * 0.5, 0.0)
	t.box(glass, Vector3(span - 0.5, tall, deep - 0.9), center)
	var floors := roundi(tall / STOREY)
	for k in floors + 1:
		var y := low + 0.9 + tall * k / floors
		t.box(white, Vector3(span, 0.34, deep - 0.3), Vector3(mid, y, 0.0))
	var bays := 6
	for f in floors:
		var y0 := low + 0.9 + tall * f / floors
		var y1 := low + 0.9 + tall * (f + 1) / floors
		for k in bays + 1:
			var x := mid - span * 0.5 + 0.2 + (span - 0.4) * k / bays
			var lean := 0.34 if (f + k) % 2 == 0 else -0.34
			var fin := Vector3(0.0, y1 - y0, lean)
			for z: float in [-1.0, 1.0]:
				var at := Vector3(x, (y0 + y1) * 0.5, z * (deep * 0.5 - 0.32))
				var rot := Basis(Vector3.BACK, clampf(lean * 0.35, -0.12, 0.12))
				t.box(white, Vector3(0.3, fin.length() * 0.96, 0.3), at, rot)
	t.box(white, Vector3(span * 0.5, 1.0, deep * 0.6), Vector3(mid + span * 0.2, top + 0.5, -0.8))
	t.box(pool, Vector3(span * 0.36, 0.1, deep * 0.7), Vector3(mid - span * 0.26, top + 0.24, 0.6))


# --- the fàbrica ------------------------------------------------------------


## A distillery from 1870 or so. To the sea it is one long blank wall with its name
## painted on, as Santtu remembers the real one; the windows and the gate look on
## the line. Three halls under tiles, a low parapet in front of them.
static func _works(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var wall := ToyMesh.paint(cache, "_sea_plaster", PLASTER, 0.95)
	var brick := ToyMesh.paint(cache, "_sea_brick", BRICK, 0.92)
	var tile := ToyMesh.paint(cache, "_sea_tile", TILE, 0.9)
	var was := t.frame
	var wide := half.x * 2.0
	var deep := half.z * 2.0
	t.box(wall, Vector3(wide, WORKS_WALL, deep), Vector3.UP * WORKS_WALL * 0.5)
	t.box(brick, Vector3(wide + 0.08, 0.6, deep + 0.08), Vector3.UP * 0.3)
	t.box(brick, Vector3(wide + 0.24, 0.24, deep + 0.24), Vector3.UP * (WORKS_WALL - 0.12))
	t.box(wall, Vector3(wide, 0.7, 0.3), Vector3(0.0, WORKS_WALL + 0.35, half.z - 0.15))
	t.box(brick, Vector3(wide + 0.1, 0.12, 0.44), Vector3(0.0, WORKS_WALL + 0.76, half.z - 0.15))
	var halls := 3
	var span := wide / halls
	for k in halls:
		var x := -half.x + span * (k + 0.5)
		var back := -half.z - 0.2
		var ridge := WORKS_WALL + 2.3
		for side: float in [-1.0, 1.0]:
			var low := x + side * span * 0.5
			var eave_a := Vector3(low, WORKS_WALL, back)
			var eave_b := Vector3(low, WORKS_WALL, half.z - 0.3)
			var top_a := Vector3(x, ridge, back)
			var top_b := Vector3(x, ridge, half.z - 0.3)
			var up := Vector3(side * 2.3, span * 0.5, 0.0).normalized()
			t.sheet(tile, [eave_a, eave_b, top_b, top_a], up)
		for z: float in [back + 0.2, half.z - 0.32]:
			var way := Vector3.FORWARD if z < 0.0 else Vector3.BACK
			var a := Vector3(x - span * 0.5, WORKS_WALL, z)
			var b := Vector3(x + span * 0.5, WORKS_WALL, z)
			var c := Vector3(x, ridge - 0.04, z)
			t.sheet(wall, [a, b, c, c], way)
	# the side to the line: tall windows between brick piers, and the gate
	var bays := roundi(wide / 3.6)
	var lying := Basis(Vector3.RIGHT, PI * 0.5)
	for k in bays:
		var x := lerpf(-half.x, half.x, (k + 0.5) / bays)
		var gate := k == 2
		var w := 2.6 if gate else 1.5
		var high := 2.6 if gate else 4.2
		var from := 0.6 if gate else 1.6
		var size := Vector3(w + 0.36, high - from + 0.18, 0.1)
		var at := Vector3(x, (high + from - 0.18) * 0.5, -half.z + 0.02)
		t.box(brick, size, at)
		t.cylinder(brick, w * 0.5 + 0.18, w * 0.5 + 0.18, 0.1, Vector3(x, high, at.z), 20, lying)
		t.frame.basis = was.basis * Basis(Vector3.UP, PI)
		var foot := Vector3(-x, from, half.z + 0.02)
		if gate:
			Openings.door(t, foot, Vector2(w, high - from), cache, true)
		else:
			Openings.window(t, foot, Vector2(w, high - from), cache, true, SASH)
		t.frame = was
	# and an end wall's window each, high up
	for side: float in [-1.0, 1.0]:
		t.box(brick, Vector3(0.1, 1.9, 2.7), Vector3(side * half.x, 4.6, 0.0))  # coord-ok: a size
		t.frame.basis = was.basis * Basis(Vector3.UP, side * PI * 0.5)
		Openings.window(t, Vector3(0.0, 3.8, half.x), Vector2(2.4, 1.6), cache, false, SASH)
		t.frame = was


# --- the bars ---------------------------------------------------------------


## One floor of glass doors under a flat roof, an awning out over the tables.
static func _bar(t: ToyMesh, s: Solid, cache: Dictionary[String, Material]) -> void:
	var half := s.half
	var pick := int(s.id.trim_prefix(BAR)) % AWNINGS.size()
	var wall := ToyMesh.paint(cache, "_sea_cream", CREAM, 0.9)
	var white := ToyMesh.paint(cache, "_sea_white", WHITE, 0.7)
	var dark := ToyMesh.paint(cache, "_sea_dark", DARK, 0.3)
	var cloth := ToyMesh.cloth(cache, "_sea_awning%d" % pick, AWNINGS[pick])
	var tall := half.y * 2.0
	var deep := half.z * 2.0 - 0.1
	var back := 0.0
	var front := back + deep * 0.5
	t.box(
		wall, Vector3(half.x * 2.0 - 0.1, tall - 0.3, deep), Vector3(0.0, tall * 0.5 - 0.15, back)
	)
	t.box(white, Vector3(half.x * 2.0, 0.3, deep + 0.2), Vector3(0.0, tall - 0.15, back))
	t.box(RoundHotel.lamp_lit(cache), Vector3(half.x * 1.7, 0.1, 0.06), Vector3(0.0, 2.28, front))
	var doors := maxi(2, roundi(half.x * 2.0 / 1.5))
	var step := (half.x * 2.0 - 0.7) / doors
	for k in doors:
		var x := -half.x + 0.35 + step * (k + 0.5)
		t.box(dark, Vector3(step - 0.14, 2.1, 0.1), Vector3(x, 1.15, front + 0.01))
		t.box(white, Vector3(0.08, 2.1, 0.14), Vector3(x, 1.15, front + 0.03))  # coord-ok: a size
	var a := Vector3(half.x - 0.2, 2.62, front + 0.02)
	var b := Vector3(half.x - 0.2, 2.24, half.z + AWNING)
	var flip := Vector3(-1.0, 1.0, 1.0)  # coord-ok: a size
	var slope := Vector3(0.0, 0.9, 0.36).normalized()  # coord-ok: a size
	t.sheet(cloth, [a * flip, a, b, b * flip], slope)
	var hem := Vector3.DOWN * 0.2
	t.sheet(cloth, [b * flip, b, b + hem, b * flip + hem], Vector3.BACK)
	# its name on a board along the roof's edge
	var board := ToyMesh.paint(cache, "_sea_board%d" % pick, AWNINGS[pick].darkened(0.25), 0.7)
	t.box(board, Vector3(BOARD, 0.8, 0.1), Vector3(0.0, tall + 0.42, half.z + 0.12))
	if pick % 2 == 0:
		_roof_terrace(t, Vector3(half.x, tall, half.z), pick, cache)
		return
	# the machines on the roof, and a skylight
	for k in 3:
		var unit := Vector3(1.0, 0.6, 0.8)  # coord-ok: a size
		t.box(white, unit, Vector3(half.x * (0.3 + 0.2 * k), tall + 0.3, back - half.z * 0.5))
	t.box(dark, Vector3(half.x * 0.7, 0.35, 1.4), Vector3(-half.x * 0.4, tall + 0.17, back))


## A bar with tables on its roof: a rail round it, a timber shade on posts over
## one half and parasols over the other. `half.y` is how high the roof is.
static func _roof_terrace(
	t: ToyMesh, half: Vector3, pick: int, cache: Dictionary[String, Material]
) -> void:
	var white := ToyMesh.paint(cache, "_sea_white", WHITE, 0.7)
	var wood := ToyMesh.paint(cache, "_sea_timber", TIMBER, 0.9)
	var cloth := ToyMesh.cloth(cache, "_sea_awning%d" % pick, AWNINGS[pick])
	var y := half.y
	var x := half.x - 0.12
	var z := half.z - 0.12
	for up: float in [0.5, 0.98]:
		for side: float in [-1.0, 1.0]:
			t.box(white, Vector3(0.05, 0.05, z * 2.0), Vector3(side * x, y + up, 0.0))
			t.box(white, Vector3(x * 2.0, 0.05, 0.05), Vector3(0.0, y + up, side * z))
	var posts := roundi(half.x)
	for k in posts + 1:
		for side: float in [-1.0, 1.0]:
			var at := Vector3(lerpf(-x, x, k / float(posts)), y + 0.5, side * z)
			t.box(white, Vector3(0.05, 1.0, 0.05), at)  # coord-ok: a size
	var from := -half.x + 0.4
	var to := -0.3
	for cx: float in [from, to]:
		for side: float in [-1.0, 1.0]:
			t.box(wood, Vector3(0.14, 2.4, 0.14), Vector3(cx, y + 1.2, side * (z - 0.4)))  # coord-ok: a size
		t.box(wood, Vector3(0.14, 0.18, z * 2.0 - 0.4), Vector3(cx, y + 2.45, 0.0))
	var slats := roundi((z * 2.0 - 0.6) / 0.42)
	for k in slats + 1:
		var at := Vector3((from + to) * 0.5, y + 2.6, lerpf(-z + 0.3, z - 0.3, k / float(slats)))
		t.box(wood, Vector3(to - from + 0.6, 0.12, 0.09), at)
	for k in 2:
		var foot := Vector3(half.x * (0.3 + 0.4 * k), y, 0.7 if k == 0 else -0.7)
		t.cylinder(white, 0.03, 0.03, 2.3, foot + Vector3.UP * 1.15, 6)
		var shade := PackedVector2Array([Vector2(1.25, 0.0), Vector2(0.0, 0.5)])
		t.lathe(cloth, shade, foot + Vector3.UP * 1.95, 8)
		t.cylinder(white, 0.42, 0.42, 0.05, foot + Vector3.UP * 0.74, 12)
	for k in 3:
		var at := Vector3(lerpf(from + 0.7, to - 0.7, k * 0.5), y, 0.9 if k % 2 else -0.7)
		t.cylinder(white, 0.4, 0.4, 0.05, at + Vector3.UP * 0.74, 12)
		t.cylinder(white, 0.04, 0.04, 0.72, at + Vector3.UP * 0.36, 6)


## A bar on the sand: a deck, a counter all round, posts and a reed roof.
static func _xiringuito(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var wood := ToyMesh.paint(cache, "_sea_timber", TIMBER, 0.9)
	var white := ToyMesh.paint(cache, "_sea_white", WHITE, 0.7)
	var reed := ToyMesh.paint(cache, "_sea_reed", REED, 1.0)
	var dark := ToyMesh.paint(cache, "_sea_dark", DARK, 0.3)
	var blue := ToyMesh.paint(cache, "_sea_blue", AWNINGS[1], 0.7)
	var tall := half.y * 2.0
	var x := half.x - 0.35
	var z := half.z - 0.35
	t.box(wood, Vector3(half.x * 2.0, 0.12, half.z * 2.0), Vector3.UP * 0.06)
	for side: float in [-1.0, 1.0]:
		t.box(blue, Vector3(x * 2.0, 0.95, 0.12), Vector3(0.0, 0.6, side * (z - 0.1)))
		t.box(wood, Vector3(x * 2.0 + 0.2, 0.08, 0.42), Vector3(0.0, 1.1, side * z))
		t.box(blue, Vector3(0.12, 0.95, z * 2.0), Vector3(side * (x - 0.1), 0.6, 0.0))
		for end: float in [-1.0, 1.0]:
			var post := Vector3(side * x, tall * 0.4, end * z)
			t.box(white, Vector3(0.14, tall * 0.8, 0.14), post)
	# the back bar: a fridge, shelves and what is on them
	t.box(dark, Vector3(1.0, 1.8, 0.6), Vector3(-x * 0.55, 1.0, 0.0))  # coord-ok: a size
	t.box(wood, Vector3(1.8, 0.06, 0.4), Vector3(x * 0.3, 1.5, 0.0))  # coord-ok: a size
	for k in 7:
		var hue := AWNINGS[k % AWNINGS.size()].lightened(0.2)
		var glass := ToyMesh.paint(cache, "_sea_bottle%d" % (k % AWNINGS.size()), hue, 0.2)
		t.cylinder(glass, 0.05, 0.03, 0.28, Vector3(x * 0.3 - 0.75 + 0.25 * k, 1.67, 0.0), 6)
	t.box(RoundHotel.lamp_lit(cache), Vector3(x * 1.6, 0.05, 0.08), Vector3(0.0, tall * 0.78, 0.0))
	# the roof: reeds laid thick, hipped, a second layer on the first
	var shape := Basis.from_scale(Vector3(half.x, 1.0, half.z) * Vector3(sqrt(2.0), 1.0, sqrt(2.0)))
	for k in 2:
		var foot := tall * (0.77 + 0.09 * k)
		var out := 1.0 - 0.42 * k
		var hip := PackedVector2Array(
			[
				Vector2(0.0, 0.0),
				Vector2(out, 0.0),
				Vector2(out, 0.14),
				Vector2(0.06, tall * 0.13 + 0.02)
			]
		)
		t.lathe(reed, hip, Vector3.UP * foot, 4, shape)


# --- the bridge and the light -----------------------------------------------


## The red bridge's side: two chords, a post a panel and a cross in each.
static func _lattice(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var red := ToyMesh.paint(cache, "_sea_red", RED, 0.75, 0.1)
	var tall := half.y * 2.0
	var long := half.x * 2.0
	for y: float in [0.07, tall - 0.06]:
		t.box(red, Vector3(long, 0.12, half.z * 2.0), Vector3.UP * y)
	var n := maxi(1, roundi(long / PANEL))
	var wide := long / n
	for k in n + 1:
		var x := clampf(-half.x + wide * k, -half.x + 0.05, half.x - 0.05)
		t.box(red, Vector3(0.09, tall, half.z * 1.7), Vector3(x, tall * 0.5, 0.0))
	var rise := tall - 0.2
	var angle := atan2(rise, wide)
	for k in n:
		var mid := Vector3(-half.x + wide * (k + 0.5), tall * 0.5, 0.0)
		for way: float in [-1.0, 1.0]:
			var bar := Vector3(Vector2(wide, rise).length() - 0.12, 0.055, 0.03)
			t.box(red, bar, mid + Vector3.BACK * 0.02 * way, Basis(Vector3.BACK, angle * way))


## Blind arches down the outer wall of one of the bridge's flights, as tall as
## the steps behind let them be. `wall` is the flight's highest piece of wall,
## `foot` where the flight starts (x) and `out` which way the wall looks (z).
static func arches(
	wall: Solid, foot: float, out: float, cache: Dictionary[String, Material]
) -> MeshInstance3D:
	var t := ToyMesh.new()
	var ring := ToyMesh.paint(cache, "_sea_ring", CREAM, 0.9)
	var hollow := ToyMesh.paint(cache, "_sea_hollow", LOUVER.darkened(0.45), 1.0)
	var from := wall.center.x + wall.half.x
	var top := wall.top() - 0.9
	var face := wall.center.z + out * (wall.half.z + 0.01)
	var lying := Basis(Vector3.RIGHT, PI * 0.5)
	var x := from - 1.2
	while x < foot:
		var share := clampf((x + ARCH - from) / (foot - from), 0.0, 1.0)
		var high := lerpf(top, wall.bottom(), share) - wall.bottom() - ARCH - 0.7
		if high < 0.9:
			break
		for part: Array in [[ring, 0.22, 0.05], [hollow, 0.0, 0.08]]:
			var mat: Material = part[0]
			var grow: float = part[1]
			var deep: float = part[2]
			var r := ARCH * 0.5 + grow
			var y := wall.bottom() + high
			t.box(mat, Vector3(r * 2.0, high, deep), Vector3(x, wall.bottom() + high * 0.5, face))
			t.cylinder(mat, r, r, deep, Vector3(x, y, face), 20, lying)
		x += ARCH + 1.1
	var mi := MeshInstance3D.new()
	mi.name = "Arches_%s" % wall.id
	mi.mesh = t.mesh()
	return mi


## What carries the red bridge: a riveted beam under each side and one across
## every other meter.
static func dress_bridge(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var red := ToyMesh.paint(cache, "_sea_red", RED, 0.75, 0.1)
	var t := ToyMesh.new()
	var long := s.half.z * 2.0
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * (s.half.x - 0.08), -s.half.y - 0.18, 0.0)
		t.box(red, Vector3(0.14, 0.4, long), at)
	for k in roundi(long / 2.0) + 1:
		var z := clampf(-s.half.z + 2.0 * k, -s.half.z + 0.1, s.half.z - 0.1)
		t.box(red, Vector3(s.half.x * 2.0, 0.2, 0.16), Vector3(0.0, -s.half.y - 0.1, z))
	var mi := MeshInstance3D.new()
	mi.name = "RedBeams"
	mi.mesh = t.mesh()
	node.add_child(mi)


## The light at the breakwater's end: white, two green bands, a lantern.
static func _lighthouse(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var white := ToyMesh.paint(cache, "_sea_white", WHITE, 0.7)
	var green := ToyMesh.paint(cache, "_sea_beacon", BEACON, 0.6)
	var dark := ToyMesh.paint(cache, "_sea_dark", DARK, 0.3)
	var r := half.x
	var tall := half.y * 2.0
	var neck := tall * 0.74
	t.cylinder(white, r, r, 0.6, Vector3.UP * 0.3, 20)
	t.cylinder(white, r * 0.82, r * 0.56, neck, Vector3.UP * neck * 0.5, 20)
	for f: float in [0.36, 0.72]:
		var wide := lerpf(r * 0.82, r * 0.56, f) + 0.03
		t.cylinder(green, wide + 0.02, wide - 0.02, neck * 0.15, Vector3.UP * neck * f, 20)
	t.box(dark, Vector3(0.7, 1.7, 0.1), Vector3(0.0, 1.4, r * 0.8))  # coord-ok: a size
	t.cylinder(white, r * 0.86, r * 0.86, 0.16, Vector3.UP * neck, 20)
	for k in 10:
		var a := TAU * k / 10.0
		var post := Vector3(sin(a) * r * 0.8, neck + 0.45, cos(a) * r * 0.8)
		t.cylinder(green, 0.025, 0.025, 0.8, post, 5)
	var light := RoundHotel.lamp_lit(cache)
	t.cylinder(light, r * 0.4, r * 0.4, tall * 0.14, Vector3.UP * (neck + tall * 0.08), 12)
	t.cylinder(green, r * 0.54, 0.05, tall * 0.1, Vector3.UP * (tall * 0.95), 14)
