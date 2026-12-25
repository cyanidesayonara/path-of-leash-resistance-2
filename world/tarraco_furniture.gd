class_name TarracoFurniture
extends RefCounted
## Tarragona's own things (docs/specs/tarragona.md): the Balcó's iron railing
## and the rock under it, the Roman wall, the amphitheatre's stonework, the
## low walls of the church in its sand, the arcade's Gothic piers and the
## Rambla's two monuments. Like CoastFurniture: a solid's one mesh stays
## inside its collider, and what overhangs is above a standing human.

const KINDS: Array[String] = [
	"iron_rail",
	"roman_wall",
	"sea_cliff",
	"arena_wall",
	"church_ruin",
	"gothic_pier",
	"casteller_bronze",
	"admiral"
]
const STONE := Color("#c6a77a")  # the golden limestone of the Medol quarry
const PALE := Color("#d6c29c")
const DARK := Color("#a98d64")
const ROCK := Color("#b39468")
const IRON := Color("#2b3034")
const WORN := Color("#8b8f90")  # the top of the rail, touched for luck
const BRONZE := Color("#6b5231")
const PATINA := Color("#5c7a68")
const MARBLE := Color("#d9d0bc")
const LEAF := Color("#7d9450")
const FRUIT := Color("#c4563f")
const PANEL := 2.6  # m between a railing's posts
const BOULDER := 0.78  # m, a course of the wall's giant blocks
const ASHLAR := 0.52  # m, a course of the Roman ones over them
const COURSE := 0.42  # m, the amphitheatre's
const TEETH := 1.15  # m, a merlon and the gap beside it
const ARCH := 3.6  # m, one of the blind arches of the oval's outside
const PINYA := 11  # bronze figures round the foot


## The one mesh for `s`, in its node's frame; null for another's kind.
static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if not s.kind.id in KINDS:
		return null
	var key := "tarraco %s %.2f %.2f" % [s.kind.id, s.half.x, s.half.y]
	if not meshes.has(key):
		var t := ToyMesh.new()
		match s.kind.id:
			"iron_rail":
				_rail(t, s.half, cache)
			"roman_wall":
				_roman_wall(t, s.half, cache)
			"sea_cliff":
				_cliff(t, s.half, cache)
			"arena_wall":
				_arena_wall(t, s.half, cache)
			"church_ruin":
				_ruin(t, s.half, cache)
			"gothic_pier":
				_pier(t, s.half, cache)
			"casteller_bronze":
				_castellers(t, s.half, cache)
			"admiral":
				_admiral(t, s.half, cache)
		meshes[key] = t.mesh()
	return meshes[key]


## Three tones of the same golden stone, for blocks that differ.
static func stones(cache: Dictionary[String, Material]) -> Array[Material]:
	return [
		ToyMesh.paint(cache, "_tar_stone", STONE, 0.94),
		ToyMesh.paint(cache, "_tar_pale", PALE, 0.94),
		ToyMesh.paint(cache, "_tar_dark", DARK, 0.96)
	]


static func _rng(half: Vector3, salt: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = roundi(half.x * 100.0) * 31 + roundi(half.y * 100.0) + salt
	return rng


## Cast iron: posts with a ball, slim balusters joined by rings, and a round
## top rail that every hand in town has polished.
static func _rail(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var iron := ToyMesh.paint(cache, "_tar_iron", IRON, 0.5, 0.5)
	var worn := ToyMesh.paint(cache, "_tar_worn", WORN, 0.3, 0.7)
	var long := half.x * 2.0
	var top := half.y - 0.09
	var turned := Basis(Vector3.BACK, PI * 0.5)
	t.cylinder(worn, 0.045, 0.045, long, Vector3.UP * top, 8, turned)
	var low := -half.y + 0.12
	t.box(iron, Vector3(long, 0.045, 0.05), Vector3.UP * low)
	t.box(iron, Vector3(long, 0.035, 0.045), Vector3.UP * (top - 0.24))
	var panels := maxi(1, roundi(long / PANEL))
	for k in panels + 1:
		var x := clampf(long * k / panels - half.x, 0.07 - half.x, half.x - 0.07)
		t.box(iron, Vector3(0.13, half.y * 2.0 - 0.04, 0.13), Vector3(x, -0.02, 0.0))
		t.ball(iron, 0.075, Vector3(x, half.y - 0.03, 0.0), Vector3(1.0, 0.8, 1.0), 7)  # coord-ok
	var bars := maxi(1, roundi(long / 0.26))
	for k in bars:
		var x := long * (k + 0.5) / bars - half.x
		t.box(iron, Vector3(0.026, top - low, 0.026), Vector3(x, (top + low) * 0.5, 0.0))
		if k % 2 == 0:
			t.ball(iron, 0.05, Vector3(x, lerpf(low, top, 0.4), 0.0), Vector3.ONE, 5)


## The oldest wall there is: giant boulders fitted without mortar, Roman
## ashlar over them, and a parapet with teeth for the terrace above.
static func _roman_wall(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var rng := _rng(half, 3)
	var mats := stones(cache)
	var joint := ToyMesh.paint(cache, "_tar_joint", DARK.darkened(0.3), 1.0)
	var long := half.x * 2.0
	var tall := half.y * 2.0
	var front := half.z - 0.08
	t.box(joint, Vector3(long, tall - 0.1, half.z * 2.0 - 0.24), Vector3.DOWN * 0.05)
	t.box(mats[1], Vector3(long, 1.0, half.z - 0.1), Vector3(0.0, half.y - 0.55, -half.z * 0.5))
	var y := -half.y
	var row := 0
	while y < half.y - 0.7:
		var giant := row < 3 and tall > 3.0
		var high := minf(BOULDER if giant else ASHLAR, half.y - 0.12 - y)
		var x := -half.x
		while x < half.x - 0.01:
			var wide := rng.randf_range(1.0, 1.9) if giant else rng.randf_range(0.8, 1.5)
			if half.x - x - wide < 0.5:
				wide = half.x - x
			var out := rng.randf_range(0.02, 0.14) if giant else rng.randf_range(0.0, 0.05)
			var gap := 0.05 if giant else 0.025
			var size := Vector3(wide - gap, high - gap, 0.3)
			var at := Vector3(x + wide * 0.5, y + high * 0.5, front - 0.2 + out)
			var turn := Basis(Vector3.BACK, rng.randf_range(-0.03, 0.03) if giant else 0.0)
			t.box(mats[2 if giant and rng.randf() < 0.6 else rng.randi() % 2], size, at, turn)
			x += wide
		y += high
		row += 1
	var teeth := maxi(1, floori(long / TEETH / 2.0))
	for k in teeth:
		var x := long * (k + 0.5) / teeth - half.x
		var size := Vector3(minf(TEETH, long * 0.5), 0.62, half.z * 2.0 - 0.1)
		t.box(mats[k % 2], size, Vector3(x, half.y + 0.26, 0.0))


## The rock the Balcó stands on: a broken face of golden limestone that leans
## back in ledges, bushes and prickly pear in the cracks.
static func _cliff(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var rng := _rng(half, 7)
	var mats: Array[Material] = [
		ToyMesh.paint(cache, "_tar_rock", ROCK, 0.97),
		ToyMesh.paint(cache, "_tar_rock_pale", ROCK.lerp(PALE, 0.5), 0.97),
		ToyMesh.paint(cache, "_tar_rock_dark", ROCK.darkened(0.2), 1.0)
	]
	var long := half.x * 2.0
	var tall := half.y * 2.0
	t.box(mats[2], Vector3(long, tall - 0.04, half.z), Vector3(0.0, -0.02, -half.z * 0.5))
	var cols := maxi(2, roundi(long / 0.95))
	var rows := maxi(3, roundi(tall / 0.62))
	var grid: Array[PackedVector3Array] = []
	for r in rows + 1:
		var line := PackedVector3Array()
		var y := tall * r / rows - half.y
		for c in cols + 1:
			var inner := c > 0 and c < cols  # its ends meet the next stretch
			var out := lerpf(half.z, half.z * 0.3, pow(maxf(y + half.y - 1.7, 0.0) / tall, 0.7))
			out -= (rng.randf_range(0.0, 0.34) if inner else 0.17) * (0.4 if r < 4 else 1.0)
			var at := Vector3(long * c / cols - half.x, y, maxf(out, 0.06))
			if inner:
				at.x += rng.randf_range(-0.3, 0.3)
			if r > 0 and r < rows and inner:
				at.y += rng.randf_range(-0.17, 0.17)
			line.append(at)
		grid.append(line)
	for r in rows:
		var bed := rng.randi() % 3  # the rock lies in beds, a tone each
		for c in cols:
			var pick := mats[bed if rng.randf() < 0.7 else rng.randi() % 3]
			var four: Array[Vector3] = [
				grid[r][c], grid[r + 1][c], grid[r + 1][c + 1], grid[r][c + 1]
			]
			var split := rng.randi() % 2
			for k in 2:
				var i := split + 2 * k
				var tri: Array[Vector3] = [four[i], four[(i + 1) % 4], four[(i + 2) % 4]]
				var n := (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
				t.leaf(
					pick, tri, n if n.z > 0.0 else -n, [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE]
				)
	var leaf := ToyMesh.paint(cache, "_tar_leaf", LEAF, 0.95)
	var fruit := ToyMesh.paint(cache, "_tar_fruit", FRUIT, 0.8)
	for k in floori(long / 3.4):
		var x := rng.randf_range(1.0 - half.x, half.x - 1.0)
		var y := rng.randf_range(0.1, half.y - 0.5)
		var foot := Vector3(x, y, lerpf(half.z, half.z * 0.45, (y + half.y) / tall))
		if k % 3 > 0:
			for j in 4:
				var off := Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.1, 0.2), 0.0)
				t.ball(leaf, rng.randf_range(0.22, 0.38), foot + off, Vector3(1.2, 0.8, 0.7), 7)  # coord-ok
			continue
		for j in 5:  # prickly pear: pads on pads, red fruit along their tops
			var pad := foot + Vector3((j % 3 - 1) * 0.26, 0.2 + 0.3 * floorf(j / 3.0), 0.05)
			var lean := Basis(Vector3.BACK, (1 - j % 3) * 0.5)
			t.ball(leaf, 0.24, pad, Vector3(0.75, 1.15, 0.3), 8)  # coord-ok: a size
			t.ball(fruit, 0.05, pad + lean * Vector3.UP * 0.27, Vector3.ONE, 5)


## The amphitheatre's stonework. A low one is the smooth wall round the sand;
## a tall one is the outside of the oval, blind arches on piers.
static func _arena_wall(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var rng := _rng(half, 11)
	var mats := stones(cache)
	var joint := ToyMesh.paint(cache, "_tar_joint", DARK.darkened(0.3), 1.0)
	var long := half.x * 2.0
	var tall := half.y * 2.0
	t.box(joint, Vector3(long, tall - 0.12, half.z * 2.0 - 0.1), Vector3.DOWN * 0.06)
	var rows := maxi(1, roundi((tall - 0.2) / (COURSE * (1.0 if tall < 2.0 else 1.25))))
	var high := (tall - 0.2) / rows
	for r in rows:
		var x := -half.x
		while x < half.x - 0.01:
			var wide := rng.randf_range(0.8, 1.5)
			if half.x - x - wide < 0.4:
				wide = half.x - x
			var size := Vector3(wide - 0.02, high - 0.02, half.z * 2.0 - rng.randf_range(0.0, 0.05))
			var at := Vector3(x + wide * 0.5, -half.y + high * (r + 0.5), 0.0)
			t.box(mats[0 if rng.randf() < 0.6 else 1 + rng.randi() % 2], size, at)
			x += wide
	t.box(mats[1], Vector3(long + 0.06, 0.2, half.z * 2.0), Vector3.UP * (half.y - 0.1))
	if tall < 2.4 or long < 1.6:
		return
	var arches := maxi(1, roundi(long / ARCH))
	var shade := ToyMesh.paint(cache, "_tar_shade", DARK.darkened(0.55), 1.0)
	var gate := long / arches * 0.56
	var spring := minf(tall * 0.45, tall - gate * 0.5 - 0.7)
	for k in arches:
		var x := long * (k + 0.5) / arches - half.x
		for side: float in [-1.0, 1.0]:
			var z := side * half.z
			t.box(shade, Vector3(gate, spring, 0.04), Vector3(x, spring * 0.5 - half.y, z))
			t.cylinder(
				shade,
				gate * 0.5,
				gate * 0.5,
				0.04,
				Vector3(x, spring - half.y, z),
				14,
				Basis(Vector3.RIGHT, PI * 0.5)
			)
			for j in 7:
				var a := PI * (j + 0.5) / 7.0 - PI * 0.5
				var way := Basis(Vector3.BACK, -a)
				var at := Vector3(x, spring - half.y, z) + way * Vector3.UP * (gate * 0.5 + 0.15)
				t.box(mats[1 if j % 2 == 0 else 0], Vector3(gate * 0.25, 0.3, 0.08), at, way)


## What is left of a wall: courses of small ashlar, the upper ones gone here
## and there.
static func _ruin(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var rng := _rng(half, 17)
	var mats := stones(cache)
	var tall := half.y * 2.0
	var rows := maxi(2, roundi(tall / 0.32))
	var high := tall / rows
	for r in rows:
		var x := -half.x
		var gone := 0.0 if r < maxi(1, roundi(rows * 0.45)) else 0.62 * (r + 1.0) / rows
		while x < half.x - 0.01:
			var wide := rng.randf_range(0.45, 0.9)
			if half.x - x - wide < 0.3:
				wide = half.x - x
			var size := Vector3(wide - 0.02, high - 0.02, half.z * 2.0 - rng.randf_range(0.0, 0.1))
			var at := Vector3(x + wide * 0.5, -half.y + high * (r + 0.5), 0.0)
			var pick := mats[1 if rng.randf() < 0.55 else rng.randi() % 3]
			if rng.randf() >= gone:
				t.box(pick, size, at)
			x += wide


## A pier of the arcade: a square foot, four half columns round a core, a
## moulded head for two pointed arches to spring from.
static func _pier(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var mats := stones(cache)
	var r := half.x
	var tall := half.y * 2.0
	t.cylinder(mats[1], r, r * 0.94, 0.42, Vector3.UP * (0.21 - half.y), 8)
	t.cylinder(mats[0], r * 0.72, r * 0.72, tall - 0.8, Vector3.UP * 0.02, 8)
	for k in 4:
		var out := HillFurniture.round_at(TAU * k / 4.0, r * 0.62)
		t.cylinder(mats[1], r * 0.26, r * 0.26, tall - 0.8, out + Vector3.UP * 0.02, 8)
	t.cylinder(mats[1], r * 0.8, r, 0.38, Vector3.UP * (half.y - 0.19), 8)


## The Rambla's castellers in bronze: a ring of people pushing in round the
## foot, shoulders on shoulders over them, a child on top with a hand up.
static func _castellers(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var stone := ToyMesh.paint(cache, "_tar_marble", MARBLE, 0.85)
	var bronze := ToyMesh.paint(cache, "_tar_bronze", BRONZE, 0.42, 0.65)
	var green := ToyMesh.paint(cache, "_tar_patina", PATINA, 0.6, 0.4)
	var r := half.x
	t.cylinder(stone, r, r, 0.3, Vector3.UP * (0.15 - half.y), 20)
	t.cylinder(stone, r * 0.94, r * 0.9, half.y * 2.0 - 0.3, Vector3.UP * 0.15, 20)
	var floor_y := half.y
	for k in PINYA:
		var a := TAU * k / PINYA
		var turn := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.3)
		_figure(
			t, bronze, Transform3D(turn, HillFurniture.round_at(a, r * 0.72, floor_y)), 1.0, 1.0
		)
	var tiers: Array[int] = [4, 4, 3, 2]
	var y := floor_y + 0.75
	for k in tiers.size():
		var n := tiers[k]
		for j in n:
			var a := TAU * (j + 0.5 * (k % 2)) / n
			var out := HillFurniture.round_at(a, 0.46 - 0.06 * k, y)
			_figure(
				t,
				bronze if (j + k) % 3 else green,
				Transform3D(Basis(Vector3.UP, a), out),
				1.0,
				1.0
			)
		y += 1.24
	_figure(t, bronze, Transform3D(Basis.IDENTITY, Vector3.UP * y), 0.8, 1.0)
	_figure(t, bronze, Transform3D(Basis.IDENTITY, Vector3.UP * (y + 0.72)), 0.62, 0.0)


## Somebody facing the ring's middle, both arms up and in; with `both` 0 one
## hand is flung high instead. Feet at the frame's middle.
static func _figure(t: ToyMesh, m: Material, at: Transform3D, size: float, both: float) -> void:
	var was := t.frame
	t.frame = was * at * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var hip := Vector3(side * 0.09, 0.66, 0.0)
		t.tube(m, PackedVector3Array([hip, Vector3(side * 0.14, 0.0, 0.05)]), 0.075, 6)
		var shoulder := Vector3(side * 0.2, 1.1, 0.0)
		var hand := Vector3(side * 0.12, 1.42, -0.32)
		if both < 0.5:
			hand = Vector3(side * 0.24, 1.72 if side > 0.0 else 0.86, -0.08)
		t.tube(m, PackedVector3Array([shoulder, hand]), 0.055, 6)
	t.ball(m, 0.21, Vector3(0.0, 0.9, 0.0), Vector3(0.95, 1.6, 0.72), 9)  # coord-ok: a size
	t.ball(m, 0.13, Vector3(0.0, 1.34, -0.02), Vector3.ONE, 9)  # coord-ok: a size
	t.frame = was


## The admiral at the head of the Balcó, on a stepped plinth with a bronze
## band round it: a long cloak, a sword, one arm out over the sea.
static func _admiral(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var stone := ToyMesh.paint(cache, "_tar_marble", MARBLE, 0.85)
	var green := ToyMesh.paint(cache, "_tar_patina", PATINA, 0.55, 0.45)
	var dark := ToyMesh.paint(cache, "_tar_bronze", BRONZE, 0.42, 0.65)
	var w := half.x * 2.0
	t.box(stone, Vector3(w, 0.24, w), Vector3.UP * (0.12 - half.y))
	t.box(stone, Vector3(w * 0.86, 0.24, w * 0.86), Vector3.UP * (0.36 - half.y))
	t.box(stone, Vector3(w * 0.62, half.y * 2.0 - 0.7, w * 0.62), Vector3.UP * 0.12)
	t.box(stone, Vector3(w * 0.74, 0.22, w * 0.74), Vector3.UP * (half.y - 0.11))
	t.box(dark, Vector3(w * 0.64, 0.5, w * 0.64), Vector3.UP * (0.0))
	for k in 4:  # shields at the corners of the band
		var out := HillFurniture.round_at(PI * 0.5 * k, w * 0.33)
		t.cylinder(
			green,
			0.3,
			0.3,
			0.08,
			out,
			12,
			Basis(Vector3.UP, PI * 0.5 * k) * Basis(Vector3.RIGHT, PI * 0.5)
		)
	var foot := half.y
	for side: float in [-1.0, 1.0]:  # boots, a coat to the knees, a cloak behind
		var hip := Vector3(side * 0.16, foot + 1.1, 0.0)
		t.tube(green, PackedVector3Array([hip, Vector3(side * 0.24, foot + 0.05, 0.1)]), 0.14, 7)
	var coat := PackedVector2Array(
		[Vector2(0.5, 0.7), Vector2(0.34, 1.4), Vector2(0.42, 2.05), Vector2(0.14, 2.42)]
	)
	t.lathe(green, coat, Vector3.UP * foot, 12)
	t.box(
		green,
		Vector3(1.05, 2.0, 0.16),  # coord-ok: a size
		Vector3(0.0, foot + 1.25, -0.42),
		Basis(Vector3.RIGHT, 0.16)
	)
	t.ball(green, 0.24, Vector3.UP * (foot + 2.66), Vector3(0.9, 1.15, 1.0), 10)  # coord-ok
	t.cylinder(dark, 0.27, 0.2, 0.18, Vector3.UP * (foot + 2.86), 10)
	var shoulder := Vector3(0.32, foot + 2.12, 0.05)
	t.tube(
		green,
		PackedVector3Array(
			[shoulder, shoulder + Vector3(0.3, 0.12, 0.55), shoulder + Vector3(0.34, 0.24, 1.15)]  # coord-ok
		),
		0.1,
		7
	)
	var hilt := Vector3(-0.42, foot + 1.35, 0.3)
	t.tube(
		green,
		PackedVector3Array(
			[Vector3(-0.32, foot + 2.1, 0.05), Vector3(-0.52, foot + 1.6, 0.1), hilt]
		),
		0.1,
		7
	)
	t.tube(
		dark,
		PackedVector3Array([hilt + Vector3.UP * 0.25, Vector3(-0.5, foot + 0.1, 0.42)]),
		0.04,
		5
	)
	t.box(dark, Vector3(0.34, 0.06, 0.08), hilt)  # coord-ok: a size
