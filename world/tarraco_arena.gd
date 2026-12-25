class_name TarracoArena
extends RefCounted
## The seats of the amphitheatre (docs/specs/tarragona.md): rows of stone in
## an oval cut down the slope to the sand, stairs running down through them,
## whole on the land side and fallen to rubble toward the sea. Drawing only:
## the railing round the rim and the wall round the sand keep everybody off
## it, and those are solids of the layout.

const RAIL := "rim_rail/0"
const SAND_WALL := "podium_n/0"
const MIDDLE := Vector2(178.0, 84.0)
const INNER := Vector2(21.7, 13.2)  # m, half axes behind the wall round the sand
const OUTER := Vector2(42.0, 22.0)  # m, where the seats meet the rim
const CROWN := Vector2(44.2, 24.2)  # m, and the rim's own edge
const ROWS := 9
const WEDGES := 96  # blocks round a row
const GATE := 3.1  # m either side of the ways in
const SLIT := 0.0002  # rad, to one side of a way in or the other
const APRON := 0.65  # m, the stone from the first row in over the wall
const OVER := 0.025  # m the rim's stone lies over the ground behind it
const LEFT := 3  # rows left standing past the ways in: who walks there must be seen
const FEWEST := 2  # and in the middle, by the sea
const STAIRS := 16  # flights round the oval
const GRASS := Color("#8c9355")
const EARTH := Color("#a98f62")


static func add(root: Node3D, layout: Layout) -> void:
	var rail := layout.solid(RAIL)
	var low := layout.solid(SAND_WALL)
	if rail == null or low == null:
		return
	var t := ToyMesh.new()
	var cache: Dictionary[String, Material] = {}
	var mats := TarracoFurniture.stones(cache)
	mats.append(ToyMesh.paint(cache, "_tar_grass", GRASS, 1.0))
	mats.append(ToyMesh.paint(cache, "_tar_earth", EARTH, 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 47
	var foot := low.bottom()
	var from := low.top() - 0.02
	var rise := (rail.bottom() - from) / ROWS
	for w in WEDGES:
		var a := _edge(w, 1.0)
		var b := _edge(w + 1, -1.0)
		var stand := standing((a + b) * 0.5)
		for k in ROWS:
			_block(t, mats, rng, Vector2(a, b), k, stand, Vector2(from, rise), foot)
		_crown(t, mats, rng, Vector2(a, b), stand, rail.bottom() + OVER, foot)
		var lap := INNER - Vector2.ONE * APRON
		var y := from - OVER
		t.sheet(
			mats[1], [_oval(lap, a, y), _oval(lap, b, y), at(0.0, b, y), at(0.0, a, y)], Vector3.UP
		)
	for s in STAIRS:
		_stair(t, mats[1], TAU * (s + 0.5) / STAIRS, from, rise)
	var mi := MeshInstance3D.new()
	mi.name = "Amphitheatre"
	mi.mesh = t.mesh()
	root.add_child(mi)


## The angle where block `w` starts. The blocks share their edges, but at the
## two ways in, where each keeps to its own side.
static func _edge(w: int, side: float) -> float:
	var way_in := w * 2 % WEDGES == 0
	return TAU * w / WEDGES + (SLIT * side if way_in else 0.0)


## How many rows still stand at the angle `a`, from east round by north.
static func standing(a: float) -> int:
	var sea := -sin(a)  # 1 in the middle of the sea side
	return ROWS if sea < 0.0 else roundi(lerpf(LEFT, FEWEST, smoothstep(0.3, 0.8, sea)))


## A point of the seats: `f` 0 at the sand to 1 at the rim, kept clear of the
## two ways in.
static func at(f: float, a: float, y: float) -> Vector3:
	return _oval(INNER.lerp(OUTER, f), a, y)


static func _oval(half: Vector2, a: float, y: float) -> Vector3:
	var out := Vector2(cos(a) * half.x, -sin(a) * half.y)
	if absf(out.y) < GATE:
		out.y = GATE * (1.0 if out.y >= 0.0 else -1.0)
	return Vector3(MIDDLE.x + out.x, y, MIDDLE.y + out.y)


## One block of one row: its top and the face up to the next, or the rubble
## that lies where it stood.
static func _block(
	t: ToyMesh,
	mats: Array[Material],
	rng: RandomNumberGenerator,
	way: Vector2,
	k: int,
	stand: int,
	rows: Vector2,
	foot: float
) -> void:
	var f0 := k / float(ROWS)
	var f1 := (k + 1.0) / ROWS
	var y := rows.x + rows.y * k
	var lying := k >= stand
	var pick := mats[0 if rng.randf() < 0.45 else 1 if rng.randf() < 0.85 else 2]
	if lying:
		y = maxf(
			rows.x + rows.y * (stand - 0.4 * (k - stand)) - rng.randf_range(0.0, 0.3), foot + 0.5
		)
		var patch := sin(way.x * 7.0 + k * 0.6) + sin(way.x * 17.0 - k * 0.9) * 0.6
		pick = mats[3 if patch + rng.randf_range(-0.4, 0.4) > -0.3 else 4]
	elif rng.randf() < 0.03:
		pick = mats[3]
	var up := y + rows.y
	t.sheet(
		pick, [at(f0, way.x, y), at(f0, way.y, y), at(f1, way.y, y), at(f1, way.x, y)], Vector3.UP
	)
	if not lying:
		var mid := (way.x + way.y) * 0.5
		var inward := Vector3(-cos(mid), 0.0, sin(mid))
		var face: Array[Vector3] = [
			at(f1, way.x, y), at(f1, way.y, y), at(f1, way.y, up), at(f1, way.x, up)
		]
		t.sheet(mats[2] if k % 3 == 0 else pick, face, inward)
		var lip: Array[Vector3] = [  # the edge of the seat, a shade paler
			at(f1, way.x, up - 0.08) + inward * 0.05,
			at(f1, way.y, up - 0.08) + inward * 0.05,
			at(f1, way.y, up) + inward * 0.05,
			at(f1, way.x, up) + inward * 0.05
		]
		t.sheet(mats[1], lip, inward)
		return
	var skirt := foot + 0.2
	var here := (way.x + way.y) * 0.5
	var toward := Vector3(-cos(here), 0.0, sin(here))
	var drop: Array[Vector3] = [
		at(f0, way.x, skirt), at(f0, way.y, skirt), at(f0, way.y, y), at(f0, way.x, y)
	]
	t.sheet(mats[4], drop, toward)
	t.sheet(mats[4], drop, -toward)
	if rng.randf() < 0.3:  # a block that rolled off
		var size := Vector3(
			rng.randf_range(0.5, 1.1), rng.randf_range(0.35, 0.6), rng.randf_range(0.5, 0.8)
		)
		var turn := Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * PI, 0.2))
		t.box(mats[rng.randi() % 3], size, at(lerpf(f0, f1, 0.5), here, y + size.y * 0.3), turn)


## The stone round the top, over the jagged edge of the ground behind it.
static func _crown(
	t: ToyMesh,
	mats: Array[Material],
	rng: RandomNumberGenerator,
	way: Vector2,
	stand: int,
	y: float,
	foot: float
) -> void:
	var top := y if stand == ROWS else foot + 0.5
	var pick := mats[rng.randi() % 2] if stand == ROWS else mats[4]
	var rim := CROWN if stand == ROWS else OUTER + Vector2.ONE
	var ring: Array[Vector3] = [
		_oval(OUTER, way.x, top),
		_oval(OUTER, way.y, top),
		_oval(rim, way.y, top),
		_oval(rim, way.x, top)
	]
	t.sheet(pick, ring, Vector3.UP)


## Low steps, two to a row, from the rim down to the sand.
static func _stair(t: ToyMesh, m: Material, a: float, from: float, rise: float) -> void:
	for k in standing(a) - 1:
		var y := from + rise * k
		var here := at((k + 0.78) / ROWS, a, y + rise * 0.25)
		var next := at((k + 1.2) / ROWS, a, y + rise * 0.25)
		if absf(here.z - MIDDLE.y) < GATE + 1.0:
			return
		var out := Vector3(next.x - here.x, 0.0, next.z - here.z).normalized()
		var turn := Basis(Vector3.UP, atan2(out.x, out.z))
		t.box(m, Vector3(1.0, rise * 0.5, 0.5), here, turn)  # coord-ok: a size
