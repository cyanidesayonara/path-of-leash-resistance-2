class_name GardenFurniture
extends RefCounted
## What the parks are planted and laid out with (docs/specs/park-guell.md and
## docs/specs/montjuic.md): clipped hedges, flower borders, agaves, and round
## Montjuïc's fountain the basin's rim, the jets, the cascade and the four
## great columns; the castle's cannons and the cable car's stop. Like
## HillFurniture: a solid's one mesh stays inside its collider.

const JETS_SHADER := preload("res://world/shaders/falling_water.gdshader")
const BED_SHADER := preload("res://world/shaders/flower_bed.gdshader")
const SEA_SHADER := preload("res://world/shaders/med_sea.gdshader")
const KINDS: Array[String] = [
	"hedge",
	"border",
	"agave",
	"basin_rim",
	"water_jets",
	"cascade",
	"giant_column",
	"cannon",
	"cable_stop"
]
const STONE := Color("#d8cbb0")
const PALE := Color("#e6dcc4")
const SOIL := Color("#5a4632")
const AGAVE := Color("#7d9a86")
const AGAVE_EDGE := Color("#a9b98f")
const BRONZE := Color("#3f4d47")
const TIMBER := Color("#6d4d34")
const CABIN := Color("#c9503c")
const STEEL := Color("#8d979c")
const GLASS := Color("#9cc3cc")
const STEPS := 5  # of the cascade
const HEDGE := "_garden_hedge"
const LEAF := Color("#577a3a")
const MEADOW: Array[Color] = [
	Color("#e0533c"), Color("#f0b92e"), Color("#f4ecd8"), Color("#df7396")
]
const LAVENDER: Array[Color] = [
	Color("#8a6cc0"), Color("#a58ad2"), Color("#7657ad"), Color("#c3aee0")
]


static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if not s.kind.id in KINDS:
		return null
	var purple := s.id.hash() % 2 == 0  # which of two kinds of bed
	var key := "garden %s %s %.2f %.2f" % [s.kind.id, s.variant, s.half.x, s.half.y]
	if s.kind.id == "border":
		key += " purple" if purple else " mixed"
	if not meshes.has(key):
		var t := ToyMesh.new()
		match s.kind.id:
			"hedge":
				_hedge(t, s.half, cache)
			"border":
				_border(t, s.half, purple, cache)
			"agave":
				_agave(t, s.half, cache)
			"basin_rim":
				_rim(t, s.half, cache)
			"water_jets":
				_jets(t, s.half, cache)
			"cascade":
				_cascade(t, s.half, cache)
			"giant_column":
				_giant(t, s.half, cache)
			"cannon":
				_cannon(t, s.half, cache)
			"cable_stop":
				_cable_stop(t, s.half, cache)
		meshes[key] = t.mesh()
	return meshes[key]


## Clipped box, its shoulders rounded off by the shears.
static func _hedge(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var leaves := hedge_leaves(cache)
	var shear := minf(0.16, half.y * 0.5)
	var profile: Array[Vector2] = [
		Vector2(half.z * 0.92, -half.y),
		Vector2(half.z, -half.y + 0.12),
		Vector2(half.z, half.y - shear),
		Vector2(half.z * 0.78, half.y - shear * 0.25),
		Vector2(0.0, half.y)
	]
	_run(t, leaves, profile, half.x)


## What a clipped hedge is covered in.
static func hedge_leaves(cache: Dictionary[String, Material]) -> Material:
	if not cache.has(HEDGE):
		var m := ShaderMaterial.new()
		m.shader = BED_SHADER
		m.set_shader_parameter("full", 0.0)
		m.set_shader_parameter("blooms", PackedColorArray(MEADOW))
		m.set_shader_parameter("leaf", LEAF)
		m.set_shader_parameter("leaf_size", 0.085)
		cache[HEDGE] = m
	return cache[HEDGE]


static func _bed(cache: Dictionary[String, Material], purple: bool) -> Material:
	var key := "_garden_bed_%s" % ("purple" if purple else "mixed")
	if not cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = BED_SHADER
		m.set_shader_parameter("blooms", PackedColorArray(LAVENDER if purple else MEADOW))
		if purple:
			m.set_shader_parameter("every", 0.11)
			m.set_shader_parameter("petals", 4.0)
			m.set_shader_parameter("eye", LAVENDER[3])
		cache[key] = m
	return cache[key]


## A long mound of one kind of flower, in a stone edge a paw high.
static func _border(
	t: ToyMesh, half: Vector3, purple: bool, cache: Dictionary[String, Material]
) -> void:
	var stone := ToyMesh.paint(cache, "_garden_stone", STONE, 0.9)
	var flowers := _bed(cache, purple)
	var edge := 0.12
	var foot := -half.y
	for side: float in [-1.0, 1.0]:
		var long := Vector3(half.x * 2.0, 0.12, edge)
		t.box(stone, long, Vector3(0.0, foot + 0.06, side * (half.z - edge * 0.5)))
		var short := Vector3(edge, 0.12, half.z * 2.0)
		t.box(stone, short, Vector3(side * (half.x - edge * 0.5), foot + 0.06, 0.0))
	var in_z := half.z - edge
	var profile: Array[Vector2] = [
		Vector2(in_z, foot),
		Vector2(in_z, foot + half.y * 0.8),
		Vector2(in_z * 0.7, half.y * 0.7),
		Vector2(0.0, half.y)
	]
	_run(t, flowers, profile, half.x - edge)


## A shape run along x from -`long` to `long`: half its outline (out along z,
## up), foot to ridge, the same on both sides, with flat ends.
static func _run(t: ToyMesh, mat: Material, profile: Array[Vector2], long: float) -> void:
	for side: float in [-1.0, 1.0]:
		for i in profile.size() - 1:
			var a := profile[i]
			var b := profile[i + 1]
			var normal := Vector3(0.0, a.x - b.x, (b.y - a.y) * side).normalized()
			var corners: Array[Vector3] = [
				Vector3(-long, a.y, a.x * side),
				Vector3(long, a.y, a.x * side),
				Vector3(long, b.y, b.x * side),
				Vector3(-long, b.y, b.x * side)
			]
			t.sheet(mat, corners, normal)
			for end: float in [-1.0, 1.0]:
				var face: Array[Vector3] = [
					Vector3(end * long, a.y, a.x * side),
					Vector3(end * long, b.y, b.x * side),
					Vector3(end * long, b.y, 0.0),
					Vector3(end * long, a.y, 0.0)
				]
				t.sheet(mat, face, Vector3.RIGHT * end)


## Thick blue-green blades in two rings and a bud, each with a pale edge.
static func _agave(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var blade := ToyMesh.paint(cache, "_garden_agave", AGAVE, 0.7)
	var pale := ToyMesh.paint(cache, "_garden_agave_edge", AGAVE_EDGE, 0.7)
	var foot := -half.y
	for ring in 3:
		var count := 9 - ring * 2
		for k in count:
			var a := TAU * (k + 0.5 * ring) / count
			var out := HillFurniture.round_at(a, 1.0)
			var side := out.cross(Vector3.UP)
			var reach := half.x * (1.0 - ring * 0.27)
			var tip := foot + half.y * 2.0 * (0.5 + ring * 0.25)
			var from := Vector3.UP * (foot + 0.03)
			var bend := out * reach * 0.62 + Vector3.UP * (foot + (tip - foot) * 0.42)
			var end := out * reach + Vector3.UP * tip
			var wide := side * (0.1 - ring * 0.015)
			var lift := (Vector3.UP - out * 0.6).normalized()
			t.sheet(blade, [from - wide, from + wide, bend + wide, bend - wide], lift)
			t.sheet(blade, [from - wide, from + wide, bend + wide, bend - wide], -lift)
			t.sheet(pale, [bend - wide, bend + wide, end, end], lift)
			t.sheet(blade, [bend - wide, bend + wide, end, end], -lift)


static func _rim(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var stone := ToyMesh.paint(cache, "_garden_stone", STONE, 0.9)
	var pale := ToyMesh.paint(cache, "_garden_pale", PALE, 0.85)
	var lip := minf(0.14, half.y)
	var body := Vector3(half.x * 2.0, half.y * 2.0 - lip, half.z * 2.0 - 0.14)
	t.box(stone, body, Vector3.DOWN * lip * 0.5)
	t.box(pale, Vector3(half.x * 2.0, lip, half.z * 2.0), Vector3.UP * (half.y - lip * 0.5))


## The big fountain at play: a plume in the middle and two rings that lean in
## to it, on the round tiers they rise from.
static func _jets(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var stone := ToyMesh.paint(cache, "_garden_stone", STONE, 0.9)
	if not cache.has("_garden_jet"):
		var sm := ShaderMaterial.new()
		sm.shader = JETS_SHADER
		sm.set_shader_parameter("water_color", Color("#eef6f6"))
		cache["_garden_jet"] = sm
	var water := cache["_garden_jet"]
	var foot := -half.y
	var r := half.x
	for tier: Vector2 in [Vector2(r, 0.35), Vector2(r * 0.62, 0.75), Vector2(r * 0.25, 1.2)]:
		var profile := PackedVector2Array(
			[
				Vector2(tier.x, foot),
				Vector2(tier.x, foot + tier.y),
				Vector2(tier.x - 0.25, foot + tier.y),
				Vector2(tier.x - 0.3, foot + tier.y - 0.12),
				Vector2(0.0, foot + tier.y - 0.12)
			]
		)
		t.lathe(stone, profile, Vector3.ZERO, 28)
	_plume(t, water, Vector3.UP * (foot + 1.0), Vector3.UP * half.y, 0.75, 10)
	for ring: Array in [[r * 0.5, 10, 0.62], [r * 0.9, 18, 0.3]]:
		var out: float = ring[0]
		var count: int = ring[1]
		var share: float = ring[2]
		for k in count:
			var a := TAU * k / count
			var at := HillFurniture.round_at(a, out, foot + 0.3)
			var top := HillFurniture.round_at(a, out * 0.62, foot + half.y * 2.0 * share)
			_plume(t, water, at, top, 0.16, 4)


## Water going up from `at` to `top` and spreading as it slows, its shader
## coordinates running down it.
static func _plume(
	t: ToyMesh, mat: Material, at: Vector3, top: Vector3, r: float, sides: int
) -> void:
	var rows := 4
	for k in sides:
		for row in rows:
			var corners: Array[Vector3] = []
			var uvs: Array[Vector2] = []
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var f := float(row + c.y) / rows
				var a := TAU * (k + c.x) / sides
				var wide := r * (0.35 + 0.9 * f * f) * (1.0 - 0.25 * smoothstep(0.85, 1.0, f))
				corners.append(at.lerp(top, f) + HillFurniture.round_at(a, wide))
				uvs.append(Vector2((k + c.x) * 0.32, 1.0 - f))
			var out := HillFurniture.round_at(TAU * (k + 0.5) / sides, 1.0)
			t.leaf(mat, [corners[0], corners[1], corners[2]], out, [uvs[0], uvs[1], uvs[2]])
			t.leaf(mat, [corners[0], corners[2], corners[3]], out, [uvs[0], uvs[2], uvs[3]])


## Water down five broad steps between two stone cheeks, from the terrace
## (-z) to the basin (+z).
static func _cascade(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var stone := ToyMesh.paint(cache, "_garden_stone", STONE, 0.9)
	var pale := ToyMesh.paint(cache, "_garden_pale", PALE, 0.85)
	if not cache.has("sea_water"):
		var sm := ShaderMaterial.new()
		sm.shader = SEA_SHADER
		cache["sea_water"] = sm
	var water := cache["sea_water"]
	if not cache.has("_garden_fall"):
		var fall := ShaderMaterial.new()
		fall.shader = JETS_SHADER
		cache["_garden_fall"] = fall
	var falling := cache["_garden_fall"]
	var foot := -half.y
	var tall := half.y * 2.0
	var tread := half.z * 2.0 / STEPS
	var cheek := 0.7
	var inside := half.x - cheek
	for k in STEPS:
		var top := tall * (STEPS - k) / STEPS - 0.12
		var z := (k + 0.5) * tread - half.z
		t.box(stone, Vector3(inside * 2.0, top, tread), Vector3(0.0, foot + top * 0.5, z))
		var y := foot + top + 0.03
		var near := z - tread * 0.5
		var far := z + tread * 0.5
		t.sheet(
			water,
			[
				Vector3(-inside, y, near),
				Vector3(inside, y, near),
				Vector3(inside, y, far),
				Vector3(-inside, y, far)
			],
			Vector3.UP
		)
		var low := foot + tall * (STEPS - k - 1) / STEPS - 0.1
		var out := minf(far + 0.06, half.z)
		var a := Vector3(-inside, y, out)
		var b := Vector3(inside, y, out)
		var c := Vector3(inside, maxf(low, foot), out)
		var d := Vector3(-inside, maxf(low, foot), out)
		var u := inside * 0.6
		t.leaf(falling, [a, b, c], Vector3.BACK, [Vector2.ZERO, Vector2(u, 0), Vector2(u, 1)])
		t.leaf(falling, [a, c, d], Vector3.BACK, [Vector2.ZERO, Vector2(u, 1), Vector2(0, 1)])
		for side: float in [-1.0, 1.0]:
			var block := Vector3(cheek, top + 0.12, tread)
			var at := Vector3(side * (half.x - cheek * 0.5), foot + block.y * 0.5, z)
			t.box(pale if k % 2 == 0 else stone, block, at)


## One of the four: an Ionic column taller than the trees, on its own block.
static func _giant(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var pale := ToyMesh.paint(cache, "_garden_pale", PALE, 0.85)
	var stone := ToyMesh.paint(cache, "_garden_stone", STONE, 0.9)
	var r := half.x
	var foot := -half.y
	var base := 1.3
	t.box(stone, Vector3(r * 1.62, base, r * 1.62), Vector3.UP * (foot + base * 0.5))
	var shaft := PackedVector2Array(
		[
			Vector2(r * 0.8, foot + base),
			Vector2(r * 0.94, foot + base + 0.2),
			Vector2(r * 0.86, foot + base + 0.35),
			Vector2(r * 0.82, foot + half.y),
			Vector2(r * 0.68, half.y - 1.3),
			Vector2(r * 0.76, half.y - 1.2)
		]
	)
	t.lathe(pale, shaft, Vector3.ZERO, 16)
	var wide := r * 1.9
	t.box(pale, Vector3(wide, 0.34, wide), Vector3.UP * (half.y - 0.5))
	for side: float in [-1.0, 1.0]:
		var lying := Basis(Vector3.RIGHT, PI * 0.5)
		var at := Vector3(side * wide * 0.5, half.y - 0.72, 0.0)
		t.cylinder(stone, 0.34, 0.34, wide * 0.96, at, 12, lying)
	t.box(stone, Vector3(wide * 1.12, 0.33, wide * 1.12), Vector3.UP * (half.y - 0.165))


## An old coast gun on its carriage, looking out over +z.
static func _cannon(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var iron := ToyMesh.paint(cache, "_garden_bronze", BRONZE, 0.5, 0.4)
	var wood := ToyMesh.paint(cache, "_garden_timber", TIMBER, 0.9)
	var stone := ToyMesh.paint(cache, "_garden_stone", STONE, 0.9)
	var foot := -half.y
	t.box(stone, Vector3(half.x * 2.0, 0.16, half.z * 2.0), Vector3.UP * (foot + 0.08))
	for side: float in [-1.0, 1.0]:
		var cheek := Vector3(side * 0.3, foot + 0.56, -0.5)
		t.box(wood, Vector3(0.14, 0.5, 1.7), cheek)  # coord-ok: a size
		for z: float in [-1.05, 0.1]:
			var lying := Basis(Vector3.BACK, PI * 0.5)
			var at := Vector3(side * 0.5, foot + 0.4, z)
			t.cylinder(wood, 0.25, 0.25, 0.14, at, 12, lying)
			t.cylinder(iron, 0.07, 0.07, 0.2, at, 8, lying)
	var barrel := PackedVector2Array(
		[
			Vector2(0.0, -1.0),
			Vector2(0.1, -0.98),
			Vector2(0.24, -0.86),
			Vector2(0.26, -0.3),
			Vector2(0.2, 0.2),
			Vector2(0.16, 1.7),
			Vector2(0.23, 1.8),
			Vector2(0.21, 1.98),
			Vector2(0.1, 1.98),
			Vector2(0.1, 1.6)
		]
	)
	var aim := Basis(Vector3.RIGHT, PI * 0.5 - 0.1)
	t.lathe(iron, barrel, Vector3(0.0, foot + 0.98, -0.42), 14, aim)


## Where the cable car stops: a platform's red canopy on two steel legs, a
## booth under it, the wheel the cable runs round on top.
static func _cable_stop(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var red := ToyMesh.paint(cache, "_garden_cabin", CABIN, 0.5)
	var steel := ToyMesh.paint(cache, "_garden_steel", STEEL, 0.45, 0.4)
	var pale := ToyMesh.paint(cache, "_garden_pale", PALE, 0.85)
	var glass := ToyMesh.paint(cache, "_garden_glass", GLASS, 0.15)
	var foot := -half.y
	var wide := half.x * 2.0
	var deep := half.z * 2.0
	t.box(pale, Vector3(wide, 0.5, deep), Vector3.UP * (foot + 0.25))
	t.box(pale, Vector3(wide * 0.96, 1.1, deep * 0.94), Vector3.UP * (foot + 1.05))
	t.box(glass, Vector3(wide * 0.94, 1.2, deep * 0.92), Vector3.UP * (foot + 2.2))
	for x: float in [-1.0, 0.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var post := Vector3(x * (half.x - 0.12), foot + 2.2, z * (half.z - 0.12))
			t.box(steel, Vector3(0.14, 1.3, 0.14), post)  # coord-ok: a size
	t.box(red, Vector3(wide, 0.5, deep), Vector3.UP * (foot + 3.05))
	for x: float in [-1.0, 1.0]:
		t.box(steel, Vector3(0.24, 1.7, 0.24), Vector3(x * 0.9, foot + 4.1, 0.0))  # coord-ok: a size
	t.cylinder(steel, 1.7, 1.7, 0.18, Vector3.UP * (foot + 4.8), 20)
	t.cylinder(red, 0.5, 0.4, 0.5, Vector3.UP * (foot + 5.1), 12)
