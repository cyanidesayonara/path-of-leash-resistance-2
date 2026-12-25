class_name TarracoTown
extends RefCounted
## The buildings of Tarragona's upper town (docs/specs/tarragona.md), sculpted:
## the cathedral with its great door, its rose window and the front nobody
## finished, the arcaded side of the Carrer Merceria, and the tower in the
## Roman wall. Modelled facing +z, their feet on the frame's floor.

const CHURCH := "tarraco_cathedral"
const ARCADE := "tarraco_merceria"
const TOWER := "tarraco_tower"
const WALLS := 0.34  # share of the parcel's height its walls surely fill
const TILE := Color("#b56f47")
const DOOR := Color("#6b3b2a")
const GLASS := Color("#2f4356")
const ROSE := Color("#8d4a63")
const LEAD := Color("#2f3438")
const WOOD := Color("#74543a")
const SHOP := Color("#3a3129")
const DEEP := 1.7  # m the front stands back between its buttresses
const HALL := 11.0  # m, half the middle part's width
const FRONT := 19.0  # m, its wall before the stones run out
const ROSE_AT := 13.9  # m
const ROSE_R := 3.2  # m
const LOGGIA := 3.05  # m, the walk under the arcade
const BAY := 5.8  # m from pier to pier
const FIRST := 0.6  # m, the first pier from the west end
const SPRING := 3.2  # m, where the arches leave the piers
const CROWN := 5.0  # m, their points
## The three houses over them: walls, shutters, how far each tops the parcel.
const PLASTERS: Array[Color] = [Color("#d39a68"), Color("#cdb288"), Color("#e4d3b2")]
const SHUTTERS: Array[Color] = [Color("#5b7a66"), Color("#6b4a34"), Color("#4f6b7a")]
const UP: Array[float] = [0.9, 2.6, 0.2]  # m


static func is_part(id: String) -> bool:
	return id.begins_with(CHURCH) or id.begins_with(ARCADE) or id.begins_with(TOWER)


static func mesh(s: Solid, cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * s.half.y)
	if s.id.begins_with(CHURCH):
		_cathedral(t, s.half, cache)
	elif s.id.begins_with(ARCADE):
		_arcade(t, s.half, cache)
	else:
		_tower(t, s.half, cache)
	return t.mesh()


# --- the cathedral ----------------------------------------------------------


static func _cathedral(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var mats := TarracoFurniture.stones(cache)
	var tiles := ToyMesh.paint(cache, "_tar_tile", TILE, 0.92)
	var z := half.z - DEEP
	var deep := z + half.z
	# the nave behind the front, its aisles and the chapels at the sides
	t.box(mats[0], Vector3(HALL * 1.5, 15.0, deep), Vector3(0.0, 7.5, (z - half.z) * 0.5))
	_roof(t, tiles, Vector3(HALL * 1.5 + 0.6, 2.6, deep - 1.0), Vector3(0.0, 15.0, -DEEP))
	for side: float in [-1.0, 1.0]:
		var aisle := Vector3(6.6, 11.0, half.z * 2.0 - 0.5)
		t.box(mats[0], aisle, Vector3(side * (HALL + 3.0), 5.5, -0.25))
		var chapel := Vector3(half.x - HALL - 5.8, 8.0, half.z * 2.0 - 0.2)
		var out := side * (half.x - chapel.x * 0.5)
		t.box(mats[1], chapel, Vector3(out, 4.0, -0.1))
		t.box(tiles, chapel + Vector3(0.3, -7.7, 0.1), Vector3(out, 8.1, -0.1))  # coord-ok: a size
		var lid := aisle + Vector3(0.4, -10.7, 0.2)  # coord-ok: a size
		t.box(tiles, lid, Vector3(side * (HALL + 3.0), 11.1, -0.25))
		_side_door(t, Vector3(side * (HALL + 3.2), 0.0, half.z - 0.5), cache)
		_corbels(t, mats[1], Vector3(side * (HALL + 3.0), 10.5, half.z - 0.46), 6.4)
		_window(t, Vector3(out, 2.4, half.z - 0.2), Vector2(0.9, 2.6), cache)
	_front(t, half, z, cache)
	_buttresses(t, half, cache)
	_door(t, Vector3(0.0, 0.0, z), cache)
	_rose(t, Vector3(0.0, ROSE_AT, z + 0.06), cache)
	_lantern(t, Vector3(0.0, 15.6, -3.4), cache)  # coord-ok: a size
	_belfry(t, Vector3(half.x - 7.2, 0.0, -3.6), cache)


## A pitched roof along z, `size.y` high at its ridge, its foot at `at`.
static func _roof(t: ToyMesh, tiles: Material, size: Vector3, at: Vector3) -> void:
	var slope := atan2(size.y, size.x * 0.5)
	var wide := Vector2(size.x * 0.5, size.y).length() + 0.2
	for side: float in [-1.0, 1.0]:
		var mid := at + Vector3(side * size.x * 0.25, size.y * 0.5, 0.0)
		t.box(tiles, Vector3(wide, 0.3, size.z), mid, Basis(Vector3.BACK, -side * slope))


## The flat of the front in courses, its top left as the masons left it.
static func _front(
	t: ToyMesh, half: Vector3, z: float, cache: Dictionary[String, Material]
) -> void:
	var mats := TarracoFurniture.stones(cache)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1331
	var wide := HALL - 1.4
	t.box(mats[0], Vector3(wide * 2.0, FRONT, 0.9), Vector3(0.0, FRONT * 0.5, z - 0.45))
	for y: float in [9.6, 17.8]:
		t.box(mats[1], Vector3(wide * 2.0, 0.34, 0.36), Vector3(0.0, y, z + 0.05))
	for k in 110:  # a stone here and there a shade off
		var size := Vector3(rng.randf_range(0.8, 1.5), 0.5, 0.06)
		var at := Vector3(
			rng.randf_range(-wide + 1.0, wide - 1.0), rng.randi() % 34 * 0.54 + 0.6, z
		)
		if Vector2(at.x, at.y - ROSE_AT).length() > ROSE_R + 1.2:
			t.box(mats[1 + rng.randi() % 2], size, at)
	var cols := 17
	for c in cols:  # the gable they never closed
		var f := absf(c - (cols - 1) * 0.5) / ((cols - 1) * 0.5)
		var x := (c + 0.5) * wide * 2.0 / cols - wide
		var high := (
			lerpf(3.9, 0.7, f) + rng.randf_range(-0.5, 0.5) - (1.6 if c in [10, 11] else 0.0)
		)
		var size := Vector3(wide * 2.0 / cols + 0.02, high, 0.9)
		t.box(mats[rng.randi() % 2], size, Vector3(x, FRONT + high * 0.5, z - 0.45))
	t.box(mats[2], Vector3(0.5, 0.5, 0.7), Vector3(1.9, FRONT + 2.5, half.z - DEEP - 0.4))  # coord-ok


## Two towers of buttresses either side of the front, thinner a storey at a
## time, a spire on each and saints round their feet.
static func _buttresses(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var mats := TarracoFurniture.stones(cache)
	for side: float in [-1.0, 1.0]:
		var x := side * (HALL - 1.7)
		var steps: Array[Vector3] = [
			Vector3(3.8, 0.0, 8.8), Vector3(3.2, 8.8, 15.2), Vector3(2.5, 15.2, 20.4)  # coord-ok
		]
		for s in steps:
			var at := Vector3(x, (s.y + s.z) * 0.5, half.z - 0.04 - 1.9)
			t.box(mats[0], Vector3(s.x, s.z - s.y, s.x), at)
			var lip := Vector3(x, s.z, at.z)
			t.box(mats[1], Vector3(s.x + 0.3, 0.32, s.x + 0.3), lip)
		var z := half.z - 1.94
		t.cylinder(mats[1], 1.35, 0.06, 3.6, Vector3(x, 22.3, z), 4, Basis(Vector3.UP, 0.0))
		for k in 4:
			var out := HillFurniture.round_at(TAU * (k + 0.5) / 4.0, 1.5)
			t.cylinder(mats[1], 0.24, 0.02, 1.5, Vector3(x, 21.2, z) + out, 6)
		for k in 3:  # the saints, each under a little spire
			var foot := Vector3(x + (k - 1) * 1.12, 2.0, half.z - 0.02)
			_saint(t, mats[1], foot)


## A robed figure on a bracket with a canopy over their head.
static func _saint(t: ToyMesh, m: Material, foot: Vector3) -> void:
	var robe := PackedVector2Array(
		[Vector2(0.26, 0.0), Vector2(0.24, 0.6), Vector2(0.27, 1.15), Vector2(0.1, 1.42)]
	)
	t.box(m, Vector3(0.7, 0.24, 0.5), foot + Vector3.DOWN * 0.12)  # coord-ok: a size
	t.lathe(m, robe, foot, 8)
	t.ball(m, 0.15, foot + Vector3.UP * 1.56, Vector3.ONE, 8)
	t.cylinder(m, 0.36, 0.36, 0.16, foot + Vector3.UP * 1.95, 6)
	t.cylinder(m, 0.3, 0.02, 0.9, foot + Vector3.UP * 2.45, 6)


## The great door: five pointed arches one inside the other, a steep gable
## over them, two leaves with a figure on the post between.
static func _door(t: ToyMesh, foot: Vector3, cache: Dictionary[String, Material]) -> void:
	var mats := TarracoFurniture.stones(cache)
	var wood := ToyMesh.paint(cache, "_tar_door", DOOR, 0.75)
	var lead := ToyMesh.paint(cache, "_tar_lead", LEAD, 0.5, 0.4)
	for k in 5:
		var half := 3.7 - 0.42 * k
		var line := PackedVector3Array()
		line.append(foot + Vector3(-half, 0.0, 0.95 - 0.2 * k))
		for p in pointed(half, 13):
			line.append(foot + Vector3(p.x, 3.6 + p.y, 0.95 - 0.2 * k))
		line.append(foot + Vector3(half, 0.0, 0.95 - 0.2 * k))
		t.tube(mats[1 if k % 2 == 0 else 0], line, 0.25, 7)
	var inner := 2.0
	t.box(wood, Vector3(inner * 2.0, 3.6, 0.16), foot + Vector3(0.0, 1.8, 0.1))  # coord-ok: a size
	for k in 6:  # iron bands across both leaves
		var y := 0.5 + 0.56 * k
		t.box(lead, Vector3(inner * 2.0 - 0.2, 0.07, 0.05), foot + Vector3(0.0, y, 0.2))
	t.box(mats[1], Vector3(0.34, 3.7, 0.34), foot + Vector3(0.0, 1.85, 0.28))  # coord-ok: a size
	_saint(t, mats[1], foot + Vector3(0.0, 1.5, 0.5))  # coord-ok: a size
	# what is over the leaves: three rows of small figures in a pointed field
	for k in 5:
		var y := 3.75 + 0.62 * k
		var wide := inner * 1.9 * sqrt(1.0 - pow(k / 5.4, 2.0))
		t.box(mats[1], Vector3(wide, 0.6, 0.14), foot + Vector3(0.0, y + 0.3, 0.06))
		for j in 5 - k:
			var x := (j - (4 - k) * 0.5) * 0.62
			t.ball(mats[0], 0.15, foot + Vector3(x, y + 0.28, 0.2), Vector3(0.8, 1.5, 0.6), 6)  # coord-ok
	for side: float in [-1.0, 1.0]:  # the gable
		var line := PackedVector3Array(
			[foot + Vector3(side * 4.3, 4.9, 0.6), foot + Vector3(0.0, 9.9, 0.4)]  # coord-ok
		)
		t.tube(mats[1], line, 0.24, 6)
		for k in 6:
			var f := (k + 0.5) / 6.0
			t.ball(
				mats[1],
				0.2,
				line[0].lerp(line[1], f) + Vector3(side * 0.24, 0.2, 0.0),
				Vector3.ONE,
				6
			)
	t.ball(mats[1], 0.3, foot + Vector3(0.0, 10.1, 0.4), Vector3(0.8, 1.6, 0.8), 7)  # coord-ok
	var ring := PackedVector3Array()
	for k in 17:
		var out := HillFurniture.round_at(TAU * k / 16.0, 0.42)
		ring.append(foot + Vector3(out.x, 8.45 + out.z, 0.3))
	t.tube(mats[1], ring, 0.12, 5)


## A pointed arch `half` wide each way, from its left foot to its right.
static func pointed(half: float, steps: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var r := half * 1.5  # each side struck from beyond the middle
	for k in steps:
		var x := lerpf(-half, half, k / float(steps - 1))
		out.append(Vector2(x, sqrt(maxf(r * r - pow(absf(x) + r - half, 2.0), 0.0))))
	return out


## The rose: rings of moulding, a wheel of twelve lights round a smaller one,
## leaded glass behind.
static func _rose(t: ToyMesh, at: Vector3, cache: Dictionary[String, Material]) -> void:
	var mats := TarracoFurniture.stones(cache)
	var blue := ToyMesh.paint(cache, "_tar_glass", GLASS, 0.2, 0.2)
	var red := ToyMesh.paint(cache, "_tar_rose", ROSE, 0.2, 0.2)
	var flat := Basis(Vector3.RIGHT, PI * 0.5)
	t.cylinder(blue, ROSE_R, ROSE_R, 0.08, at, 36, flat)
	t.cylinder(red, ROSE_R * 0.42, ROSE_R * 0.42, 0.1, at, 24, flat)
	for k in 4:
		_ring(
			t,
			mats[1 if k % 2 == 0 else 0],
			at + Vector3.BACK * (0.3 - 0.07 * k),
			ROSE_R + 0.5 - 0.2 * k,
			0.17
		)
	_ring(t, mats[1], at + Vector3.BACK * 0.1, ROSE_R * 0.42, 0.11)
	_ring(t, mats[1], at + Vector3.BACK * 0.1, ROSE_R * 0.16, 0.12)
	for k in 12:
		var way := Vector3(sin(TAU * k / 12.0), cos(TAU * k / 12.0), 0.0)
		var spoke := PackedVector3Array([at + way * ROSE_R * 0.16, at + way * ROSE_R * 0.74])
		for p in 2:
			spoke[p] += Vector3.BACK * 0.1
		t.tube(mats[1], spoke, 0.07, 5)
		var next := Vector3(sin(TAU * (k + 0.5) / 12.0), cos(TAU * (k + 0.5) / 12.0), 0.0)
		_ring(t, mats[1], at + next * ROSE_R * 0.82 + Vector3.BACK * 0.1, ROSE_R * 0.17, 0.07, 10)


static func _ring(
	t: ToyMesh, m: Material, at: Vector3, r: float, thick: float, parts := 28
) -> void:
	var line := PackedVector3Array()
	for k in parts + 1:
		line.append(at + Vector3(sin(TAU * k / parts), cos(TAU * k / parts), 0.0) * r)
	t.tube(m, line, thick, 6)


## A round-headed Romanesque door of the older church, a small rose over it.
static func _side_door(t: ToyMesh, foot: Vector3, cache: Dictionary[String, Material]) -> void:
	var mats := TarracoFurniture.stones(cache)
	var wood := ToyMesh.paint(cache, "_tar_door", DOOR, 0.75)
	var blue := ToyMesh.paint(cache, "_tar_glass", GLASS, 0.2, 0.2)
	var flat := Basis(Vector3.RIGHT, PI * 0.5)
	t.box(wood, Vector3(2.0, 2.5, 0.12), foot + Vector3(0.0, 1.25, 0.05))  # coord-ok: a size
	t.cylinder(wood, 1.0, 1.0, 0.12, foot + Vector3(0.0, 2.5, 0.05), 16, flat)  # coord-ok: a size
	for k in 3:
		var r := 1.1 + 0.26 * k
		var line := PackedVector3Array([foot + Vector3(-r, 0.0, 0.1 + 0.1 * k)])
		for j in 13:
			var a := PI * j / 12.0
			line.append(foot + Vector3(-cos(a) * r, 2.5 + sin(a) * r, 0.1 + 0.1 * k))
		line.append(foot + Vector3(r, 0.0, 0.1 + 0.1 * k))
		t.tube(mats[1 if k % 2 == 0 else 0], line, 0.15, 6)
	var rose := foot + Vector3(0.0, 7.2, 0.06)  # coord-ok: a size
	t.cylinder(blue, 1.15, 1.15, 0.08, rose, 20, flat)
	_ring(t, mats[1], rose + Vector3.BACK * 0.08, 1.2, 0.16, 20)
	_ring(t, mats[1], rose + Vector3.BACK * 0.08, 0.36, 0.08, 10)
	for k in 6:
		var way := Vector3(sin(TAU * k / 6.0), cos(TAU * k / 6.0), 0.0)
		var spoke := PackedVector3Array([rose + way * 0.36, rose + way * 1.15])
		t.tube(mats[1], spoke, 0.07, 5)


## Little blocks holding up a cornice.
static func _corbels(t: ToyMesh, m: Material, at: Vector3, wide: float) -> void:
	t.box(m, Vector3(wide, 0.24, 0.4), at + Vector3.UP * 0.3)
	var n := roundi(wide / 0.7)
	for k in n:
		var x := (k + 0.5) * wide / n - wide * 0.5
		t.box(m, Vector3(0.24, 0.32, 0.3), at + Vector3(x, 0.02, 0.0))  # coord-ok: a size


## A slim pointed window in a wall that faces +z.
static func _window(
	t: ToyMesh, foot: Vector3, size: Vector2, cache: Dictionary[String, Material]
) -> void:
	var mats := TarracoFurniture.stones(cache)
	var dark := ToyMesh.paint(cache, "_tar_glass", GLASS, 0.2, 0.2)
	var half := size.x * 0.5
	t.box(dark, Vector3(size.x, size.y, 0.1), foot + Vector3(0.0, size.y * 0.5, 0.02))
	var line := PackedVector3Array([foot + Vector3(-half, 0.0, 0.06)])
	for p in pointed(half, 9):
		line.append(foot + Vector3(p.x, size.y + p.y, 0.06))
		t.box(
			dark,
			Vector3(size.x / 9.0, p.y + 0.02, 0.09),
			foot + Vector3(p.x * 0.9, size.y + p.y * 0.5, 0.02)
		)
	line.append(foot + Vector3(half, 0.0, 0.06))
	t.tube(mats[1], line, 0.09, 5)
	t.box(mats[1], Vector3(size.x + 0.4, 0.18, 0.3), foot + Vector3(0.0, -0.06, 0.04))  # coord-ok


## The eight-sided lantern over the crossing.
static func _lantern(t: ToyMesh, foot: Vector3, cache: Dictionary[String, Material]) -> void:
	var mats := TarracoFurniture.stones(cache)
	var dark := ToyMesh.paint(cache, "_tar_glass", GLASS, 0.2, 0.2)
	var tiles := ToyMesh.paint(cache, "_tar_tile", TILE, 0.92)
	_eight(t, mats[0], foot, 0.0, 6.4, 4.6)
	for k in 8:
		var turn := Basis(Vector3.UP, TAU * k / 8.0)
		var face := foot + turn * Vector3(0.0, 3.6, 4.6)  # coord-ok: a size
		for j: float in [-0.8, 0.8]:
			t.box(dark, Vector3(0.7, 2.9, 0.1), face + turn * Vector3(j, 0.0, 0.0), turn)  # coord-ok
	var roof := PackedVector2Array([Vector2(5.3, 0.0), Vector2(5.2, 0.24), Vector2(0.0, 2.1)])
	t.lathe(tiles, roof, foot + Vector3.UP * 6.4, 8, Basis(Vector3.UP, -PI / 8.0))


## The bell tower: a square shaft, then eight sides with tall pointed
## openings, a parapet and a bell in an iron frame.
static func _belfry(t: ToyMesh, foot: Vector3, cache: Dictionary[String, Material]) -> void:
	var mats := TarracoFurniture.stones(cache)
	var dark := ToyMesh.paint(cache, "_tar_dark_hole", LEAD, 0.95)
	var lead := ToyMesh.paint(cache, "_tar_lead", LEAD, 0.5, 0.4)
	t.box(mats[0], Vector3(7.4, 19.0, 7.4), foot + Vector3.UP * 9.5)  # coord-ok: a size
	for y: float in [12.6, 19.0]:
		t.box(mats[1], Vector3(7.8, 0.36, 7.8), foot + Vector3.UP * y)  # coord-ok: a size
	_eight(t, mats[0], foot, 19.0, 31.0, 3.5)
	var lip := PackedVector2Array(
		[Vector2(3.2, -0.2), Vector2(4.1, -0.05), Vector2(4.15, 0.2), Vector2(3.0, 0.3)]
	)
	for y: float in [24.4, 31.0]:
		t.lathe(mats[1], lip, foot + Vector3.UP * y, 8, Basis(Vector3.UP, -PI / 8.0))
	for k in 8:
		var turn := Basis(Vector3.UP, TAU * k / 8.0)
		var was := t.frame
		t.frame = was * Transform3D(turn, foot + turn * Vector3(0.0, 25.4, 3.52))  # coord-ok
		t.box(dark, Vector3(1.1, 3.4, 0.08), Vector3(0.0, 1.7, 0.0))  # coord-ok: a size
		for p in pointed(0.55, 7):
			t.box(dark, Vector3(0.18, p.y + 0.02, 0.08), Vector3(p.x * 0.88, 3.4 + p.y * 0.5, 0.0))
		t.box(mats[1], Vector3(0.14, 3.6, 0.16), Vector3(0.0, 1.8, 0.04))  # coord-ok: a size
		t.box(mats[1], Vector3(2.7, 0.9, 0.2), Vector3(0.0, 6.2, 0.1))  # coord-ok: a size
		t.frame = was
	var bell := foot + Vector3.UP * 31.4
	for k in 4:
		var out := HillFurniture.round_at(TAU * (k + 0.5) / 4.0, 1.5)
		t.tube(
			lead,
			PackedVector3Array(
				[bell + out, bell + out * 0.7 + Vector3.UP * 2.6, bell + Vector3.UP * 4.0]
			),
			0.08,
			5
		)
	t.cylinder(lead, 0.7, 0.3, 1.1, bell + Vector3.UP * 1.9, 10)


## A prism of eight flat sides, `r` from its middle to each.
static func _eight(
	t: ToyMesh, m: Material, foot: Vector3, low: float, high: float, r: float
) -> void:
	var side := Vector3(2.0 * r * tan(PI / 8.0) + 0.04, high - low, 0.6)
	for k in 8:
		var turn := Basis(Vector3.UP, TAU * k / 8.0)
		t.box(m, side, foot + turn * Vector3(0.0, (low + high) * 0.5, r - 0.3), turn)


# --- the arcade -------------------------------------------------------------


## Three houses, each over two pointed arches: the walk under them is the
## ground's, the piers are props.
static func _arcade(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var mats := TarracoFurniture.stones(cache)
	var wood := ToyMesh.paint(cache, "_tar_wood", WOOD, 0.85)
	var z := half.z + LOGGIA
	var bays := floori((half.x * 2.0 - FIRST) / BAY)
	for k in bays:
		var x := FIRST + BAY * (k + 0.5) - half.x
		_bay(t, mats, Vector3(x, 0.0, z - 0.16), BAY * 0.5)
		_shop(t, k, Vector3(x, 0.0, half.z), cache)
		for j in 4:
			var beam := Vector3(x + (j - 1.5) * BAY * 0.25, CROWN + 0.22, half.z + LOGGIA * 0.5)
			t.box(wood, Vector3(0.18, 0.2, LOGGIA), beam)
	var from := -half.x
	for h in PLASTERS.size():
		var to := FIRST + BAY * 2.0 * (h + 1) - half.x
		to = half.x if h == PLASTERS.size() - 1 else to
		_house(t, h, Vector3((from + to) * 0.5, half.y * 2.0, half.z), to - from, cache)
		from = to


## One of them, `at` the middle of its shop wall and the parcel's top.
static func _house(
	t: ToyMesh, h: int, at: Vector3, wide: float, cache: Dictionary[String, Material]
) -> void:
	var mats := TarracoFurniture.stones(cache)
	var wall := ToyMesh.paint(cache, "_tar_plaster_%d" % h, PLASTERS[h], 0.95)
	var wood := ToyMesh.paint(cache, "_tar_shutter_%d" % h, SHUTTERS[h], 0.8)
	var tiles := ToyMesh.paint(cache, "_tar_tile", TILE, 0.92)
	var dark := ToyMesh.paint(cache, "_tar_shop", SHOP, 0.6)
	var iron := ToyMesh.paint(cache, "_tar_lead", LEAD, 0.5, 0.4)
	var high := at.y + UP[h]
	var deep := at.z * 2.0
	t.box(wall, Vector3(wide, high, deep), Vector3(at.x, high * 0.5, 0.0))
	var over := high - CROWN - 0.3
	var z := at.z + LOGGIA
	t.box(
		wall, Vector3(wide, over, LOGGIA + 0.2), Vector3(at.x, high - over * 0.5, z - LOGGIA * 0.5)
	)
	t.box(mats[1], Vector3(wide, 0.22, 0.4), Vector3(at.x, CROWN + 0.45, z + 0.06))
	t.box(mats[1], Vector3(wide, 0.24, 0.5), Vector3(at.x, high - 0.05, z + 0.1))
	var lid := Vector3(wide + 0.1, 0.24, deep + LOGGIA + 0.7)
	t.box(tiles, lid, Vector3(at.x, high + 0.3, LOGGIA * 0.5), Basis(Vector3.RIGHT, 0.05))
	var floors := floori((high - CROWN - 0.9) / 2.7)
	for f in floors:
		var y := CROWN + 0.95 + 2.75 * f
		for j in 4:
			var x := at.x + (j - 1.5) * wide * 0.24
			if h == 1 and f == 0:  # the old one kept its Gothic windows
				_window(t, Vector3(x, y + 0.3, z + 0.1), Vector2(0.8, 1.1), cache)
				continue
			var tall := 1.95 if f == 0 else 1.4
			t.box(mats[1], Vector3(1.2, tall + 0.2, 0.1), Vector3(x, y + tall * 0.5, z + 0.08))
			t.box(dark, Vector3(0.9, tall, 0.12), Vector3(x, y + tall * 0.5, z + 0.1))
			for side: float in [-1.0, 1.0]:
				var leaf := Vector3(x + side * 0.74, y + tall * 0.5, z + 0.16)
				t.box(wood, Vector3(0.5, tall, 0.06), leaf)
			if f == 0:
				t.box(mats[1], Vector3(1.9, 0.12, 0.7), Vector3(x, y - 0.06, z + 0.4))  # coord-ok
				t.box(iron, Vector3(1.9, 0.05, 0.05), Vector3(x, y + 0.9, z + 0.72))  # coord-ok
				for b in 9:
					var bar := Vector3(x + (b - 4) * 0.23, y + 0.44, z + 0.72)
					t.box(iron, Vector3(0.03, 0.9, 0.03), bar)  # coord-ok: a size
				for side: float in [-0.93, 0.93]:
					t.box(iron, Vector3(0.04, 0.05, 0.6), Vector3(x + side, y + 0.9, z + 0.42))  # coord-ok


## The arch's line over the piers, `x` from the bay's middle.
static func _arch(x: float, open: float) -> float:
	if absf(x) >= open:
		return SPRING
	var f := absf(x) / open
	return SPRING + (CROWN - SPRING) * sqrt(1.0 - f) * (0.9 + 0.1 * f)


## One pointed arch: its wall in front and behind, the underside between.
static func _bay(t: ToyMesh, mats: Array[Material], foot: Vector3, half: float) -> void:
	var open := half - 0.34
	var parts := 24
	var deep := 0.31
	for k in parts:
		var x0 := lerpf(-open, open, k / float(parts))
		var x1 := lerpf(-open, open, (k + 1.0) / parts)
		_slab(t, mats, foot, Vector2(x0, _arch(x0, open)), Vector2(x1, _arch(x1, open)), deep)
	for side: float in [-1.0, 1.0]:
		var ends := Vector2(side * open, side * half)
		var a := Vector2(minf(ends.x, ends.y), SPRING)
		_slab(t, mats, foot, a, Vector2(maxf(ends.x, ends.y), SPRING), deep)
		var line := PackedVector3Array()
		for k in 9:
			var x := side * (1.0 - k / 8.0) * open
			line.append(foot + Vector3(x, _arch(x, open), deep))
		t.tube(mats[1], line, 0.11, 5)


## The wall over a stretch of the arch, from `a` to `b`, up to the houses.
static func _slab(
	t: ToyMesh, mats: Array[Material], foot: Vector3, a: Vector2, b: Vector2, deep: float
) -> void:
	var top := CROWN + 0.4
	for side: float in [-1.0, 1.0]:
		var z := side * deep
		var face: Array[Vector3] = [
			foot + Vector3(a.x, a.y, z),
			foot + Vector3(b.x, b.y, z),
			foot + Vector3(b.x, top, z),
			foot + Vector3(a.x, top, z)
		]
		t.sheet(mats[0], face, Vector3(0.0, 0.0, side))
	var under: Array[Vector3] = [
		foot + Vector3(a.x, a.y, -deep),
		foot + Vector3(b.x, b.y, -deep),
		foot + Vector3(b.x, b.y, deep),
		foot + Vector3(a.x, a.y, deep)
	]
	t.sheet(mats[2], under, Vector3(b.y - a.y, a.x - b.x, 0.0).normalized())


## A shop's dark door and window in the back wall of the walk.
static func _shop(t: ToyMesh, k: int, foot: Vector3, cache: Dictionary[String, Material]) -> void:
	var dark := ToyMesh.paint(cache, "_tar_shop", SHOP, 0.6)
	var wood := ToyMesh.paint(cache, "_tar_wood", WOOD, 0.85)
	var tones: Array[Color] = [Color("#2f6f73"), Color("#a5532f"), Color("#c49a3c")]
	var cloth := ToyMesh.paint(cache, "_tar_cloth_%d" % (k % 3), tones[k % 3], 0.9)
	t.box(wood, Vector3(3.6, 2.7, 0.1), foot + Vector3.UP * 1.35)  # coord-ok: a size
	t.box(dark, Vector3(1.2, 2.3, 0.12), foot + Vector3(-1.0, 1.15, 0.02))  # coord-ok: a size
	t.box(dark, Vector3(1.8, 1.4, 0.12), foot + Vector3(0.75, 1.55, 0.02))  # coord-ok: a size
	var awning := Vector3(3.7, 0.08, 0.9)  # coord-ok: a size
	t.box(cloth, awning, foot + Vector3(0.0, 2.75, 0.4), Basis(Vector3.RIGHT, 0.4))  # coord-ok


# --- the tower in the wall ---------------------------------------------------


static func _tower(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var mats := TarracoFurniture.stones(cache)
	var dark := ToyMesh.paint(cache, "_tar_shop", SHOP, 0.6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 217
	var high := half.y * 2.0 - 3.0
	t.box(
		mats[0],
		Vector3(half.x * 2.0, high, half.z * 2.0) - Vector3(0.24, 0.0, 0.24),  # coord-ok: a size
		Vector3.UP * high * 0.5
	)
	for face in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * face)
		var wide := half.x if face % 2 == 0 else half.z
		var deep := half.z if face % 2 == 0 else half.x
		var y := 0.0
		while y < high - 0.2:
			var giant := y < 2.4
			var tall := minf(0.8 if giant else 0.56, high - y)
			var x := -wide
			while x < wide - 0.01:
				var run := rng.randf_range(1.0, 1.9)
				if wide - x - run < 0.6:
					run = wide - x
				var size := Vector3(run - 0.03, tall - 0.03, 0.16)
				var at := Vector3(x + run * 0.5, y + tall * 0.5, deep - 0.09)
				t.box(
					mats[2 if giant and rng.randf() < 0.5 else rng.randi() % 2],
					size,
					turn * at,
					turn
				)
				x += run
			y += tall
		for k in 2:
			var slit := turn * Vector3((k - 0.5) * 2.6, 7.6 + 1.4 * k, deep)
			t.box(dark, Vector3(0.26, 1.3, 0.06), slit, turn)  # coord-ok: a size
	t.box(mats[1], Vector3(half.x * 2.0 + 0.3, 0.3, half.z * 2.0 + 0.3), Vector3.UP * high)
	var r := minf(half.x, half.z) * 0.86
	_eight(t, mats[0], Vector3.ZERO, high, high + 4.4, r)
	t.cylinder(mats[1], r, r, 0.3, Vector3.UP * (high + 3.7), 8, Basis(Vector3.UP, PI / 8.0))
	for k in 16:
		var turn := Basis(Vector3.UP, TAU * k / 16.0)
		var out := r - 0.3 if k % 2 == 0 else r / cos(PI / 8.0) - 0.4
		t.box(mats[1], Vector3(0.8, 0.8, 0.5), turn * Vector3(0.0, high + 4.8, out), turn)  # coord-ok
