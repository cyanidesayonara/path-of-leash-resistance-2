class_name PoolClub
extends RefCounted
## The swimming complex on Badalona's seafront (docs/specs/badalona.md): a long
## white house with changing rooms under a wave of a roof, and behind it, toward
## the sea, a terrace with two pools. Nobody of ours goes in: no dogs. The club's
## name is nobody's.

const HOUSE := "bad_piscina"
const KIND := "pool_deck"
const NAME := "PISCINES"
const WALLS := 0.6  # share of the parcel's height its walls surely fill
const WHITE := Color("#f2f1ea")
const BLUE := Color("#2c74b3")
const GLASS := Color("#4f7386")
const TILE := Color("#dfe7e4")
const EDGE := Color("#f7f5ee")
const WATER := Color("#3fb4c9")
const LINE := Color("#1f5f94")
const DECK := Color("#d8c3a0")
const STEEL := Color("#b9c3c6")
const RED := Color("#d2452f")
const SKINS: Array[Color] = [Color("#d9a07a"), Color("#8a5a3c"), Color("#efc3a0")]
const CAPS: Array[Color] = [Color("#f3eee2"), Color("#d2452f"), Color("#e8b02e"), Color("#2c74b3")]
const FLOOR := 0.62  # m, the terrace over the sand
const LANES := 6
const FLAT := Vector3(1.0, 0.85, 1.0)  # coord-ok: a cap
const AFLOAT := preload("res://world/shaders/afloat.gdshader")


static func house(s: Solid, cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	var half := s.half
	t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * half.y)
	var white := ToyMesh.paint(cache, "_pool_white", WHITE, 0.7)
	var blue := ToyMesh.paint(cache, "_pool_blue", BLUE, 0.6)
	var glass := ToyMesh.paint(cache, "_sea_glass", GLASS, 0.15, 0.3)
	var wide := half.x * 2.0
	var deep := half.z * 2.0
	var tall := half.y * 2.0
	var eaves := tall * 0.78
	t.box(white, Vector3(wide - 0.1, eaves, deep - 0.1), Vector3.UP * eaves * 0.5)
	t.box(blue, Vector3(wide, 0.5, deep), Vector3.UP * 0.25)
	# a wave of a roof, its crests along the street
	var rows := 48
	var top := func(k: int) -> Vector3:
		var f := float(k) / rows
		var y := eaves + 0.25 + (tall - eaves - 0.3) * (0.5 - 0.5 * cos(f * TAU * 3.0))
		return Vector3(lerpf(-half.x - 0.35, half.x + 0.35, f), y, 0.0)
	for k in rows:
		var a: Vector3 = top.call(k)
		var b: Vector3 = top.call(k + 1)
		var out := Vector3.BACK * (half.z + 0.45)
		var up := Vector3(a.y - b.y, b.x - a.x, 0.0).normalized()
		var down := Vector3.DOWN * 0.22
		t.sheet(blue, [a - out, b - out, b + out, a + out], up)
		t.sheet(white, [a - out + down, b - out + down, b + out + down, a + out + down], -up)
		for side: float in [-1.0, 1.0]:
			var e := out * side
			t.sheet(white, [a + e + down, a + e, b + e, b + e + down], Vector3.BACK * side)
			var foot := out * side * (half.z - 0.05) / (half.z + 0.45)
			var low := Vector3(1.0, 0.0, 1.0)  # coord-ok: a mask
			t.sheet(
				glass,
				[
					(a + foot) * low + Vector3.UP * (eaves - 0.05),
					a + foot + down,
					b + foot + down,
					(b + foot) * low + Vector3.UP * (eaves - 0.05)
				],
				Vector3.BACK * side
			)
	for side: float in [-1.0, 1.0]:
		var z := side * (half.z - 0.02)
		var bays := roundi(wide / 2.6)
		for k in bays:
			var x := lerpf(-half.x + 1.3, half.x - 1.3, k / float(bays - 1))
			var door := side < 0.0 and absi(k * 2 - bays + 1) <= 1
			if door:
				t.box(glass, Vector3(1.9, 2.5, 0.1), Vector3(x, 1.5, z))  # coord-ok
				continue
			for n in 2:  # portholes, one row over the other
				var at := Vector3(x, 1.7 + 2.35 * n, z)
				if n == 1 and absf(x) < 5.2:
					continue  # the name is there
				t.cylinder(blue, 0.62, 0.62, 0.12, at, 18, Basis(Vector3.RIGHT, PI * 0.5))
				t.cylinder(glass, 0.48, 0.48, 0.16, at, 18, Basis(Vector3.RIGHT, PI * 0.5))
	var whole := t.mesh()
	for side: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.UP, 0.0 if side > 0.0 else PI)
		var at := Vector3(0.0, 3.5 - half.y, side * (half.z + 0.05))
		Lettering.onto(whole, NAME, 1.05, 0.12, Transform3D(turn, at), blue)
	return whole


static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if s.kind.id != KIND:
		return null
	if not meshes.has(KIND):
		meshes[KIND] = _terrace(s.half, cache)
	return meshes[KIND]


## The terrace inside its collider: tiles, the big pool in its lanes, the small one
## and a rail of glass round it all.
static func _terrace(half: Vector3, cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * half.y)
	var white := ToyMesh.paint(cache, "_pool_white", WHITE, 0.7)
	var tile := ToyMesh.paint(cache, "_pool_tile", TILE, 0.6)
	var steel := ToyMesh.paint(cache, "_pool_steel", STEEL, 0.35, 0.6)
	t.box(
		white, Vector3(half.x * 2.0, FLOOR - 0.06, half.z * 2.0), Vector3.UP * (FLOOR - 0.06) * 0.5
	)
	t.box(tile, Vector3(half.x * 2.0 - 0.3, 0.12, half.z * 2.0 - 0.3), Vector3.UP * (FLOOR - 0.06))
	var big := Rect2(-half.x + 1.6, -half.z + 1.9, half.x * 1.32, half.z * 2.0 - 3.6)
	_pool(t, big, cache)
	_lanes(t, big, cache)
	_pool(t, Rect2(big.end.x + 1.4, -half.z + 1.9, half.x - 3.0 - big.end.x, half.z * 0.95), cache)
	for k in LANES:  # the blocks they dive from
		var z := lerpf(big.position.y, big.end.y, (k + 0.5) / LANES)
		var at := Vector3(big.position.x - 0.5, FLOOR + 0.22, z)
		t.box(white, Vector3(0.5, 0.42, 0.55), at)  # coord-ok
	var high := half.y * 2.0
	var pane := ToyMesh.paint(cache, "_pool_pane", Color(0.75, 0.9, 0.93, 0.3), 0.08)
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var rail := Vector2(half.x - 0.06, half.z - 0.06)
	var corners := PackedVector3Array(
		[
			Vector3(-rail.x, high - 0.04, -rail.y),
			Vector3(rail.x, high - 0.04, -rail.y),
			Vector3(rail.x, high - 0.04, rail.y),
			Vector3(-rail.x, high - 0.04, rail.y),
			Vector3(-rail.x, high - 0.04, -rail.y)
		]
	)
	t.tube(steel, corners, 0.03, 6)
	for k in 4:
		var a := corners[k]
		var b := corners[k + 1]
		var drop := Vector3.DOWN * (high - FLOOR - 0.06)
		var n := (b - a).cross(Vector3.UP).normalized()
		t.sheet(pane, [a + drop, a, b, b + drop], -n)
		var posts := roundi(a.distance_to(b) / 1.9)
		for j in posts:
			var foot := a.lerp(b, float(j) / posts) + drop * 0.5
			t.cylinder(steel, 0.022, 0.022, drop.length(), foot, 6)
	return t.mesh()


## Water a hand under a white rim.
static func _pool(t: ToyMesh, r: Rect2, cache: Dictionary[String, Material]) -> void:
	var edge := ToyMesh.paint(cache, "_pool_edge", EDGE, 0.5)
	var water := ToyMesh.paint(cache, "_pool_water", WATER, 0.05)
	var c := r.get_center()
	t.box(edge, Vector3(r.size.x + 0.7, 0.1, r.size.y + 0.7), Vector3(c.x, FLOOR + 0.02, c.y))
	t.box(water, Vector3(r.size.x, 0.04, r.size.y), Vector3(c.x, FLOOR + 0.07, c.y))


static func _lanes(t: ToyMesh, r: Rect2, cache: Dictionary[String, Material]) -> void:
	var red := ToyMesh.paint(cache, "_pool_red", RED, 0.6)
	var white := ToyMesh.paint(cache, "_pool_white", WHITE, 0.7)
	var dark := ToyMesh.paint(cache, "_pool_line", LINE, 0.2)
	for k in LANES:
		var z := lerpf(r.position.y, r.end.y, (k + 0.5) / LANES)
		var long := Vector3(r.size.x - 1.6, 0.006, 0.16)
		t.box(dark, long, Vector3(r.get_center().x, FLOOR + 0.092, z))
		if k == 0:
			continue
		z = lerpf(r.position.y, r.end.y, float(k) / LANES)
		var bits := roundi(r.size.x / 0.9)
		for j in bits:
			var x := lerpf(r.position.x, r.end.x, (j + 0.5) / bits)
			var size := Vector3(r.size.x / bits * 0.92, 0.07, 0.07)
			t.box(red if j % 2 == 0 else white, size, Vector3(x, FLOOR + 0.1, z))


## What stands over the terrace, and who is in the water.
static func dress(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var t := ToyMesh.new()
	t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * s.half.y)
	var half := s.half
	var white := ToyMesh.paint(cache, "_pool_white", WHITE, 0.7)
	var wood := ToyMesh.paint(cache, "_pool_deck", DECK, 0.9)
	for k in 3:
		var x := half.x - 1.7 - 2.1 * k
		var at := Vector3(x, FLOOR, half.z - 2.2)
		t.cylinder(white, 0.035, 0.035, 2.2, at + Vector3.UP * 1.1, 6)
		var cloth := ToyMesh.cloth(cache, "_pool_shade%d" % (k % 2), BLUE if k % 2 == 0 else WHITE)
		t.cylinder(cloth, 1.05, 0.05, 0.5, at + Vector3.UP * 2.3, 10)
		t.box(wood, Vector3(0.62, 0.24, 1.7), at + Vector3(0.75, 0.18, 0.3))  # coord-ok
	var part := MeshInstance3D.new()
	part.name = "Over"
	part.mesh = t.mesh()
	part.visibility_range_end = GreyboxBuilder.RANGE_LARGE
	node.add_child(part)
	var pool := Rect2(-half.x + 1.6, -half.z + 1.9, half.x * 1.32, half.z * 2.0 - 3.6)
	for k in 5:
		var head := ToyMesh.new()
		head.ball(_wet(SKINS[k % SKINS.size()]), 0.14, Vector3.UP * 0.02, Vector3.ONE, 9)
		head.ball(_wet(CAPS[k % CAPS.size()]), 0.15, Vector3.UP * 0.07, FLAT, 9)
		var mi := MeshInstance3D.new()
		mi.name = "Swimmer%d" % k
		mi.mesh = head.mesh()
		var z := lerpf(pool.position.y, pool.end.y, (k + 0.5) / LANES)
		var x := lerpf(pool.position.x + 1.0, pool.end.x - 1.0, fposmod(k * 0.37 + 0.12, 1.0))
		mi.position = Vector3(x, FLOOR + 0.1 - half.y, z)
		mi.visibility_range_end = 60.0
		node.add_child(mi)


static func _wet(col: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = AFLOAT
	m.set_shader_parameter("paint", col)
	m.set_shader_parameter("heave", 0.03)
	return m
