class_name MarketFurniture
extends RefCounted
## Els Encants and what stands round it (docs/specs/poblenou.md): the thin
## poles and the folded mirror they hold up, the feet of the chair seller's
## tower, the round glass tower across the way and the mill's chimney. A
## solid's one mesh stays inside its collider; the chairs that sway are the
## view's (view/chair_tower_view.gd).

const KINDS: Array[String] = ["market_pole", "chair_tower", "glass_tower", "mill_chimney"]
const ROOF := "pob_roof"
const FLOOR := "pob_encants"
const TOWER := "pob_torre"
const SHADER := preload("res://world/shaders/glass_tower.gdshader")
const STEEL := Color("#c9ced0")
const MIRROR := Color("#8b9ea8")
const GOLD := Color("#cdb68a")
const BRICK := Color("#9c5a41")
const SOOT := Color("#4a342b")
const LOBBY := Color("#40505a")
const FOLD := 5.0  # m, one pane of the roof
const DEEP := 1.5  # m between a fold's high and its low
const SHOWN: Array[Color] = [
	Color("#b5793a"), Color("#4a7a86"), Color("#a8584a"), Color("#5f8558"), Color("#d8cbb0")
]
const WOODS: Array[Color] = [
	Color("#a9713f"), Color("#c0443a"), Color("#e0ae3c"), Color("#4f7f8a"), Color("#e9e0cf")
]
const CLOTHS: Array[Color] = [
	Color("#8f3f3a"), Color("#3f6472"), Color("#c49a4a"), Color("#e2d6be")
]
const RUG := Vector2(2.6, 1.7)  # m
## Where the rugs lie (x, z), off the walks through the market.
const RUGS: Array[Vector2] = [
	Vector2(35.5, 30.5),
	Vector2(46.0, 31.0),
	Vector2(50.0, 31.2),
	Vector2(54.0, 30.8),
	Vector2(58.0, 31.0),
	Vector2(71.0, 30.6),
	Vector2(75.0, 30.9),
	Vector2(91.5, 33.5),
	Vector2(91.6, 37.5),
	Vector2(72.0, 35.0),
	Vector2(76.4, 38.0),
	Vector2(81.0, 38.4),
	Vector2(85.0, 38.0),
	Vector2(72.4, 44.6),
	Vector2(81.0, 45.0),
	Vector2(72.6, 50.4),
	Vector2(46.0, 42.0),
	Vector2(50.2, 42.4),
	Vector2(41.6, 41.6),
	Vector2(54.2, 42.2),
	Vector2(53.0, 47.0),
	Vector2(41.0, 47.6),
	Vector2(33.0, 49.0),
]
const SEAT := 0.42  # m, a chair's seat over its feet, and how wide it is


static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if not s.kind.id in KINDS:
		return null
	if not meshes.has("market " + s.kind.id):
		var t := ToyMesh.new()
		t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * s.half.y)
		var tall := s.half.y * 2.0
		match s.kind.id:
			"market_pole":
				var steel := ToyMesh.paint(cache, "_mkt_steel", STEEL, 0.35, 0.6)
				t.cylinder(steel, s.half.x * 0.9, s.half.x * 0.7, tall, Vector3.UP * tall * 0.5, 12)
				t.cylinder(steel, s.half.x, s.half.x, 0.12, Vector3.UP * 0.06, 12)
			"chair_tower":
				chair(t, cache, 0, Transform3D(Basis(Vector3.UP, 0.3), Vector3.ZERO))
			"glass_tower":
				_tower(t, s.half.x, tall, cache)
			"mill_chimney":
				_chimney(t, s.half.x, tall, cache)
		meshes["market " + s.kind.id] = t.mesh()
	return meshes["market " + s.kind.id]


## A cafe chair, `k` picking its paint, its feet on `at`'s floor.
static func chair(t: ToyMesh, cache: Dictionary[String, Material], k: int, at: Transform3D) -> void:
	var c := posmod(k, WOODS.size())
	var wood := ToyMesh.paint(cache, "_mkt_chair_%d" % c, WOODS[c], 0.7)
	var h := SEAT * 0.5
	var b := at.basis
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var leg := Vector3(x * (h - 0.03), SEAT * 0.5, z * (h - 0.03))
			t.box(wood, Vector3(0.04, SEAT, 0.04), at * leg, b)
		var back := Vector3(x * (h - 0.03), SEAT + 0.22, -h + 0.03)
		t.box(wood, Vector3(0.04, 0.44, 0.035), at * back, b)  # coord-ok: a size
	t.box(wood, Vector3(SEAT, 0.035, SEAT), at * Vector3(0.0, SEAT, 0.0), b)
	for y: float in [0.2, 0.38]:
		t.box(wood, Vector3(SEAT - 0.04, 0.07, 0.03), at * Vector3(0.0, SEAT + y, -h + 0.03), b)


## The roof: strips of mirror folded over the stalls, gold on top, and in
## their undersides the market, upside down.
static func dress_roof(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var t := ToyMesh.new()
	var gold := ToyMesh.paint(cache, "_mkt_gold", GOLD, 0.35, 0.45)
	var mirror := ToyMesh.paint(cache, "_mkt_mirror", MIRROR, 0.12, 0.35)
	var across := maxi(1, roundi(s.half.x * 2.0 / FOLD))
	var deep := maxi(1, roundi(s.half.z * 2.0 / FOLD))
	var size := Vector2(s.half.x * 2.0 / across, s.half.z * 2.0 / deep)
	for i in across:
		for j in deep:
			var at := Vector3((i + 0.5) * size.x - s.half.x, 0.0, (j + 0.5) * size.y - s.half.z)
			var tip := (1.0 if (i + j) % 2 == 0 else -1.0) * atan2(DEEP, size.x)
			var step := 0.5 * float((i * 3 + j * 5) % 4)
			var lie := Basis(Vector3.BACK, tip)
			var pane := Vector3(Vector2(size.x, DEEP).length(), 0.09, size.y + 0.02)
			t.box(gold, pane, at + Vector3.UP * (1.2 + step), lie)
			t.box(mirror, pane, at + Vector3.UP * (1.08 + step), lie)
			_reflect(t, i * 7 + j * 13, at + Vector3.UP * (1.02 + step), lie, size, cache)
	var mi := MeshInstance3D.new()
	mi.name = "Mirror"
	mi.mesh = t.mesh()
	node.add_child(mi)


## The market's floor: rugs laid out in rows, and on each what somebody's
## grandmother left behind.
static func dress_floor(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var t := ToyMesh.new()
	for n in RUGS.size():
		var at := Vector3(RUGS[n].x - s.center.x, s.half.y, RUGS[n].y - s.center.z)
		var turned := Basis(Vector3.UP, 0.1 * float(n % 3 - 1))
		var cloth := ToyMesh.paint(cache, "_mkt_rug_%d" % (n % 4), CLOTHS[n % 4], 0.95)
		var edge := ToyMesh.paint(cache, "_mkt_rug_%d" % ((n + 2) % 4), CLOTHS[(n + 2) % 4], 0.95)
		t.box(edge, Vector3(RUG.x, 0.012, RUG.y), at + Vector3.UP * 0.006, turned)
		var inner := Vector3(RUG.x - 0.24, 0.014, RUG.y - 0.24)
		t.box(cloth, inner, at + Vector3.UP * 0.009, turned)
		for k in 10:
			var x := (float(k % 5) - 2.0) * RUG.x * 0.18 + 0.05 * float((n * 7 + k * 3) % 5 - 2)
			var z := (float(k >> 2 & 1) - 0.5) * RUG.y * 0.45 + 0.04 * float((n + k * 5) % 5 - 2)
			_bargain(t, n * 3 + k * 7, at + turned * Vector3(x, 0.016, z), turned, cache)
	var mi := MeshInstance3D.new()
	mi.name = "Rugs"
	mi.mesh = t.mesh()
	node.add_child(mi)


## A plate, a book, a picture in its frame, a vase or a box of screws, all
## low enough to step over.
static func _bargain(
	t: ToyMesh, salt: int, at: Vector3, turned: Basis, cache: Dictionary[String, Material]
) -> void:
	var c := salt % WOODS.size()
	var paint := ToyMesh.paint(cache, "_mkt_chair_%d" % c, WOODS[c], 0.7)
	var pale := ToyMesh.paint(cache, "_mkt_chair_4", WOODS[4], 0.7)
	match salt % 5:
		0:
			t.cylinder(pale, 0.1, 0.13, 0.03, at + Vector3.UP * 0.015, 12)
			t.cylinder(paint, 0.07, 0.07, 0.008, at + Vector3.UP * 0.03, 12)
		1:
			t.box(paint, Vector3(0.17, 0.05, 0.24), at + Vector3.UP * 0.025, turned)  # coord-ok: a size
		2:
			t.box(paint, Vector3(0.36, 0.03, 0.28), at + Vector3.UP * 0.015, turned)  # coord-ok: a size
			t.box(pale, Vector3(0.26, 0.01, 0.18), at + Vector3.UP * 0.032, turned)  # coord-ok: a size
		3:
			t.ball(paint, 0.09, at + Vector3.UP * 0.08, Vector3(1.0, 0.9, 1.0), 10)  # coord-ok: a size
			t.cylinder(paint, 0.035, 0.05, 0.09, at + Vector3.UP * 0.19, 10)
		4:
			t.box(paint, Vector3(0.28, 0.1, 0.2), at + Vector3.UP * 0.05, turned)  # coord-ok: a size


## What a pane shows of the stalls under it: a few awnings, pale and small.
static func _reflect(
	t: ToyMesh,
	salt: int,
	at: Vector3,
	lie: Basis,
	size: Vector2,
	cache: Dictionary[String, Material]
) -> void:
	var awning := Vector3(1.3, 0.02, 0.8)  # coord-ok: a size
	for k in 5:
		var pick := (salt * 5 + k * 3) % SHOWN.size()
		var col := SHOWN[pick].lerp(MIRROR, 0.2)
		var mat := ToyMesh.paint(cache, "_mkt_shown_%d" % pick, col, 0.25)
		var x := (float((salt * 11 + k * 17) % 10) / 10.0 - 0.45) * (size.x - 1.6)
		var z := (float((salt * 23 + k * 29) % 10) / 10.0 - 0.45) * (size.y - 1.2)
		t.box(mat, awning, at + lie * Vector3(x, -0.02 - k * 0.004, z), lie)


## Straight for half its height, then drawn in to a blunt round tip.
static func _tower(t: ToyMesh, r: float, tall: float, cache: Dictionary[String, Material]) -> void:
	if not cache.has("_mkt_tower"):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("tall", tall)
		m.set_shader_parameter("girth", TAU * r)
		m.set_shader_parameter("low", -tall * 0.5)
		cache["_mkt_tower"] = m
	var lobby := ToyMesh.paint(cache, "_mkt_lobby", LOBBY, 0.2, 0.3)
	t.cylinder(lobby, r * 0.92, r * 0.92, 3.0, Vector3.UP * 1.5, 40)
	var line := PackedVector2Array([Vector2(r * 0.96, 2.8)])
	for k in 17:
		var up := k / 16.0
		var y := lerpf(tall * 0.45, tall, up)
		line.append(Vector2(r * 0.98 * sqrt(maxf(1.0 - pow(up, 2.4), 0.0)), y))
	t.lathe(cache["_mkt_tower"], line, Vector3.ZERO, 40)


static func _chimney(
	t: ToyMesh, r: float, tall: float, cache: Dictionary[String, Material]
) -> void:
	var brick := ToyMesh.paint(cache, "_mkt_brick", BRICK, 0.95)
	var soot := ToyMesh.paint(cache, "_mkt_soot", SOOT, 0.95)
	t.box(brick, Vector3(r * 1.38, 2.6, r * 1.38), Vector3.UP * 1.3)
	t.cylinder(brick, r * 0.92, r * 0.55, tall - 3.4, Vector3.UP * (2.6 + (tall - 3.4) * 0.5), 16)
	for k in 3:
		var y := tall - 0.8 + 0.22 * k
		t.cylinder(brick, r * (0.6 + 0.05 * k), r * (0.62 + 0.05 * k), 0.22, Vector3.UP * y, 16)
	t.cylinder(soot, r * 0.5, r * 0.5, 0.14, Vector3.UP * (tall - 0.07), 16)
