class_name CoastFurniture
extends RefCounted
## Badalona's own things (docs/specs/badalona.md): the railway's bank and
## bridges, the ropes and rails of the beach and the pier, the Dimoni on his
## float, the lifeguard's tower, parasols, showers and the bronze dog's plinth.
## Like FairFurniture: a solid's one mesh stays inside its collider, and what
## overhangs is above a standing human.

const EASEL_TRAY := Vector3(0.0, -0.12, 0.2)
const EASEL_CANVAS := Vector3(0.0, 0.24, 0.14)
## A picture's parts: color, size and place on the canvas, m.
const CANVAS := [
	[Color("#efe9da"), Vector3(0.72, 0.62, 0.03), Vector3.ZERO],  # coord-ok: a size
	[Color("#9cc4dc"), Vector3(0.64, 0.3, 0.034), Vector3(0.0, 0.12, 0.0)],  # coord-ok: a size
	[Color("#2f7f9c"), Vector3(0.64, 0.2, 0.034), Vector3(0.0, -0.14, 0.0)],  # coord-ok: a size
]
const BOAT := [
	[Color("#c8553f"), Vector3(0.24, 0.05, 0.04), Vector3(0.08, -0.1, 0.0)],  # coord-ok: a size
	[Color("#efe9da"), Vector3(0.1, 0.2, 0.04), Vector3(0.1, 0.03, 0.0)],  # coord-ok: a size
]
const CHURCH := [
	[Color("#d9a27a"), Vector3(0.24, 0.12, 0.04), Vector3(-0.06, 0.0, 0.0)],  # coord-ok: a size
	[Color("#d9a27a"), Vector3(0.07, 0.24, 0.042), Vector3(0.04, 0.06, 0.0)],  # coord-ok: a size
]
const KINDS: Array[String] = [
	"rail_bank",
	"rail_deck",
	"rope_rail",
	"pier_rail",
	"dimoni",
	"bronze_dog",
	"lifeguard_tower",
	"parasol",
	"beach_shower",
	"breakwater",
	"old_column",
	"easel",
	"ping_pong",
	"fur-goneta",
]
const RED := Color("#a8281f")
const DARK := Color("#1f1a1b")
const FLAME := Color("#e08a2c")
const GOLD := Color("#d6a13c")
const CREAM := Color("#eee3cc")
const STONE := Color("#a8957a")
const COPING := Color("#c6b89e")
const BALLAST := Color("#7d766c")
const STEEL := Color("#8b9094")
const SLEEPER := Color("#54463a")
const TIMBER := Color("#a08058")
const ROPE := Color("#d8c493")
const TUBE := Color("#a7b3b7")
const BRONZE := Color("#6f5b39")
const BOTTLE := Color("#5f8f6a")
const WHITE := Color("#e9e4d8")
const TABLE := Color("#2f6f5a")
const SHADES: Array[Color] = [
	Color("#c9553f"), Color("#3f7f94"), Color("#d9a93f"), Color("#5f8a5b"), Color("#b0607c")
]
const NOSE := Vector3(0.0, -0.02, -1.06)  # in heads, from the middle of his
const CHIN := Vector3(0.0, -0.82, -0.55)
const COURSE := 0.55  # m of wall between its stone courses
const POST_STEP := 2.6  # m between a rope's posts
const RAIL_STEP := 1.9  # m between a pier rail's posts
const TIE_STEP := 0.9  # m between sleepers
const LINE_WALL := 0.34  # m thick, on each side of the line
const WALL_OVER := 0.85  # m its walls stand over the rails
const TRACKS: Array[float] = [-1.9, 1.9]  # m off the bank's middle
const GAUGE := 0.84  # m, half of it
const CANOPY := 1.25  # m, a parasol's reach
const CANOPY_DROP := 0.32  # m from its peak to its rim


## The one mesh for `s`, in its node's frame; null for another's kind.
static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if not s.kind.id in KINDS:
		return null
	var key := "coast %s %s %.2f %.2f" % [s.kind.id, s.variant, s.half.x, s.half.y]
	if not meshes.has(key):
		var t := ToyMesh.new()
		match s.kind.id:
			"rail_bank":
				_bank(t, s.half, cache)
			"rail_deck":
				_deck(t, s.half, cache)
			"fur-goneta":
				meshes[key] = Furgoneta.mesh(s.half, cache)
				return meshes[key]
			"ping_pong":
				_ping_pong(t, s.half, cache)
			"easel":
				_easel(t, s, cache)
			"old_column":
				_column(t, s.half, cache)
			"breakwater":
				_breakwater(t, s.half, cache)
			"rope_rail":
				_rope(t, s.half, cache)
			"pier_rail":
				_pier_rail(t, s.half, cache)
			"dimoni":
				_float(t, s.half, cache)
				_devil(t, s.half, cache)
			"bronze_dog":
				_plinth(t, s.half, cache)
			"lifeguard_tower":
				_tower(t, s.half, cache)
			"parasol":
				var pole := ToyMesh.paint(cache, "_coast_white", WHITE, 0.6)
				t.cylinder(pole, s.half.x, s.half.x, s.half.y * 2.0, Vector3.ZERO, 8)
			"beach_shower":
				_shower(t, s.half, cache)
		meshes[key] = t.mesh()
	return meshes[key]


## What is over anybody's head: a shower's arm, a parasol's striped canopy.
static func dress(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var t := ToyMesh.new()
	if s.kind.id == "beach_shower":
		var steel := ToyMesh.paint(cache, "_coast_tube", TUBE, 0.4, 0.5)
		var rose := Vector3(0.0, s.half.y - 0.04, -0.42)
		t.tube(steel, PackedVector3Array([Vector3.UP * (s.half.y - 0.04), rose]), 0.035, 7)
		t.cylinder(steel, 0.11, 0.06, 0.07, rose + Vector3.DOWN * 0.05, 10)
	else:
		_canopy(t, s, cache)
	var part := MeshInstance3D.new()
	part.name = "Over"
	part.mesh = t.mesh()
	part.visibility_range_end = GreyboxBuilder.RANGE_LARGE
	node.add_child(part)


static func _canopy(t: ToyMesh, s: Solid, cache: Dictionary[String, Material]) -> void:
	var pick := absi(s.id.hash()) % SHADES.size()
	var paint := ToyMesh.paint(cache, "_coast_shade_%d" % pick, SHADES[pick], 0.9)
	var pale := ToyMesh.paint(cache, "_coast_white", WHITE, 0.6)
	var gores := 12
	var peak := Vector3.UP * s.half.y
	for k in gores:
		var a := _round(TAU * k / gores) * CANOPY + peak + Vector3.DOWN * CANOPY_DROP
		var b := _round(TAU * (k + 1) / gores) * CANOPY + peak + Vector3.DOWN * CANOPY_DROP
		var mat := paint if k % 2 == 0 else pale
		var out := (b - peak).cross(a - peak).normalized()
		out *= signf(out.y)
		t.sheet(mat, [peak, a, b, peak], out)
		t.sheet(mat, [peak, b, a, peak], -out)


static func _round(a: float) -> Vector3:
	return Vector3(cos(a), 0.0, sin(a))


## A point in a box by shares of its half size: -1 to 1 each way.
static func _in(half: Vector3, x: float, y: float, z: float) -> Vector3:
	return Vector3(half.x * x, half.y * y, half.z * z)


## The line at street level: a wall in courses under a coping on each side, and
## two tracks on ballast between them.
static func _bank(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var stone := ToyMesh.paint(cache, "_coast_stone", STONE, 0.92)
	var dark := ToyMesh.paint(cache, "_coast_joint", STONE.darkened(0.18), 0.95)
	var coping := ToyMesh.paint(cache, "_coast_coping", COPING, 0.85)
	var long := half.x * 2.0
	var tall := half.y * 2.0
	for z: float in [-1.0, 1.0]:
		var wall := z * (half.z - LINE_WALL * 0.5)
		t.box(stone, Vector3(long, tall - 0.14, LINE_WALL), Vector3(0.0, -0.07, wall))
		for k in floori((tall - 0.14) / COURSE):
			var y := -half.y + COURSE * (k + 1) - 0.03
			t.box(dark, Vector3(long, 0.04, LINE_WALL + 0.02), Vector3(0.0, y, wall))
		t.box(coping, Vector3(long, 0.14, LINE_WALL + 0.1), Vector3(0.0, half.y - 0.07, wall))
	_way(t, half, -half.y, half.y - WALL_OVER, cache)


## The line over an underpass: a riveted girder each side, as high as the walls
## it runs on from, and the ballast between.
static func _deck(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var iron := ToyMesh.paint(cache, "_coast_girder", Color("#5d6b62"), 0.6, 0.2)
	var plate := ToyMesh.paint(cache, "_coast_plate", Color("#4a564e"), 0.7, 0.2)
	var tall := half.y * 2.0
	for z: float in [-1.0, 1.0]:
		t.box(iron, Vector3(half.x * 2.0, tall, 0.3), Vector3(0.0, 0.0, z * (half.z - 0.15)))
		var ribs := maxi(2, roundi(half.x * 2.0 / 1.4))
		for k in ribs + 1:
			var x := (float(k) / ribs - 0.5) * (half.x * 2.0 - 0.12)
			t.box(plate, Vector3(0.1, tall * 0.86, 0.34), Vector3(x, 0.0, z * (half.z - 0.17)))
	var slab := 0.22
	t.box(
		plate, Vector3(half.x * 2.0, slab, half.z * 2.0 - 0.6), Vector3.UP * (slab * 0.5 - half.y)
	)
	_way(t, half, slab - half.y, half.y - WALL_OVER, cache)


## Ballast, sleepers and two pairs of rails, from `y` up to `top`.
static func _way(
	t: ToyMesh, half: Vector3, y: float, top: float, cache: Dictionary[String, Material]
) -> void:
	var gravel := ToyMesh.paint(cache, "_coast_ballast", BALLAST, 1.0)
	var tie := ToyMesh.paint(cache, "_coast_tie", SLEEPER, 0.95)
	var steel := ToyMesh.paint(cache, "_coast_rail", STEEL, 0.35, 0.6)
	var room := top - y
	var long := half.x * 2.0
	t.box(gravel, Vector3(long, room * 0.5, half.z * 2.0 - 0.9), Vector3.UP * (y + room * 0.25))
	for z in TRACKS:
		if z + GAUGE > half.z - 0.5:
			continue
		var ties := floori(long / TIE_STEP)
		for k in ties:
			var x := (float(k) + 0.5) / ties * long - half.x
			t.box(tie, Vector3(0.24, room * 0.3, GAUGE * 2.7), Vector3(x, y + room * 0.58, z))
		for side: float in [-GAUGE, GAUGE]:
			t.box(steel, Vector3(long, room * 0.25, 0.08), Vector3(0.0, y + room * 0.85, z + side))


## Wooden posts and a sagging rope: where the beach ends for today.
static func _rope(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var wood := ToyMesh.paint(cache, "_coast_timber", TIMBER, 0.9)
	var rope := ToyMesh.paint(cache, "_coast_rope", ROPE, 0.95)
	var n := maxi(1, roundi(half.x * 2.0 / POST_STEP))
	var r := half.z * 0.9
	for k in n + 1:
		var x := (float(k) / n - 0.5) * (half.x * 2.0 - r * 2.0)
		t.cylinder(wood, r, r * 0.9, half.y * 2.0, Vector3(x, 0.0, 0.0), 7)
		if k == n:
			continue
		var line := PackedVector3Array()
		for j in 6:
			var f := float(j) / 5.0
			var dip := half.y * (0.72 - 1.1 * f * (1.0 - f))
			line.append(Vector3(x + (half.x * 2.0 - r * 2.0) / n * f, dip, 0.0))
		t.tube(rope, line, r * 0.3, 5)


## The pier's rail: steel posts, a wide wooden handrail, five tight cables.
static func _pier_rail(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var steel := ToyMesh.paint(cache, "_coast_tube", TUBE, 0.4, 0.5)
	var wood := ToyMesh.paint(cache, "_coast_timber", TIMBER, 0.9)
	var n := maxi(1, roundi(half.x * 2.0 / RAIL_STEP))
	for k in n + 1:
		var x := (float(k) / n - 0.5) * (half.x * 2.0 - 0.06)
		t.box(steel, Vector3(0.06, half.y * 2.0, half.z * 1.4), Vector3(x, 0.0, 0.0))
	var cap := 0.07
	t.box(wood, Vector3(half.x * 2.0, cap, half.z * 2.0), Vector3.UP * (half.y - cap * 0.5))
	for k in 5:
		var y := lerpf(-0.75, 0.62, k / 4.0) * half.y
		t.box(steel, Vector3(half.x * 2.0, 0.018, 0.018), Vector3.UP * y)


## The Dimoni's float: a cart on four wheels, skirted in red and gold.
static func _float(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var red := ToyMesh.paint(cache, "_coast_red", RED, 0.8)
	var gold := ToyMesh.paint(cache, "_coast_gold", GOLD, 0.7)
	var dark := ToyMesh.paint(cache, "_coast_dark", DARK, 0.85)
	var wood := ToyMesh.paint(cache, "_coast_timber", TIMBER, 0.9)
	var bed := _in(half, 0.0, -0.68, 0.0)
	t.box(wood, Vector3(half.x * 2.0, 0.16, half.z * 2.0), bed)
	t.box(dark, Vector3(half.x * 1.86, half.y * 0.26, half.z * 1.86), _in(half, 0.0, -0.83, 0.0))
	var side := Basis(Vector3.RIGHT, PI * 0.5)
	for x: float in [-0.62, 0.62]:
		for z: float in [-0.9, 0.9]:
			var at := _in(half, x, -0.8, z)
			at.y = 0.52 - half.y
			t.cylinder(wood, 0.52, 0.52, 0.16, at, 14, side)
			t.cylinder(gold, 0.16, 0.16, 0.24, at, 8, side)
	# the skirt's points, red and gold, along the front and the back
	var points := 12
	for k in points:
		var x := (float(k) + 0.5) / points * 2.0 - 1.0
		for z: float in [-1.0, 1.0]:
			var top := _in(half, x, -0.66, z * 0.995)
			var wide := Vector3.RIGHT * half.x / points
			var tip := top + Vector3.DOWN * half.y * 0.17
			var mat := red if k % 2 == 0 else gold
			t.sheet(mat, [top - wide, top + wide, tip, tip], Vector3.BACK * z)


## The Dimoni himself, papier-mâché: sat on his heap of vine cuttings, a hand
## on his knee, a fork in the other, grinning at the town that will burn him.
static func _devil(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var red := ToyMesh.paint(cache, "_coast_red", RED, 0.8)
	var deep := ToyMesh.paint(cache, "_coast_deep", RED.darkened(0.3), 0.85)
	var dark := ToyMesh.paint(cache, "_coast_dark", DARK, 0.85)
	var gold := ToyMesh.paint(cache, "_coast_gold", GOLD, 0.7)
	var cream := ToyMesh.paint(cache, "_coast_cream", CREAM, 0.7)
	var flame := ToyMesh.paint(cache, "_coast_flame", FLAME, 0.7)
	# the heap he sits on
	for k in 11:
		var a := TAU * k / 11.0
		var foot := _in(half, cos(a) * 0.72, -0.62, sin(a) * 0.72)
		var top := _in(half, cos(a + 0.5) * 0.36, -0.36, sin(a + 0.5) * 0.36)
		t.tube(deep if k % 3 == 0 else dark, PackedVector3Array([foot, top]), 0.13, 5)
	var wide := Vector3(1.15, 1.0, 0.95)  # coord-ok
	t.ball(red, 0.95, _in(half, 0.0, -0.18, 0.05), wide, 16)
	t.ball(gold, 0.62, _in(half, 0.0, -0.2, -0.3), wide, 14)
	for side: float in [-1.0, 1.0]:
		# legs: thigh out, shin down, a hoof
		var hip := _in(half, side * 0.28, -0.4, -0.1)
		var knee := _in(half, side * 0.52, -0.26, -0.62)
		var heel := _in(half, side * 0.5, -0.56, -0.74)
		t.tube(red, PackedVector3Array([hip, knee]), 0.27, 9)
		t.ball(red, 0.29, knee, Vector3.ONE, 9)
		t.tube(red, PackedVector3Array([knee, heel]), 0.2, 9)
		t.ball(dark, 0.26, heel, Vector3.ONE, 9)
	# arms: the left on its knee, the right up on the fork
	var arm_l := PackedVector3Array(
		[_in(half, -0.36, 0.06, 0.0), _in(half, -0.66, -0.1, -0.3), _in(half, -0.52, -0.2, -0.62)]
	)
	var arm_r := PackedVector3Array(
		[_in(half, 0.36, 0.06, 0.0), _in(half, 0.66, 0.0, -0.24), _in(half, 0.76, 0.24, -0.4)]
	)
	for arm: PackedVector3Array in [arm_l, arm_r]:
		t.tube(red, arm, 0.18, 9)
		t.ball(red, 0.22, arm[1], Vector3.ONE, 8)
		t.ball(deep, 0.25, arm[2], Vector3.ONE, 9)
	_fork(t, half, dark, gold)
	_face(t, half, [red, deep, dark, cream, flame])


static func _fork(t: ToyMesh, half: Vector3, dark: Material, gold: Material) -> void:
	t.tube(
		dark,
		PackedVector3Array([_in(half, 0.78, -0.6, -0.4), _in(half, 0.76, 0.66, -0.4)]),
		0.07,
		8
	)
	t.tube(
		gold, PackedVector3Array([_in(half, 0.6, 0.66, -0.4), _in(half, 0.92, 0.66, -0.4)]), 0.07, 8
	)
	for x: float in [0.6, 0.76, 0.92]:
		var tine := PackedVector3Array([_in(half, x, 0.66, -0.4), _in(half, x, 0.92, -0.4)])
		t.tube(gold, tine, 0.055, 7)


## The head, bigger than it should be: brows, round yellow eyes, a grin of
## square teeth, a beard's point, black hair and two horns.
static func _face(t: ToyMesh, half: Vector3, mats: Array[Material]) -> void:
	var head := _in(half, 0.0, 0.36, -0.12)
	var r := 0.82
	var tall := Vector3(1.0, 1.08, 0.95)  # coord-ok
	t.ball(mats[0], r, head, tall, 18)
	for side: float in [-1.0, 1.0]:
		var out := Vector3(side * 0.36, 0.2, -0.84).normalized()
		t.ball(mats[3], 0.21, head + out * r * 0.93, Vector3.ONE, 12)
		t.ball(mats[2], 0.1, head + out * r * 0.93 + Vector3.FORWARD * 0.15, Vector3.ONE, 9)
		var brow := PackedVector3Array(
			[
				head + Vector3(side * 0.1, 0.32, -0.8) * r,
				head + Vector3(side * 0.4, 0.5, -0.82) * r,
				head + Vector3(side * 0.68, 0.62, -0.62) * r
			]
		)
		t.tube(mats[2], brow, 0.08, 7)
		# an ear and a horn
		var ear := head + Vector3(side * 1.0, 0.1, 0.05) * r
		t.tube(
			mats[0], PackedVector3Array([ear, ear + Vector3(side * 0.24, 0.2, 0.06), ear]), 0.12, 7
		)
		var horn := PackedVector3Array()
		for k in 6:
			var f := k / 5.0
			horn.append(
				head + Vector3(side * (0.42 + 0.42 * sin(f * 2.2)), 0.8 + 0.72 * f, -0.12 * f) * r
			)
		for k in 5:
			var girth := lerpf(0.17, 0.04, k / 4.0)
			t.tube(mats[3], PackedVector3Array([horn[k], horn[k + 1]]), girth, 8)
	t.ball(mats[1], 0.2, head + NOSE * r, Vector3.ONE, 10)
	# the grin: dark behind, a row of teeth, corners up
	var grin := PackedVector3Array()
	for k in 9:
		var a := (k / 8.0 - 0.5) * 1.5
		var low := -0.46 + 0.26 * absf(sin(a)) * absf(sin(a))
		grin.append(head + Vector3(sin(a) * 0.86, low, -cos(a) * 0.86) * r)
	t.tube(mats[2], grin, 0.15, 7)
	for k in range(1, 8):
		var at := grin[k] + (grin[k] - head).normalized() * 0.09
		var turn := Basis(Vector3.UP, -(k / 8.0 - 0.5) * 1.5)
		t.box(mats[3], Vector3(0.115, 0.17, 0.12), at, turn)  # coord-ok
	var chin := head + CHIN * r
	var beard := PackedVector2Array([Vector2(0.0, -0.42), Vector2(0.2, 0.06), Vector2(0.0, 0.16)])
	t.lathe(mats[2], beard, chin, 9)
	# hair in flames, from ear to ear
	for k in 9:
		var a := (k / 8.0 - 0.5) * PI * 0.9
		var root := head + Vector3(sin(a) * 0.72, cos(a) * 0.86, 0.12) * r
		var tuft := PackedVector2Array([Vector2(0.19, 0.0), Vector2(0.13, 0.16), Vector2(0.0, 0.4)])
		t.lathe(mats[4 if k % 2 == 0 else 2], tuft, root, 7, Basis(Vector3.BACK, -a * 0.7))


## The bronze dog's plinth, and the bottle at its foot.
static func _plinth(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var stone := ToyMesh.paint(cache, "_coast_coping", COPING, 0.85)
	var r := half.x
	var h := half.y
	var shape := PackedVector2Array(
		[
			Vector2(0.0, -h),
			Vector2(r, -h),
			Vector2(r, -h * 0.8),
			Vector2(r * 0.86, -h * 0.7),
			Vector2(r * 0.86, h * 0.75),
			Vector2(r, h * 0.85),
			Vector2(r, h),
			Vector2(0.0, h)
		]
	)
	t.lathe(stone, shape, Vector3.ZERO, 16)


## The lifeguard's chair: four splayed legs, a boarded cabin, a roof, a ladder.
static func _tower(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var white := ToyMesh.paint(cache, "_coast_white", WHITE, 0.6)
	var red := ToyMesh.paint(cache, "_coast_red", RED, 0.8)
	var wood := ToyMesh.paint(cache, "_coast_timber", TIMBER, 0.9)
	var leg := 0.07
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var foot := _in(half, x * 0.92, -1.0, z * 0.92)
			var top := _in(half, x * 0.72, 0.96, z * 0.72)
			t.tube(white, PackedVector3Array([foot, top]), leg, 7)
	t.box(wood, Vector3(half.x * 1.7, 0.1, half.z * 1.7), _in(half, 0.0, 0.02, 0.0))
	for k in 3:
		var y := 0.1 + 0.12 * k
		var plank := red if k == 1 else white
		for x: float in [-0.8, 0.8]:
			t.box(plank, Vector3(0.05, half.y * 0.1, half.z * 1.6), _in(half, x, y, 0.0))
		t.box(plank, Vector3(half.x * 1.6, half.y * 0.1, 0.05), _in(half, 0.0, y, -0.8))
	t.box(red, Vector3(half.x * 2.0, 0.08, half.z * 2.0), _in(half, 0.0, 0.96, 0.0))
	for x: float in [-0.25, 0.25]:
		var side := PackedVector3Array([_in(half, x, -1.0, 0.95), _in(half, x, 0.06, 0.82)])
		t.tube(wood, side, 0.04, 6)
	for k in 6:
		var y := lerpf(-0.88, -0.04, k / 5.0)
		t.box(wood, Vector3(half.x * 0.5, 0.05, 0.07), _in(half, 0.0, y, 0.95 - 0.1 * k / 5.0))


## A beach shower: a post, its arm's stub, a rose and a push button.
static func _shower(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var steel := ToyMesh.paint(cache, "_coast_tube", TUBE, 0.4, 0.5)
	var blue := ToyMesh.paint(cache, "_coast_blue", SHADES[1], 0.6)
	var r := half.x
	t.cylinder(steel, r, r, half.y * 2.0, Vector3.ZERO, 12)
	t.cylinder(blue, r * 1.12, r * 1.12, 0.3, Vector3.UP * half.y * 0.1, 12)


## Blocks of pale rock as tall as a person, tipped off a lorry and left as
## they fell.
static func _breakwater(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = roundi(half.x * 100.0)
	var tones: Array[Material] = []
	for k in 3:
		tones.append(
			ToyMesh.paint(cache, "_coast_rock_%d" % k, STONE.lightened(0.1 * k - 0.04), 0.96)
		)
	var core := Vector3(half.x * 2.0 - 0.4, half.y * 2.0 - 0.6, half.z * 2.0 - 0.9)
	t.box(tones[0], core, Vector3.DOWN * 0.3)
	var rows := 3
	var n := maxi(2, roundi(half.x * 2.0 / 1.35))
	for i in n:
		for j in rows:
			var side := (j - 1.0) * (half.z - 1.0)
			var size := Vector3(
				rng.randf_range(1.2, 1.7), rng.randf_range(0.9, 1.3), rng.randf_range(0.9, 1.3)
			)
			var turn := Basis.from_euler(
				Vector3(
					rng.randf_range(-0.4, 0.4), rng.randf_range(0.0, PI), rng.randf_range(-0.4, 0.4)
				)
			)
			var x := clampf((i + 0.5) * half.x * 2.0 / n - half.x, 1.0 - half.x, half.x - 1.0)
			var low := 0.55 if j == 1 else 0.95
			t.box(tones[rng.randi() % 3], size, Vector3(x, half.y - low, side), turn)


## A stone column out of an older building: a square foot, a shaft that
## tapers and a carved head.
static func _column(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var stone := ToyMesh.paint(cache, "_coast_old_stone", Color("#d9bd84"), 0.9)
	var r := half.x
	var tall := half.y * 2.0
	t.box(stone, Vector3(r * 1.4, 0.22, r * 1.4), Vector3.UP * (0.11 - half.y))
	t.cylinder(stone, r * 0.9, r * 0.72, 0.16, Vector3.UP * (0.3 - half.y), 12)
	t.cylinder(stone, r * 0.72, r * 0.6, tall - 0.98, Vector3.UP * (-0.11), 12)
	t.cylinder(stone, r * 0.62, r * 0.98, 0.42, Vector3.UP * (half.y - 0.39), 10)
	t.box(stone, Vector3(r * 1.4, 0.18, r * 1.4), Vector3.UP * (half.y - 0.09))


## The seafront's ping-pong table: green, white-lined, poured in concrete with
## a steel net, so the sea can have none of it.
static func _ping_pong(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var stone := ToyMesh.paint(cache, "_coast_stone", STONE, 0.95)
	var green := ToyMesh.paint(cache, "_coast_table", TABLE, 0.6)
	var white := ToyMesh.paint(cache, "_coast_white", WHITE, 0.6)
	var steel := ToyMesh.paint(cache, "_coast_tube", TUBE, 0.4, 0.5)
	var top := half.y - 0.15
	t.box(green, Vector3(half.x * 2.0, 0.07, half.z * 2.0), Vector3.UP * (top - 0.035))
	for side: float in [-1.0, 1.0]:
		var tall := top + half.y - 0.07
		var leg := Vector3(side * half.x * 0.55, tall * 0.5 - half.y, 0.0)
		t.box(stone, Vector3(0.3, tall, half.z * 1.5), leg)
		t.box(white, Vector3(half.x * 2.0, 0.004, 0.03), Vector3(0.0, top, side * (half.z - 0.03)))
		t.box(white, Vector3(0.03, 0.004, half.z * 2.0), Vector3(side * (half.x - 0.03), top, 0.0))
	t.box(white, Vector3(half.x * 2.0, 0.004, 0.012), Vector3(0.0, top, 0.0))
	t.box(steel, Vector3(0.018, 0.15, half.z * 2.0), Vector3(0.0, top + 0.075, 0.0))


## A painter's easel, and on it the view: sky, sea, the church on its rock or
## a boat. The canvas looks south.
static func _easel(t: ToyMesh, s: Solid, cache: Dictionary[String, Material]) -> void:
	var half := s.half
	var wood := ToyMesh.paint(cache, "_coast_easel", TIMBER, 0.85)
	var foot := -half.y
	for side: float in [-1.0, 1.0]:
		var leg := PackedVector3Array(
			[
				Vector3(side * (half.x - 0.06), foot, half.z - 0.08),
				Vector3(side * 0.06, half.y, 0.02)
			]
		)
		t.tube(wood, leg, 0.026, 6)
	var prop := PackedVector3Array(
		[Vector3(0.0, foot, 0.06 - half.z), Vector3(0.0, half.y * 0.8, 0.0)]
	)
	t.tube(wood, prop, 0.026, 6)
	t.box(wood, Vector3(half.x * 1.7, 0.05, 0.12), EASEL_TRAY)
	var lean := Basis(Vector3.RIGHT, -0.2)
	for part: Array in CANVAS + (BOAT if s.variant == "boat" else CHURCH):
		var color: Color = part[0]
		var size: Vector3 = part[1]
		var at: Vector3 = part[2]
		var paint := ToyMesh.paint(cache, "_coast_paint_%s" % color.to_html(), color, 0.8)
		t.box(paint, size, EASEL_CANVAS + lean * at, lean)
