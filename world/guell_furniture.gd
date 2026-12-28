class_name GuellFurniture
extends RefCounted
## Park Güell's own things (docs/specs/park-guell.md): the long mosaic bench,
## the dragon on the stairs, the hall's columns, what they carry, and the
## rubble arcades that hold the terraces. Like HillFurniture: a solid's one
## mesh stays inside its collider.

const KINDS: Array[String] = ["mosaic_bench", "dragon", "hall_column", "hall_front", "arcade_wall"]
const PLASTER := Color("#ddd2ba")
const SAND := Color("#c9ab78")
const SHADE := Color("#6b5638")
const EYE := Color("#20242a")
const ARCH := 3.4  # m from one leaning pier of an arcade to the next
const DOME := 3.6  # m between the hall's columns, and its ceiling's domes
const BLOCK := 0.62  # m, what the dragon lies on


static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if not s.kind.id in KINDS:
		return null
	var key := "guell %s %.2f %.2f" % [s.kind.id, s.half.x, s.half.y]
	if not meshes.has(key):
		var t := ToyMesh.new()
		match s.kind.id:
			"mosaic_bench":
				_bench(t, s.half, cache)
			"dragon":
				_dragon(t, s.half, cache)
			"hall_column":
				_column(t, s.half, cache)
			"hall_front":
				_front(t, s.half, cache)
			"arcade_wall":
				_arcade(t, s.half, cache)
		meshes[key] = t.mesh()
	return meshes[key]


## A length of the bench: a white seat towards the terrace (-z) and a rolled
## back in every color there is, on its outer side.
static func _bench(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var white := BrokenTiles.paint(cache, "white")
	var tiles := BrokenTiles.paint(cache, "bench")
	var wide := half.x * 2.0 + 0.12  # past its ends, to close the bends
	var deep := half.z * 2.0
	var seat := minf(0.44, half.y)
	var back := deep * 0.36
	var at := half.z - back * 0.5
	t.box(white, Vector3(wide, seat, deep), Vector3.UP * (seat * 0.5 - half.y))
	var tall := half.y * 2.0 - seat - 0.08
	var middle := seat + tall * 0.5 - half.y
	t.box(tiles, Vector3(wide, tall, back), Vector3(0.0, middle, at))
	# the roll along the top, and the one in the small of the back
	var roll := Vector3(wide, 0.16, back + 0.1)
	t.box(tiles, roll, Vector3(0.0, half.y - 0.08, half.z - roll.z * 0.5))
	var small := Vector3(wide, 0.13, 0.1)
	t.box(white, small, Vector3(0.0, seat + 0.2 - half.y, half.z - back - 0.05))


## What the dragon lies on: all there is to see while it is away (DracView).
static func dragon_block(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var white := BrokenTiles.paint(cache, "white")
	var rubble := BrokenTiles.paint(cache, "rubble")
	var foot := -half.y
	var wide := half.x * 2.0
	t.box(rubble, Vector3(wide, BLOCK, half.z * 2.0), Vector3.UP * (foot + BLOCK * 0.5))
	t.box(white, Vector3(wide, 0.1, half.z * 2.0), Vector3.UP * (foot + BLOCK + 0.05))


## The dragon, head down the stairs (+z), on a tiled block with the water it
## lets out in front.
static func _dragon(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	dragon_block(t, half, cache)
	var skin := BrokenTiles.paint(cache, "dragon")
	var eye := ToyMesh.paint(cache, "_guell_eye", EYE, 0.25)
	var on := -half.y + BLOCK + 0.1
	# hips, belly, shoulders and neck, along a lazy bend
	var spine: Array[Array] = [
		[-1.05, 0.02, 0.3, 0.25],
		[-0.62, 0.1, 0.38, 0.33],
		[-0.15, 0.08, 0.42, 0.37],
		[0.32, 0.0, 0.38, 0.38],
		[0.72, -0.04, 0.28, 0.44],
	]
	for part in spine:
		var z: float = part[0]
		var x: float = part[1]
		var r: float = part[2]
		var up: float = part[3]
		t.ball(skin, r, Vector3(x, on + up, z), Vector3(0.95, 0.82, 1.25), 12)  # coord-ok: a size
	var head := Vector3(-0.04, on + 0.58, 1.12)
	t.ball(skin, 0.27, head, Vector3(1.05, 0.72, 1.35), 12)  # coord-ok: a size
	t.ball(skin, 0.2, head + Vector3(0.0, -0.05, 0.26), Vector3(1.0, 0.55, 1.2), 10)  # coord-ok
	for side: float in [-1.0, 1.0]:
		t.ball(eye, 0.055, head + Vector3(side * 0.19, 0.12, 0.12), Vector3.ONE, 8)
		for z: float in [-0.62, 0.42]:
			var hip := Vector3(side * 0.24, on + 0.3, z)
			var knee := Vector3(side * 0.56, on + 0.26, z + 0.12)
			var toes := Vector3(side * 0.6, on + 0.05, z + 0.26)
			t.tube(skin, PackedVector3Array([hip, knee, toes]), 0.1, 8)
			t.ball(skin, 0.11, toes, Vector3(1.0, 0.45, 1.5), 8)  # coord-ok: a size
	var tail := PackedVector3Array()
	for k in 7:
		var f := k / 6.0
		tail.append(Vector3(sin(f * 2.6) * 0.42, on + 0.24 - 0.12 * f, -1.2 - 0.5 * f))
	for k in 6:
		var leg := PackedVector3Array([tail[k], tail[k + 1]])
		t.tube(skin, leg, lerpf(0.2, 0.06, k / 5.0), 8)


## A Doric column, white mosaic to the height of a hand and plaster over it.
static func _column(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var plaster := ToyMesh.paint(cache, "_guell_plaster", PLASTER, 0.9)
	var white := BrokenTiles.paint(cache, "white")
	var r := half.x
	var h := half.y
	var band := minf(1.7, h)
	var low := PackedVector2Array([Vector2(r, -h), Vector2(r * 0.97, band - h)])
	t.lathe(white, low, Vector3.ZERO, 14)
	var shaft := PackedVector2Array(
		[
			Vector2(r * 0.97, band - h),
			Vector2(r * 0.84, h - 0.62),
			Vector2(r * 0.9, h - 0.56),
			Vector2(r * 0.86, h - 0.5),
			Vector2(r * 1.32, h - 0.24),
			Vector2(r * 1.36, h - 0.18)
		]
	)
	t.lathe(plaster, shaft, Vector3.ZERO, 14)
	t.box(plaster, Vector3(r * 2.9, 0.18, r * 2.9), Vector3.UP * (h - 0.09))


## What the hall's front row carries: a plain beam, a cornice, and the lions'
## heads the terrace's rain runs out of.
static func _front(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var plaster := ToyMesh.paint(cache, "_guell_plaster", PLASTER, 0.9)
	var sand := ToyMesh.paint(cache, "_guell_sand", SAND, 0.9)
	var wide := half.x * 2.0
	var tall := half.y * 2.0
	var deep := half.z * 2.0
	t.box(plaster, Vector3(wide, tall * 0.6, deep * 0.7), Vector3.DOWN * half.y * 0.4)
	t.box(sand, Vector3(wide, tall * 0.16, deep * 0.86), Vector3.UP * half.y * 0.36)
	t.box(plaster, Vector3(wide, tall * 0.24, deep), Vector3.UP * half.y * 0.76)
	var count := maxi(1, floori(wide / 1.2))
	for k in count:
		var x := (k + 0.5) / count * wide - half.x
		var face := deep * 0.35
		t.box(sand, Vector3(0.34, tall * 0.4, 0.08), Vector3(x, -half.y * 0.4, face))
		if k % 3 == 1:
			var head := Vector3(x + 0.6, half.y * 0.36, half.z - 0.02)
			t.ball(sand, 0.17, head, Vector3.ONE, 9)
			t.ball(plaster, 0.09, head + Vector3(0.0, -0.05, 0.13), Vector3.ONE, 7)  # coord-ok: a size


## A terrace's wall: rubble with leaning piers like tree trunks, a shadow
## between each two, and a shelf of stone along the top.
static func _arcade(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var rubble := BrokenTiles.paint(cache, "rubble")
	var sand := ToyMesh.paint(cache, "_guell_sand", SAND, 0.9)
	var dark := ToyMesh.paint(cache, "_guell_shade", SHADE, 0.95)
	var wide := half.x * 2.0
	var tall := half.y * 2.0
	var cap := 0.18
	var core := half.z * 2.0 - 0.44
	t.box(rubble, Vector3(wide, tall - cap, core), Vector3.DOWN * cap * 0.5)
	t.box(sand, Vector3(wide, cap, half.z * 2.0), Vector3.UP * (half.y - cap * 0.5))
	var count := maxi(1, roundi(wide / ARCH))
	var step := wide / count
	var foot := -half.y
	var top := half.y - cap - 0.75  # the parapet's worth stays plain
	for side: float in [-1.0, 1.0]:
		var face := core * 0.5
		if top - foot > 1.6:
			for k in count:
				var x := (k + 0.5) * step - half.x
				var open := Vector3(step * 0.52, top - foot - 0.9, 0.05)
				var middle := foot + open.y * 0.5
				t.box(dark, open, Vector3(x, middle, side * (face + 0.01)))
				var crown := Vector3(x, foot + open.y, side * (face - 0.005))
				t.ball(dark, open.x * 0.5, crown, Vector3(1.0, 0.75, 0.09), 14)  # coord-ok: a size
		for k in count + 1:
			var x := clampf(k * step - half.x, 0.2 - half.x, half.x - 0.2)
			_pier(t, rubble, x, side, foot, top, face)


static func _pier(
	t: ToyMesh, mat: Material, x: float, side: float, foot: float, top: float, face: float
) -> void:
	var tall := top - foot
	if tall < 0.6:
		return
	var trunk := PackedVector2Array(
		[
			Vector2(0.3, 0.0),
			Vector2(0.2, tall * 0.18),
			Vector2(0.17, tall * 0.55),
			Vector2(0.22, tall * 0.85),
			Vector2(0.3, tall)
		]
	)
	t.lathe(mat, trunk, Vector3(x, foot, side * (face - 0.08)), 9)


## The hall's ceiling, under the terrace: white mosaic, a shallow dome over
## every four columns and a colored rose in some of them.
static func dress_deck(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	if s.id == GuellUpper.VIADUCT:
		GuellUpper.dress_viaduct(node, s, cache)
		return
	var t := ToyMesh.new()
	var white := BrokenTiles.paint(cache, "white")
	var tiles := BrokenTiles.paint(cache, "bench")
	var plaster := ToyMesh.paint(cache, "_guell_plaster", PLASTER, 0.9)
	var under := -s.half.y - 0.04
	t.box(plaster, Vector3(s.half.x * 2.0, 0.08, s.half.z * 2.0), Vector3.UP * under)
	var across := maxi(1, roundi(s.half.x * 2.0 / DOME))
	var deep := maxi(1, roundi(s.half.z * 2.0 / DOME))
	for i in across:
		for j in deep:
			var x := ((i + 0.5) / across * 2.0 - 1.0) * s.half.x
			var z := ((j + 0.5) / deep * 2.0 - 1.0) * s.half.z
			var rose := (i * 7 + j * 3) % 4 == 0
			t.ball(white, 1.5, Vector3(x, under - 0.02, z), Vector3(1.0, 0.1, 1.0), 14)  # coord-ok: a size
			if rose:
				t.ball(tiles, 0.7, Vector3(x, under - 0.12, z), Vector3(1.0, 0.16, 1.0), 12)  # coord-ok: a size
	var mi := MeshInstance3D.new()
	mi.name = "Ceiling"
	mi.mesh = t.mesh()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)
