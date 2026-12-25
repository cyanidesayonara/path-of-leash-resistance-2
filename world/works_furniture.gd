class_name WorksFurniture
extends RefCounted
## What stands about the Three Chimneys (docs/specs/sant-adria.md): the painted
## walls, the waxed ledges, the fence round the yard, and the muralist with
## her crates of cans. Like GardenFurniture: a solid's one mesh stays inside
## its collider. Her arm and her can are the view's (view/spray_view.gd).

const KINDS: Array[String] = [
	"mural_wall",
	"skate_ledge",
	"works_fence",
	"muralist",
	"paint_crate",
	"works_silo",
	"oil_tank",
	"lattice_mast"
]
const LIVE := "mural_live"  # the wall she is at: bare until the view paints it
const SPRAYED := "sprayed"  # a wall nobody was asked about
const GATE := "gate"  # the works' own gates, blue
const GATE_BLUE := Color("#2f3f8f")
const TANK := Color("#dfdbd1")
const TANK_TAGGED := 2.6  # m
const MAST := Color("#8d9296")
const WHITEWASH := Color("#dcd8cc")
const LEDGE := Color("#a9a59b")
const WAX := Color("#4c4a4a")
const STEEL := Color("#858c8f")
const WOOD := Color("#b98a55")
const OVERALLS := Color("#e6e0d0")
const SHIRT := Color("#3f7f86")
const SKIN := Color("#b98560")
const HAIR := Color("#2b2330")
const MASK := Color("#50565a")
const CANS: Array[Color] = [
	Color("#ed9e29"), Color("#1a9999"), Color("#d13d6b"), Color("#3b6bc2"), Color("#7fb23c")
]
const POST_EVERY := 2.6  # m
const SHOULDER := 1.36  # m up, her
const HEAD := 1.57


static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if not s.kind.id in KINDS:
		return null
	var key := "works %s %s %.2f %.2f" % [s.kind.id, s.id, s.half.x, s.half.y]
	if not meshes.has(key):
		var t := ToyMesh.new()
		match s.kind.id:
			"mural_wall":
				_wall(t, s, cache)
			"skate_ledge":
				_ledge(t, s.half, cache)
			"works_fence":
				_fence(t, s, cache)
			"muralist":
				_muralist(t, s.half, cache)
			"paint_crate":
				_crate(t, s.half, cache)
			"works_silo":
				PowerStation.silo(t, s, cache)
			"oil_tank":
				_tank(t, s, cache)
			"lattice_mast":
				_mast(t, s.half, cache)
		meshes[key] = t.mesh()
	return meshes[key]


static func _wall(t: ToyMesh, s: Solid, cache: Dictionary[String, Material]) -> void:
	var size := s.half * 2.0
	var cap := Vector3(size.x, 0.12, size.z)
	var paint: Material = PowerStation.mural(cache, absi(s.id.hash()) % 40)
	if s.id.begins_with(LIVE):
		paint = ToyMesh.paint(cache, "_whitewash", WHITEWASH, 0.9)
	elif s.id.begins_with(SPRAYED):
		paint = PowerStation.concrete(cache, "wall", PowerStation.SAND, size.y)
	t.box(paint, Vector3(size.x, size.y - 0.12, size.z - 0.06), Vector3.DOWN * 0.06)
	t.box(ToyMesh.paint(cache, "_works_cap", LEDGE, 0.9), cap, Vector3.UP * (s.half.y - 0.06))


## Concrete, its front edge black with wax.
static func _ledge(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	t.box(ToyMesh.paint(cache, "_works_cap", LEDGE, 0.9), half * 2.0, Vector3.ZERO)
	var wax := ToyMesh.paint(cache, "_works_wax", WAX, 0.25)
	for z: float in [-1.0, 1.0]:
		var strip := Vector3(half.x * 1.7, 0.05, 0.05)
		t.box(wax, strip, Vector3(0.0, half.y - 0.02, z * (half.z - 0.02)))


## Posts and rails with bars between them, so the yard shows through.
static func _fence(t: ToyMesh, s: Solid, cache: Dictionary[String, Material]) -> void:
	var half := s.half
	var steel := ToyMesh.paint(cache, "_works_steel", STEEL, 0.5, 0.4)
	if s.id.begins_with(GATE):
		steel = ToyMesh.paint(cache, "_works_gate", GATE_BLUE, 0.6, 0.2)
	var posts := maxi(1, roundi(half.x * 2.0 / POST_EVERY))
	var thick := half.z * 2.0
	for k in posts + 1:
		var x := (k / float(posts) * 2.0 - 1.0) * (half.x - 0.04)
		t.box(steel, Vector3(0.08, half.y * 2.0, thick), Vector3(x, 0.0, 0.0))
	for y: float in [-0.86, 0.86]:
		t.box(steel, Vector3(half.x * 2.0, 0.06, thick * 0.5), Vector3.UP * half.y * y)
	var bars := roundi(half.x * 2.0 / 0.28)
	for k in bars:
		var x := ((k + 0.5) / bars * 2.0 - 1.0) * half.x
		t.box(steel, Vector3(0.025, half.y * 1.8, 0.025), Vector3(x, 0.0, 0.0))


## Overalls stiff with paint, a mask, her hair in a knot; -z is the wall's
## side, her right arm is up in the air and the view's.
static func _muralist(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var foot := Vector3.DOWN * half.y
	var cloth := ToyMesh.paint(cache, "_mural_overalls", OVERALLS, 0.9)
	var shirt := ToyMesh.paint(cache, "_mural_shirt", SHIRT, 0.9)
	var skin := ToyMesh.paint(cache, "_mural_skin", SKIN, 0.8)
	var hair := ToyMesh.paint(cache, "_mural_hair", HAIR, 0.8)
	for x: float in [-1.0, 1.0]:
		var hip := foot + Vector3(x * 0.09, 0.86, 0.0)
		var ankle := foot + Vector3(x * 0.12, 0.1, 0.0)
		t.tube(cloth, PackedVector3Array([hip, (hip + ankle) * 0.5, ankle]), 0.085, 8)
		t.box(hair, Vector3(0.1, 0.09, 0.24), ankle + Vector3(0.0, -0.05, -0.04))  # coord-ok: a size
	t.ball(cloth, 0.2, foot + Vector3.UP * 0.98, Vector3(0.95, 1.25, 0.72), 12)  # coord-ok: a size
	t.ball(shirt, 0.19, foot + Vector3.UP * 1.24, Vector3(1.0, 1.0, 0.72), 12)  # coord-ok: a size
	var shoulder := foot + Vector3(-0.19, SHOULDER, 0.0)
	var elbow := shoulder + Vector3(-0.07, -0.26, 0.02)  # coord-ok: a size
	var hand := elbow + Vector3(0.12, -0.12, -0.12)  # coord-ok: a size
	t.tube(shirt, PackedVector3Array([shoulder, elbow, hand]), 0.05, 7)
	t.ball(skin, 0.055, hand, Vector3.ONE, 8)
	var head := foot + Vector3.UP * HEAD
	t.ball(skin, 0.125, head, Vector3.ONE, 14)
	t.ball(hair, 0.135, head + Vector3(0.0, 0.03, 0.03), Vector3.ONE, 14)  # coord-ok: a size
	t.ball(hair, 0.06, head + Vector3(0.0, 0.1, 0.12), Vector3.ONE, 10)  # coord-ok: a size
	var mask := ToyMesh.paint(cache, "_mural_mask", MASK, 0.6)
	t.ball(mask, 0.075, head + Vector3(0.0, -0.04, -0.09), Vector3.ONE, 10)  # coord-ok: a size
	var dabs := 0
	for col in CANS:
		var dab := ToyMesh.paint(cache, "_can_%s" % col.to_html(), col, 0.4)
		var a := dabs * 1.3 - 2.0
		var out := HillFurniture.round_at(a, 0.15, 0.9 + 0.06 * dabs)
		t.ball(dab, 0.035, foot + out, Vector3.ONE, 6)
		dabs += 1


static func _crate(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var wood := ToyMesh.paint(cache, "_works_wood", WOOD, 0.85)
	var size := half * 2.0
	var low := size.y * 0.62
	for z: float in [-1.0, 1.0]:
		t.box(
			wood,
			Vector3(size.x, low, 0.03),
			Vector3(0.0, -half.y + low * 0.5, z * (half.z - 0.015))
		)
	for x: float in [-1.0, 1.0]:
		t.box(
			wood,
			Vector3(0.03, low, size.z),
			Vector3(x * (half.x - 0.015), -half.y + low * 0.5, 0.0)
		)
	t.box(wood, Vector3(size.x, 0.03, size.z), Vector3.DOWN * (half.y - 0.015))
	var cap := ToyMesh.paint(cache, "_works_steel", STEEL, 0.5, 0.4)
	for k in 10:
		var col := CANS[k % CANS.size()]
		var can := ToyMesh.paint(cache, "_can_%s" % col.to_html(), col, 0.4)
		@warning_ignore("integer_division")
		var at := Vector3((k % 5 - 2) * 0.125, -half.y + 0.16, (k / 5 - 0.5) * 0.2)
		t.cylinder(can, 0.045, 0.045, 0.24, at, 9)
		t.cylinder(cap, 0.02, 0.02, 0.05, at + Vector3.UP * 0.14, 7)


## A squat white tank for fuel oil, its paint coming off, a stair round it.
static func _tank(t: ToyMesh, s: Solid, cache: Dictionary[String, Material]) -> void:
	var r := s.radius()
	var foot := Vector3.DOWN * s.half.y
	var about := Vector3(s.center.x, s.center.z, r)
	var white := PowerStation.concrete(cache, "tank " + s.id, TANK, TANK_TAGGED, about)
	var tall := s.half.y * 2.0
	var side := PackedVector2Array(
		[
			Vector2(r, 0.0),
			Vector2(r, tall - 0.9),
			Vector2(r * 0.92, tall - 0.62),
			Vector2(r * 0.6, tall - 0.2),
			Vector2(0.0, tall)
		]
	)
	t.lathe(white, side, foot, 28)
	var steel := ToyMesh.paint(cache, "_works_steel", STEEL, 0.5, 0.4)
	for k in 9:  # up high, out of a body's reach
		var a := 0.9 + k * 0.11
		var at := foot + HillFurniture.round_at(a, r + 0.02, tall - 1.7 + k * 0.09)
		t.box(steel, Vector3(0.5, 0.05, 0.26), at, Basis(Vector3.UP, a))  # coord-ok: a size
	t.cylinder(steel, 0.35, 0.35, 0.3, foot + Vector3.UP * (tall + 0.05), 10)


## A lattice mast of the old switchyard: four legs drawing together, crossed
## braces, an arm at the top with its insulators.
static func _mast(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var steel := ToyMesh.paint(cache, "_works_mast", MAST, 0.5, 0.4)
	var clay := ToyMesh.paint(cache, "_works_insulator", PowerStation.RUST, 0.4)
	var foot := -half.y
	var tall := half.y * 2.0
	var wide := half.x - 0.07
	var bays := 8
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var low := Vector3(x * wide, foot, z * wide)
			var top := Vector3(x * wide * 0.45, foot + tall, z * wide * 0.45)
			t.tube(steel, PackedVector3Array([low, low.lerp(top, 0.5), top]), 0.045, 5)
	for k in bays:
		var a := k / float(bays)
		var b := (k + 1.0) / bays
		var ra := wide * lerpf(1.0, 0.45, a)
		var rb := wide * lerpf(1.0, 0.45, b)
		var s := 1.0 if k % 2 == 0 else -1.0
		for f: float in [-1.0, 1.0]:
			var p := Vector3(-s * ra, foot + tall * a, f * ra)
			var q := Vector3(s * rb, foot + tall * b, f * rb)
			t.tube(steel, PackedVector3Array([p, (p + q) * 0.5, q]), 0.022, 4)
			p = Vector3(f * ra, p.y, s * ra)
			q = Vector3(f * rb, q.y, -s * rb)
			t.tube(steel, PackedVector3Array([p, (p + q) * 0.5, q]), 0.022, 4)
	var arm := foot + tall - 0.5
	t.box(steel, Vector3(4.6, 0.12, 0.3), Vector3.UP * arm)  # coord-ok: a size
	t.box(steel, Vector3(4.6, 0.08, 0.08), Vector3.UP * (arm + 0.5))  # coord-ok: a size
	for k in 3:
		var x := (k - 1) * 2.05
		for j in 4:
			t.cylinder(clay, 0.13, 0.09, 0.1, Vector3(x, arm - 0.18 - j * 0.15, 0.0), 8)
