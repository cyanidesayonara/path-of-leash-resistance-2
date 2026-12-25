class_name Basilica
extends RefCounted
## The Sagrada Família (docs/specs/sagrada-familia.md): three parcels, its
## crossing, its apse and its nave, sculpted as one church. Two facades with
## four bell towers each and the front that is still being built, the towers
## of the evangelists and of Mary round the tall one, fruit on its pinnacles.
## The colliders are the parcels' boxes; at body height the walls keep to them.

enum Way { NATIVITY, PASSION }  # to the west, over the pond, and to the east

const STONE_SHADER := preload("res://world/shaders/temple_stone.gdshader")
const CROSSING := "basilica_temple"
const APSE := "basilica_apse"
const NAVE := "basilica_nave"
const STONE := Color("#d9c29c")
const PALE_STONE := Color("#e6d8be")
const DARK := Color("#3a2f26")
const DOOR := Color("#5c4a36")
const WHITE := Color("#f3eee0")
const CRANE := Color("#d8a72e")
const NET := Color("#7f9a86")
const FRUIT_SHAPE := Vector3(1.0, 1.15, 1.0)
const FRUIT: Array[Color] = [
	Color("#d8472e"), Color("#e6a52a"), Color("#7fa03c"), Color("#c9651f"), Color("#8a3f6a")
]
const ROUND := 14  # sides of a tower
const SLOTS := 8  # openings round one
const WALL_TOP := 0.86  # share of a parcel's height its walls stand


static func is_part(id: String) -> bool:
	return id == CROSSING or id == APSE or id == NAVE


static func mesh(s: Solid, cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	match s.id:
		CROSSING:
			_crossing(t, s.half, cache)
		APSE:
			_apse(t, s.half, cache)
		NAVE:
			_nave(t, s.half, cache)
	return t.mesh()


static func _stone(cache: Dictionary[String, Material], slotted: bool, pale := false) -> Material:
	var key := "_temple %s %s" % [slotted, pale]
	if not cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = STONE_SHADER
		m.set_shader_parameter("stone_color", PALE_STONE if pale else STONE)
		m.set_shader_parameter("slotted", 1.0 if slotted else 0.0)
		cache[key] = m
	return cache[key]


## The walls, the two side facades and the towers over the middle.
static func _crossing(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var top := _walls(t, half, cache)
	var foot := -half.y
	# the ends the apse and the nave leave bare, and a crown of stone all round
	_bays(t, Basis.IDENTITY, half.x, half.z, foot, top, cache)
	_bays(t, Basis(Vector3.UP, PI), half.x, half.z, foot, top, cache)
	var pale := _stone(cache, false, true)
	for x: float in [-1.0, 1.0]:
		for k in 7:
			var spot := Vector3(x * (half.x - 0.6), top, (k / 3.0 - 1.0) * (half.z - 0.6))
			_pinnacle(t, pale, spot, k * 3, 1.0 if k % 2 == 0 else 0.7, cache)
	for way: Way in [Way.NATIVITY, Way.PASSION]:
		var out := -1.0 if way == Way.NATIVITY else 1.0
		_facade(t, half, way, cache)
		for k in 4:
			var z := (k - 1.5) * half.z * 0.46
			var inner := k == 1 or k == 2
			var at := Vector3(out * (half.x - 2.6), foot, z)
			_bell_tower(t, at, 2.15, 50.0 if inner else 43.0, cache)
	for x: float in [-1.0, 1.0]:  # the evangelists
		for z: float in [-1.0, 1.0]:
			var at := Vector3(x * 7.4, top, z * 7.4)
			_big_tower(t, at, 2.5, 34.0, cache)
			t.ball(_white(cache), 0.9, at + Vector3.UP * 35.0, Vector3.ONE, 10)
	_big_tower(t, Vector3.UP * top, 4.6, 50.0, cache)
	var cross := Vector3.UP * (top + 53.0)
	t.box(_white(cache), Vector3(0.9, 6.4, 0.9), cross)  # coord-ok: a size
	for turn: float in [0.0, PI * 0.5]:
		var arm := Vector3(4.6, 0.9, 0.9)  # coord-ok: a size
		t.box(_white(cache), arm, cross + Vector3.UP * 1.2, Basis(Vector3.UP, turn))


## A stone spire with a fruit on it, `size` times as big as the largest.
static func _pinnacle(
	t: ToyMesh,
	stone: Material,
	at: Vector3,
	pick: int,
	size: float,
	cache: Dictionary[String, Material]
) -> void:
	t.cylinder(stone, 0.75 * size, 0.3 * size, 4.4 * size, at + Vector3.UP * 2.0 * size, 8)
	var color := FRUIT[pick % FRUIT.size()]
	var fruit := ToyMesh.paint(cache, "_fruit_%s" % color.to_html(), color, 0.4)
	t.ball(fruit, 0.7 * size, at + Vector3.UP * 4.7 * size, FRUIT_SHAPE, 9)


static func _white(cache: Dictionary[String, Material]) -> Material:
	return ToyMesh.paint(cache, "_temple_white", WHITE, 0.5)


## Plain walls with a tall window in every bay and a gable with fruit on it
## over each. Gives back where they stop, in the node's frame.
static func _walls(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> float:
	var stone := _stone(cache, false)
	var foot := -half.y
	var top := foot + half.y * 2.0 * WALL_TOP
	var size := Vector3(half.x * 2.0, top - foot, half.z * 2.0)
	t.box(stone, size, Vector3.UP * (foot + size.y * 0.5))
	# a low roof behind the gables
	var ridge := PackedVector2Array([Vector2(1.0, 0.0), Vector2(0.3, 1.0), Vector2(0.0, 1.05)])
	var lid := Basis.from_scale(Vector3(half.x * 1.36, 4.2, half.z * 1.36))
	t.lathe(_stone(cache, false, true), ridge, Vector3.UP * top, 4, lid)
	return top


## Windows along one wall: `turn` faces it out, `wide` is half its length,
## `out` how far it stands from the middle.
static func _bays(
	t: ToyMesh,
	turn: Basis,
	wide: float,
	out: float,
	foot: float,
	top: float,
	cache: Dictionary[String, Material]
) -> void:
	var pale := _stone(cache, false, true)
	var glass := BrokenTiles.paint(cache, "glass")
	var count := maxi(1, roundi(wide * 2.0 / 5.2))
	for k in count:
		var x := ((k + 0.5) / count * 2.0 - 1.0) * wide
		var at := turn * Vector3(x, 0.0, out)
		_pointed(t, pale, Transform3D(turn, at + Vector3.UP * (foot + 4.0)), 3.4, 9.6, 0.12)
		_pointed(t, glass, Transform3D(turn, at + Vector3.UP * (foot + 4.5)), 2.6, 8.6, 0.18)
		var gable := Transform3D(turn, at + Vector3.UP * (top - 1.6))
		_triangle(t, pale, gable, wide * 2.0 / count * 0.92, 5.4, 0.5)
		_pointed(t, glass, gable.translated_local(Vector3.UP * 0.9), 1.1, 2.2, 0.56)
		var tip := gable * (Vector3.UP * 5.5)
		var color := FRUIT[(k * 2 + int(absf(out))) % FRUIT.size()]
		var fruit := ToyMesh.paint(cache, "_fruit_%s" % color.to_html(), color, 0.4)
		t.cylinder(pale, 0.42, 0.24, 1.5, tip + Vector3.UP * 0.3, 8)
		t.ball(fruit, 0.62, tip + Vector3.UP * 1.45, Vector3(1.0, 1.15, 1.0), 9)  # coord-ok: a size
		# the buttress beside it
		var edge := turn * Vector3(x + wide / count, 0.0, out)
		if k < count - 1:
			var post := Vector3(0.7, top - foot - 1.0, 0.3)
			t.box(pale, post, edge + Vector3.UP * (foot + post.y * 0.5), turn)


## A side of the crossing with its three doors: the Nativity to the west,
## heaped with stone like wet sand, the Passion to the east on bare bones.
static func _facade(
	t: ToyMesh, half: Vector3, way: Way, cache: Dictionary[String, Material]
) -> void:
	var out := -1.0 if way == Way.NATIVITY else 1.0
	var turn := Basis(Vector3.UP, out * PI * 0.5)
	var stone := _stone(cache, false)
	var pale := _stone(cache, false, true)
	var dark := ToyMesh.paint(cache, "_temple_dark", DARK, 0.95)
	var door := ToyMesh.paint(cache, "_temple_door", DOOR, 0.6)
	var glass := BrokenTiles.paint(cache, "glass")
	var foot := -half.y
	for k in 3:
		var middle := k == 1
		var x := (k - 1) * half.z * 0.56
		var tall := 9.5 if middle else 6.8
		var wide := 5.4 if middle else 4.2
		var at := turn * Vector3(x, 0.0, half.x) + Vector3.UP * foot
		var place := Transform3D(turn, at)
		_pointed(t, pale, place, wide, tall, 0.1)
		_pointed(t, dark, place, wide * 0.76, tall * 0.86, 0.14)
		var leaf := Vector3(wide * 0.6, 3.1, 0.12)
		t.box(door, leaf, place * Vector3(0.0, 1.55, 0.12), turn)  # coord-ok: a size
		if way == Way.NATIVITY:
			var hood := place.translated_local(Vector3.UP * tall * 0.72)
			_triangle(t, stone, hood, wide * 1.35, 9.5 if middle else 6.5, 1.1)
			for j in 7:  # what the masons heaped on it
				var f := j / 6.0 * 2.0 - 1.0
				var up := (1.0 - absf(f)) * (8.6 if middle else 5.8) + 0.4
				var lump := hood * Vector3(f * wide * 0.64, up, 1.0)
				t.ball(stone, 0.75 + 0.25 * (j % 2), lump, Vector3.ONE, 7)
	if way == Way.NATIVITY:
		var tree := turn * Vector3(0.0, foot + 23.5, half.x + 0.2)
		var leaves := BrokenTiles.paint(cache, "hedge")
		t.lathe(
			leaves,
			PackedVector2Array([Vector2(1.7, 0.0), Vector2(1.3, 1.6), Vector2(0.0, 5.2)]),
			tree,
			10
		)
		for j in 6:
			var a := j * 2.1
			var dove := HillFurniture.round_at(a, 1.35 - j * 0.17, 0.6 + j * 0.6)
			t.ball(_white(cache), 0.2, tree + dove, Vector3.ONE, 6)
		return
	# the Passion's porch: six bones leaning out to a slab
	for k in 6:
		var x := (k / 5.0 * 2.0 - 1.0) * half.z * 0.82
		var low := turn * Vector3(x * 1.04, foot, half.x - 0.1)
		var knee := low + Vector3.UP * 2.6  # clear over a head before it leans
		var high := turn * Vector3(x * 0.8, foot + 11.0, half.x + 2.6)
		t.tube(pale, PackedVector3Array([low, knee, high]), 0.32, 8)
	var slab := Vector3(half.z * 1.7, 0.7, 3.2)
	var over := turn * Vector3(0.0, foot + 11.3, half.x + 1.4)
	t.box(pale, slab, over, turn)
	_triangle(t, pale, Transform3D(turn, over + Vector3.UP * 0.35), half.z * 1.5, 5.0, 1.0)
	_pointed(t, glass, Transform3D(turn, turn * Vector3(0.0, foot + 17.4, half.x)), 3.6, 5.2, 0.25)


static func _apse(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var top := _walls(t, half, cache)
	var foot := -half.y
	_bays(t, Basis(Vector3.UP, PI), half.x, half.z, foot, top, cache)
	_bays(t, Basis(Vector3.UP, PI * 0.5), half.z, half.x, foot, top, cache)
	_bays(t, Basis(Vector3.UP, -PI * 0.5), half.z, half.x, foot, top, cache)
	# Mary's tower, a lit star on it
	var at := Vector3(0.0, top, half.z * 0.2)
	_big_tower(t, at, 3.2, 36.0, cache)
	var star := ToyMesh.paint(cache, "_temple_star", Color("#fff3cf"), 0.3)
	for turn: Basis in [
		Basis.IDENTITY, Basis(Vector3.RIGHT, PI * 0.5), Basis(Vector3.BACK, PI * 0.5)
	]:
		var spike := PackedVector2Array([Vector2(0.0, -2.0), Vector2(0.5, 0.0), Vector2(0.0, 2.0)])
		t.lathe(star, spike, at + Vector3.UP * 38.0, 4, turn)


## The nave, and at its south end the front nobody has finished: stumps of
## towers in netting, and the crane.
static func _nave(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var top := _walls(t, half, cache)
	var foot := -half.y
	_bays(t, Basis(Vector3.UP, PI * 0.5), half.z, half.x, foot, top, cache)
	_bays(t, Basis(Vector3.UP, -PI * 0.5), half.z, half.x, foot, top, cache)
	var stone := _stone(cache, false)
	var pale := _stone(cache, false, true)
	var dark := ToyMesh.paint(cache, "_temple_dark", DARK, 0.95)
	var door := ToyMesh.paint(cache, "_temple_door", DOOR, 0.6)
	for k in 3:
		var x := (k - 1) * half.x * 0.62
		var tall := 10.5 if k == 1 else 7.6
		var wide := 6.4 if k == 1 else 5.0
		var place := Transform3D(Basis.IDENTITY, Vector3(x, foot, half.z))
		_pointed(t, pale, place, wide, tall, 0.1)
		_pointed(t, dark, place, wide * 0.78, tall * 0.88, 0.14)
		t.box(door, Vector3(wide * 0.6, 3.4, 0.12), place * Vector3(0.0, 1.7, 0.12))  # coord-ok: a size
		var hood := place.translated_local(Vector3.UP * tall * 0.9)
		_triangle(t, stone, hood, wide * 1.15, 3.2 if k == 1 else 2.6, 0.6)
		var light := Transform3D(
			Basis.IDENTITY, Vector3(x, foot + (13.4 if k == 1 else 10.8), half.z)
		)
		_pointed(t, pale, light.translated_local(Vector3.DOWN * 0.5), 3.4, 6.4, 0.12)
		_pointed(t, BrokenTiles.paint(cache, "glass"), light, 2.6, 5.4, 0.18)
	var net := ToyMesh.paint(cache, "_temple_net", NET, 0.95)
	var steel := ToyMesh.paint(cache, "_temple_crane", CRANE, 0.6)
	for k in 4:
		var x := (k - 1.5) * half.x * 0.5
		var tall := 6.0 + 3.5 * ((k * 3) % 4)
		var at := Vector3(x, top, half.z - 3.0)
		t.cylinder(stone, 2.2, 2.0, tall, at + Vector3.UP * tall * 0.5, ROUND)
		t.box(net, Vector3(4.9, 3.0, 4.9), at + Vector3.UP * (tall - 0.4))  # coord-ok: a size
	_crane(t, steel, Vector3(half.x * 0.5, top, -half.z * 0.2))


## A tower crane, taller than what it builds, its arm out over the street.
static func _crane(t: ToyMesh, steel: Material, at: Vector3) -> void:
	var tall := 44.0
	for x: float in [-0.7, 0.7]:
		for z: float in [-0.7, 0.7]:
			var leg := Vector3(0.18, tall, 0.18)
			t.box(steel, leg, at + Vector3(x, tall * 0.5, z))
	for k in 14:
		var y := (k + 0.5) * tall / 14.0
		var lean := Basis(Vector3.BACK, 0.72 if k % 2 == 0 else -0.72)
		t.box(steel, Vector3(2.0, 0.12, 0.12), at + Vector3(0.0, y, 0.7), lean)  # coord-ok: a size
		t.box(steel, Vector3(2.0, 0.12, 0.12), at + Vector3(0.0, y, -0.7), lean)  # coord-ok: a size
	var hinge := at + Vector3.UP * (tall + 0.4)
	t.box(steel, Vector3(34.0, 0.5, 0.9), hinge + Vector3.RIGHT * 9.0)  # coord-ok: a size
	t.box(steel, Vector3(2.2, 2.0, 1.6), hinge + Vector3.LEFT * 7.0)  # coord-ok: a size
	t.box(steel, Vector3(0.3, 5.0, 0.3), hinge + Vector3.UP * 2.5)  # coord-ok: a size
	for x: float in [-7.5, 24.0]:
		var stay := PackedVector3Array([hinge + Vector3.UP * 5.0, hinge + Vector3.RIGHT * x])
		t.tube(steel, stay, 0.07, 4)


## A facade's tower: slotted, waisted at the top, its tip in colors.
static func _bell_tower(
	t: ToyMesh, at: Vector3, r: float, tall: float, cache: Dictionary[String, Material]
) -> void:
	var stops: Array[float] = [0.0, 0.3, 0.5, 0.65, 0.78, 0.88, 0.94]
	_shaft(t, _stone(cache, true), at, r, tall, stops)
	var tiles := BrokenTiles.paint(cache, "bench")
	var up := at + Vector3.UP * tall * 0.94
	var wide := _girth(0.94) * r
	var tip := PackedVector2Array(
		[
			Vector2(wide, 0.0),
			Vector2(wide * 1.25, 0.35),
			Vector2(wide * 0.7, 1.1),
			Vector2(wide * 0.62, 2.2),
			Vector2(wide * 1.5, 2.9),
			Vector2(wide * 1.5, 3.3),
			Vector2(0.0, 3.9)
		]
	)
	t.lathe(tiles, tip, up, 8)
	for k in 3:
		var ball := HillFurniture.round_at(TAU * k / 3.0, wide * 1.4, 3.2)
		t.ball(_white(cache), 0.32, up + ball, Vector3.ONE, 7)


## One of the six over the middle: eight-sided, with lit windows up it.
static func _big_tower(
	t: ToyMesh, at: Vector3, r: float, tall: float, cache: Dictionary[String, Material]
) -> void:
	var stops: Array[float] = [0.0, 0.25, 0.5, 0.7, 0.85, 0.95, 1.0]
	_shaft(t, _stone(cache, true, true), at, r, tall, stops)


## How wide a tower is a share `f` of the way up: straight, then closing in.
static func _girth(f: float) -> float:
	return 1.0 - 0.68 * pow(f, 2.2)


static func _shaft(
	t: ToyMesh, mat: Material, at: Vector3, r: float, tall: float, stops: Array[float]
) -> void:
	for i in stops.size() - 1:
		var lo := stops[i]
		var hi := stops[i + 1]
		for k in ROUND:
			var corners: Array[Vector3] = []
			var uvs: Array[Vector2] = []
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var f := lo if c.y == 0 else hi
				var a := TAU * (k + c.x) / ROUND
				corners.append(at + HillFurniture.round_at(a, r * _girth(f), tall * f))
				uvs.append(Vector2(float(k + c.x) / ROUND * SLOTS, tall * f))
			var out := HillFurniture.round_at(TAU * (k + 0.5) / ROUND, 1.0, 0.1).normalized()
			t.leaf(mat, [corners[0], corners[1], corners[2]], out, [uvs[0], uvs[1], uvs[2]])
			t.leaf(mat, [corners[0], corners[2], corners[3]], out, [uvs[0], uvs[2], uvs[3]])


## A pointed arch standing `proud` of a wall: `at` is its foot's middle, +z out.
static func _pointed(
	t: ToyMesh, mat: Material, at: Transform3D, wide: float, tall: float, proud: float
) -> void:
	var w := wide * 0.5
	var spring := maxf(tall - wide * 0.95, tall * 0.3)
	var outline: Array[Vector2] = [Vector2(-w, 0.0), Vector2(-w, spring)]
	for k in 4:
		var f := (k + 1) / 5.0
		outline.append(Vector2(-w * cos(f * PI * 0.5), lerpf(spring, tall, sin(f * PI * 0.44))))
	outline.append(Vector2(0.0, tall))
	for k in range(outline.size() - 2, -1, -1):
		outline.append(Vector2(-outline[k].x, outline[k].y))
	_plate(t, mat, at, outline, proud)


static func _triangle(
	t: ToyMesh, mat: Material, at: Transform3D, wide: float, tall: float, proud: float
) -> void:
	var w := wide * 0.5
	var outline: Array[Vector2] = [
		Vector2(-w, 0.0),
		Vector2(-w * 0.92, tall * 0.1),
		Vector2(0.0, tall),
		Vector2(w * 0.92, tall * 0.1),
		Vector2(w, 0.0)
	]
	_plate(t, mat, at, outline, proud)


## A flat shape `outline` with an edge back to the wall.
static func _plate(
	t: ToyMesh, mat: Material, at: Transform3D, outline: Array[Vector2], proud: float
) -> void:
	var out := at.basis.z
	var none: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var hub := at * Vector3(0.0, outline[outline.size() >> 1].y * 0.4, proud)
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var fa := at * Vector3(a.x, a.y, proud)
		var fb := at * Vector3(b.x, b.y, proud)
		t.leaf(mat, [hub, fa, fb], out, none)
		var side := b - a
		var normal := at.basis * Vector3(-side.y, side.x, 0.0).normalized()
		var corners: Array[Vector3] = [
			fa, fb, at * Vector3(b.x, b.y, -0.05), at * Vector3(a.x, a.y, -0.05)
		]
		t.sheet(mat, corners, normal)
