class_name ForestFurniture
extends RefCounted
## What stands in the woods of Collserola (docs/specs/collserola.md): picnic
## tables, a fallen trunk, the spring people fill bottles at, signposts, the
## mushrooms, and the man bent double over them. Like WorksFurniture: one mesh
## each, inside its collider.

const FORAGER := "forager"
const ROVELLONS := "rovellons"
const TIMBER := Color("#8a6a48")
const BARK := Color("#6a5443")
const CUT := Color("#cfa877")
const MOSS := Color("#6f8344")
const STONE := Color("#a99c86")
const WET := Color("#4f5a4e")
const WATER := Color("#a8cdd0")
const IRON := Color("#4c4f4c")
const REED := Color("#6f8443")
const REED_PALE := Color("#a7a45f")
const REED_HEAD := Color("#6b452b")
## Still water between trees, greener than the sea.
const POND := "sea_water_panta"
const POND_GREEN := Color("#4a6350")
const CAP := Color("#d8762f")
const CAP_RING := Color("#ad5520")
const STEM := Color("#e8b98a")
const LEAVES := Color("#84632f")
const JACKET := Color("#a5402e")
const TROUSERS := Color("#5c5a3e")
const BOOTS := Color("#3f3a30")
const SKIN := Color("#c9936b")
const HAIR := Color("#d8d3c8")
const BERET := Color("#2f3550")
const WICKER := Color("#b98a4c")
const SIGN := Color("#3f6b45")
const FACE_SIGN := Color("#efe6cf")
## How the mushrooms stand in their patch: x, z and size.
const PATCH: Array[Vector3] = [
	Vector3(0.0, 0.02, 1.0),  # coord-ok: where and how big
	Vector3(0.22, 0.12, 0.7),  # coord-ok: where and how big
	Vector3(-0.2, 0.16, 0.8),  # coord-ok: where and how big
	Vector3(-0.1, -0.22, 0.62),  # coord-ok: where and how big
	Vector3(0.17, -0.18, 0.5),  # coord-ok: where and how big
]


static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	var id := s.kind.id
	if id == "reeds":
		var key := "reeds_%.1f" % maxf(s.half.x, s.half.z)
		if not meshes.has(key):
			var bed := ToyMesh.new()
			_reeds(bed, s.half, cache)
			meshes[key] = bed.mesh()
		return meshes[key]
	if not id in [FORAGER, ROVELLONS, "picnic_table", "forest_log", "forest_spring", "trail_post"]:
		return null
	if not meshes.has(id):
		var t := ToyMesh.new()
		var foot := Vector3.DOWN * s.half.y
		match id:
			FORAGER:
				_forager(t, foot, cache)
			ROVELLONS:
				_rovellons(t, foot, cache)
			"picnic_table":
				_table(t, foot, s.half, cache)
			"forest_log":
				_log(t, foot, s.half, cache)
			"forest_spring":
				_spring(t, foot, s.half, cache)
			"trail_post":
				_post(t, foot, s.half, cache)
		meshes[id] = t.mesh()
	return meshes[id]


## Two benches and a top on one pair of trestles.
static func _table(t: ToyMesh, foot: Vector3, half: Vector3, cache: Dictionary) -> void:
	var wood := ToyMesh.paint(cache, "_wood_timber", TIMBER, 0.9)
	var long := half.x * 2.0
	for k in 4:
		var z := (k - 1.5) * 0.2
		t.box(wood, Vector3(long, 0.05, 0.18), foot + Vector3(0.0, half.y * 2.0 - 0.03, z))
	for side: float in [-1.0, 1.0]:
		for k in 2:
			var z := side * (half.z - 0.1 - k * 0.17)
			t.box(wood, Vector3(long, 0.045, 0.15), foot + Vector3(0.0, 0.43, z))
		var x := side * (half.x - 0.32)
		t.box(wood, Vector3(0.08, 0.07, half.z * 2.0), foot + Vector3(x, 0.38, 0.0))
		for lean: float in [-1.0, 1.0]:
			var leg := PackedVector3Array(
				[
					foot + Vector3(x, 0.0, lean * half.z * 0.72),
					foot + Vector3(x, half.y * 2.0 - 0.05, lean * 0.22)
				]
			)
			t.tube(wood, leg, 0.045, 5)


## A pine the wind had down, sawn at both ends, moss on its back.
static func _log(t: ToyMesh, foot: Vector3, half: Vector3, cache: Dictionary) -> void:
	var bark := ToyMesh.paint(cache, "_wood_bark", BARK, 0.95)
	var cut := ToyMesh.paint(cache, "_wood_cut", CUT, 0.85)
	var moss := ToyMesh.paint(cache, "_wood_moss", MOSS, 1.0)
	var r := half.y
	var mid := foot + Vector3.UP * r
	var ends := Vector3(half.x - 0.02, 0.0, 0.0)
	t.tube(bark, PackedVector3Array([mid - ends, mid + ends]), r * 0.98, 11)
	for side: float in [-1.0, 1.0]:
		var disc := PackedVector3Array([mid + ends * side, mid + ends * side * 1.012])
		t.tube(cut, disc, r * 0.86, 11)
	for k in 5:
		var x := (k - 2.0) * half.x * 0.36
		var lump := Vector3(1.7, 0.22, 0.8 + 0.2 * (k % 2))
		t.ball(moss, r * 0.5, mid + Vector3(x, r * 0.86, 0.02 * (k % 3)), lump, 8)
	var stub := mid + Vector3(half.x * 0.4, r * 0.4, 0.0)
	t.tube(bark, PackedVector3Array([stub, stub + Vector3(0.1, r * 0.9, r * 0.5)]), 0.05, 6)


## A stone slab against the bank, an iron spout and the trough under it.
static func _spring(t: ToyMesh, foot: Vector3, half: Vector3, cache: Dictionary) -> void:
	var stone := ToyMesh.paint(cache, "_wood_stone", STONE, 0.95)
	var wet := ToyMesh.paint(cache, "_wood_wet", WET, 0.35)
	var iron := ToyMesh.paint(cache, "_wood_iron", IRON, 0.5, 0.4)
	var water := ToyMesh.paint(cache, "_wood_water", WATER, 0.08)
	var moss := ToyMesh.paint(cache, "_wood_moss", MOSS, 1.0)
	var tall := half.y * 2.0
	var back := -half.z + 0.2
	t.box(stone, Vector3(half.x * 2.0, tall * 0.82, 0.38), foot + Vector3(0, tall * 0.41, back))
	t.box(stone, Vector3(half.x * 1.3, tall * 0.2, 0.36), foot + Vector3(0, tall * 0.9, back))
	t.box(wet, Vector3(0.34, tall * 0.42, 0.02), foot + Vector3(0, tall * 0.34, back + 0.2))
	var rim := half.z - 0.12
	t.box(stone, Vector3(half.x * 1.5, 0.42, 0.14), foot + Vector3(0, 0.21, rim))
	for side: float in [-1.0, 1.0]:
		var x := side * half.x * 0.68
		var deep := rim - back
		var arm := Vector3(0.14, 0.42, deep)
		t.box(stone, arm, foot + Vector3(x, 0.21, (rim + back) * 0.5))
		var on := foot + Vector3(x, 0.42, back + 0.24)
		t.ball(moss, 0.13, on, Vector3(1.3, 0.4, 1.0), 7)  # coord-ok: a size
	var pool := Vector3(half.x * 1.3, 0.02, rim - back)
	t.box(water, pool, foot + Vector3(0, 0.36, (rim + back) * 0.5))
	var spout := foot + Vector3(0.0, 0.92, back + 0.18)
	var lip := spout + Vector3.BACK * 0.2
	t.tube(iron, PackedVector3Array([spout, lip]), 0.035, 7)
	var falls := PackedVector3Array()
	for k in 6:
		var f := k / 5.0
		falls.append(lip + Vector3(0.0, -0.56 * f * f, 0.1 * f))
	t.tube(water, falls, 0.022, 6)


## Reeds along the shore: stalks out of dark water, some with a brown head on.
static func _reeds(t: ToyMesh, half: Vector3, cache: Dictionary) -> void:
	var green := ToyMesh.paint(cache, "_reed_green", REED, 0.95)
	var pale := ToyMesh.paint(cache, "_reed_pale", REED_PALE, 0.95)
	var head := ToyMesh.paint(cache, "_reed_head", REED_HEAD, 0.9)
	green.cull_mode = BaseMaterial3D.CULL_DISABLED
	pale.cull_mode = BaseMaterial3D.CULL_DISABLED
	var along := half.x >= half.z
	var long := maxf(half.x, half.z) - 0.05
	var wide := minf(half.x, half.z) - 0.08
	var none: Array[Vector2] = []
	var count := ceili(long * 2.0 * 7.0)
	for k in count:
		var f := (k + 0.5) / count * 2.0 - 1.0
		var across := sin(k * 2.399) * wide
		var x := f * long if along else across
		var z := across if along else f * long
		var root := Vector3(x, -half.y, z)
		var tall := half.y * 2.0 * (0.62 + 0.38 * absf(sin(k * 1.7)))
		var lean := Vector3(sin(k * 3.1), 0.0, cos(k * 1.9)) * 0.1
		var tip := root + Vector3.UP * tall + lean
		var side := Vector3(cos(k * 2.1), 0.0, sin(k * 2.1)) * 0.032
		var up := (Vector3.UP * 0.5 - lean).normalized()
		var mid := root.lerp(tip, 0.6) - lean * 0.2
		var mat := pale if k % 3 == 0 else green
		t.leaf(mat, [root - side, root + side, mid + side * 0.8], up, none)
		t.leaf(mat, [root - side, mid + side * 0.8, mid - side * 0.8], up, none)
		t.leaf(mat, [mid - side * 0.8, mid + side * 0.8, tip], up, none)
		if k % 6 == 1:
			var stalk := tip - lean * 0.4
			t.tube(head, PackedVector3Array([stalk + Vector3.DOWN * 0.2, stalk]), 0.028, 5)


## A post with two arms, painted ends and no lettering anybody could read.
static func _post(t: ToyMesh, foot: Vector3, half: Vector3, cache: Dictionary) -> void:
	var wood := ToyMesh.paint(cache, "_wood_timber", TIMBER, 0.9)
	var tall := half.y * 2.0
	t.tube(wood, PackedVector3Array([foot, foot + Vector3.UP * tall]), half.x * 0.9, 8)


## Rovellons: orange caps with rings on them, dished in the middle, in the
## needles they are never quite hidden by.
static func _rovellons(t: ToyMesh, foot: Vector3, cache: Dictionary) -> void:
	var cap := ToyMesh.paint(cache, "_mush_cap", CAP, 0.75)
	var ring := ToyMesh.paint(cache, "_mush_ring", CAP_RING, 0.8)
	var stem := ToyMesh.paint(cache, "_mush_stem", STEM, 0.85)
	var leaves := ToyMesh.paint(cache, "_mush_leaves", LEAVES, 1.0)
	t.ball(leaves, 0.4, foot, Vector3(1.05, 0.1, 0.95), 10)  # coord-ok: a size
	for p in PATCH:
		var at := foot + Vector3(p.x, 0.02, p.y)
		var tall := 0.13 * p.z
		var wide := 0.125 * p.z
		t.cylinder(stem, 0.034 * p.z, 0.045 * p.z, tall, at + Vector3.UP * tall * 0.5, 8)
		var dish := PackedVector2Array(
			[
				Vector2(wide * 0.3, tall - 0.01),
				Vector2(wide * 0.95, tall + 0.03 * p.z),
				Vector2(wide, tall + 0.05 * p.z),
				Vector2(wide * 0.75, tall + 0.062 * p.z),
				Vector2(0.0, tall + 0.035 * p.z)
			]
		)
		t.lathe(cap, dish, at, 12)
		var band := PackedVector2Array(
			[
				Vector2(wide * 0.62, tall + 0.058 * p.z),
				Vector2(wide * 0.55, tall + 0.061 * p.z),
				Vector2(wide * 0.48, tall + 0.053 * p.z)
			]
		)
		t.lathe(ring, band, at + Vector3.UP * 0.002, 12)


## He faces -z, bent at the hip, one hand down among the leaves, the basket on
## his other arm. He has noticed neither the boars nor you.
static func _forager(t: ToyMesh, foot: Vector3, cache: Dictionary) -> void:
	var jacket := ToyMesh.paint(cache, "_fora_jacket", JACKET, 0.9)
	var trousers := ToyMesh.paint(cache, "_fora_trousers", TROUSERS, 0.9)
	var boots := ToyMesh.paint(cache, "_fora_boots", BOOTS, 0.8)
	var skin := ToyMesh.paint(cache, "_fora_skin", SKIN, 0.8)
	var hair := ToyMesh.paint(cache, "_fora_hair", HAIR, 0.9)
	var beret := ToyMesh.paint(cache, "_fora_beret", BERET, 0.95)
	var wicker := ToyMesh.paint(cache, "_fora_wicker", WICKER, 0.9)
	var cap := ToyMesh.paint(cache, "_mush_cap", CAP, 0.75)
	var hip := foot + Vector3(0.0, 0.86, 0.2)  # coord-ok: a size
	for side: float in [-1.0, 1.0]:
		var top := hip + Vector3(side * 0.09, 0.0, 0.0)
		var knee := foot + Vector3(side * 0.12, 0.47, 0.06)
		var ankle := foot + Vector3(side * 0.13, 0.12, 0.14)
		t.tube(trousers, PackedVector3Array([top, knee, ankle]), 0.082, 9)
		t.tube(boots, PackedVector3Array([ankle + Vector3.UP * 0.14, ankle]), 0.075, 8)
		var shoe := ankle + Vector3(0.0, -0.06, -0.05)  # coord-ok: a size
		t.box(boots, Vector3(0.11, 0.1, 0.26), shoe)  # coord-ok: a size
	t.ball(trousers, 0.15, hip, Vector3(1.05, 0.9, 1.0), 11)  # coord-ok: a size
	var chest := hip + Vector3(0.0, 0.13, -0.36)  # coord-ok: a size
	t.tube(jacket, PackedVector3Array([hip, hip.lerp(chest, 0.5), chest]), 0.17, 12)
	t.ball(jacket, 0.185, chest, Vector3(1.12, 0.85, 0.95), 12)  # coord-ok: a size
	var head := chest + Vector3(0.0, -0.02, -0.23)  # coord-ok: a size
	t.ball(skin, 0.125, head, Vector3.ONE, 13)
	t.ball(hair, 0.129, head + Vector3(0.0, 0.03, 0.03), Vector3.ONE, 13)  # coord-ok: a size
	var crown := head + Vector3(0.0, 0.1, 0.02)  # coord-ok: a size
	t.ball(beret, 0.15, crown, Vector3(1.0, 0.36, 1.0), 13)  # coord-ok: a size
	t.ball(skin, 0.032, head + Vector3(0.0, -0.05, -0.12), Vector3.ONE, 7)  # coord-ok: a size
	# the hand that picks, and the arm the basket hangs on
	var pick := foot + Vector3(-0.16, 0.2, -0.3)  # coord-ok: a size
	var left := chest + Vector3(-0.19, -0.02, 0.0)  # coord-ok: a size
	t.tube(jacket, PackedVector3Array([left, left.lerp(pick, 0.55), pick]), 0.05, 8)
	t.ball(skin, 0.05, pick, Vector3.ONE, 8)
	var found := pick + Vector3(0.0, -0.06, -0.03)  # coord-ok: a size
	t.ball(cap, 0.06, found, Vector3(1.0, 0.45, 1.0), 9)  # coord-ok: a size
	var right := chest + Vector3(0.19, -0.02, 0.0)  # coord-ok: a size
	var fist := foot + Vector3(0.28, 0.66, -0.12)  # coord-ok: a size
	t.tube(jacket, PackedVector3Array([right, fist]), 0.05, 8)
	t.ball(skin, 0.05, fist, Vector3.ONE, 8)
	var bowl := PackedVector2Array(
		[Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.14, 0.14), Vector2(0.12, 0.14)]
	)
	var basket := foot + Vector3(0.28, 0.32, -0.12)  # coord-ok: a size
	t.lathe(wicker, bowl, basket, 12)
	var grip := PackedVector3Array()
	for k in 9:
		var a := PI * k / 8.0
		grip.append(basket + Vector3(0.0, 0.13 + 0.2 * sin(a), 0.125 * cos(a)))
	t.tube(wicker, grip, 0.012, 5)
	for k in 5:
		var a := TAU * k / 5.0
		var at := basket + Vector3(0.06 * cos(a), 0.14, 0.06 * sin(a))
		t.ball(cap, 0.05, at, Vector3(1.0, 0.5, 1.0), 8)  # coord-ok: a size


## Its two arms, over everybody's head.
static func dress_post(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var t := ToyMesh.new()
	var foot := Vector3.DOWN * s.half.y
	var tall := s.half.y * 2.0
	var board := ToyMesh.paint(cache, "_wood_sign", SIGN, 0.8)
	var pale := ToyMesh.paint(cache, "_wood_face", FACE_SIGN, 0.8)
	for k in 2:
		var turn := Basis(Vector3.UP, 0.5 + 1.9 * k)
		var at := foot + Vector3.UP * (tall - 0.2 - 0.24 * k) + turn.x * 0.32
		t.box(board, Vector3(0.66, 0.18, 0.035), at, turn)  # coord-ok: a size
		t.box(pale, Vector3(0.44, 0.03, 0.045), at + Vector3.UP * 0.02, turn)  # coord-ok: a size
	var mi := MeshInstance3D.new()
	mi.name = "Arms"
	mi.mesh = t.mesh()
	node.add_child(mi)
