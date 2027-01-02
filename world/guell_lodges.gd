class_name GuellLodges
extends RefCounted
## Park Güell's houses (docs/specs/park-guell.md): the two gingerbread lodges
## either side of the gate, one under a mushroom and one under a tall checked
## tower with a cross, and Gaudí's pink house on the terrace. The collider
## is the parcel's box; the walls keep to it and the roofs swell over them.

const WHITE_TRIM := Color("#f1ece0")
const PINK := Color("#d99a86")
const DOOR := Color("#6a4a34")
const GREEN := Color("#3f6a52")
const WALLS := 0.72  # share of the parcel's height its walls stand


static func is_lodge(id: String) -> bool:
	return id.begins_with("guell_house") or id.begins_with("guell_casa")


static func mesh(s: Solid, cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	if s.id.begins_with("guell_casa"):
		_casa(t, s.half, cache)
	else:
		_lodge(t, s.half, s.id.ends_with("_w"), cache)
	return t.mesh()


static func _lodge(
	t: ToyMesh, half: Vector3, tower: bool, cache: Dictionary[String, Material]
) -> void:
	var rubble := BrokenTiles.paint(cache, "rubble")
	var white := BrokenTiles.paint(cache, "white")
	var roof := BrokenTiles.paint(cache, "roof")
	var foot := -half.y
	var top := foot + half.y * 2.0 * WALLS
	var size := Vector3(half.x * 2.0, top - foot, half.z * 2.0)
	t.box(rubble, size, Vector3.UP * (foot + size.y * 0.5))
	_windows(t, half, foot, 2.2, cache)
	# the edge of the roof, a white wave all round, then the saddle and lids
	t.box(white, Vector3(size.x + 0.5, 0.42, size.z + 0.5), Vector3.UP * (top + 0.1))
	var lid := Vector3(half.x * 0.98, half.y * 0.62, half.z * 0.98)
	t.ball(roof, 1.0, Vector3.UP * (top + 0.2), lid, 20)
	for x: float in [-0.55, 0.55]:
		var hump := Vector3(half.x * x, top + 0.4, half.z * 0.1)
		t.ball(roof, 1.0, hump, Vector3(half.x * 0.42, half.y * 0.8, half.z * 0.7), 16)
	var peak := top + half.y * 0.75
	if tower:
		_tower(t, Vector3(half.x * 0.45, top, -half.z * 0.3), cache)
	else:
		_mushroom(t, Vector3(-half.x * 0.35, peak, 0.0), 1.5, cache)
	_mushroom(t, Vector3(half.x * (-0.5 if tower else 0.6), peak - 0.3, half.z * 0.2), 0.7, cache)


## Rows of windows on all four walls, each in a white mosaic frame, the
## middle one downstairs, front and back, a door.
static func _windows(
	t: ToyMesh, half: Vector3, foot: float, at: float, cache: Dictionary[String, Material]
) -> void:
	var white := BrokenTiles.paint(cache, "white")
	var was := t.frame
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI * 0.5)
		var wide := half.x if side % 2 == 0 else half.z
		var out := half.z if side % 2 == 0 else half.x
		var count := maxi(1, roundi(wide * 2.0 / 2.9))
		for k in count:
			var x := ((k + 0.5) / count * 2.0 - 1.0) * wide
			var opens := (
				side % 2 == 0 and k == floori(count * 0.5) and is_equal_approx(foot, -half.y)
			)
			var tall := 2.2 if opens else 1.25
			var y := foot + (tall * 0.5 if opens else at)
			var frame := Vector3(1.35, tall + 0.35, 0.16)
			t.box(white, frame, turn * Vector3(x, y, out - 0.02), turn)
			t.frame.basis = was.basis * turn
			var sill := Vector3(x, y - tall * 0.5, out + 0.02)
			if opens:
				Openings.door(t, sill, Vector2(0.95, tall), cache, false, DOOR)
			else:
				Openings.window(t, sill, Vector2(0.9, tall), cache)
			t.frame = was
			var crown := turn * Vector3(x, y + tall * 0.5 + 0.12, out)
			var brow := (turn * Vector3(0.9, 0.0, 0.1)).abs() + Vector3.UP * 0.55  # coord-ok: a size
			t.ball(white, 0.62, crown, brow, 10)


## The guard's lodge wears a toadstool: white stalk, spotted red cap.
static func _mushroom(
	t: ToyMesh, at: Vector3, r: float, cache: Dictionary[String, Material]
) -> void:
	var white := BrokenTiles.paint(cache, "white")
	var cap := BrokenTiles.paint(cache, "roof")
	var stalk := PackedVector2Array(
		[Vector2(r * 0.75, -r), Vector2(r * 0.42, r * 0.3), Vector2(r * 0.5, r * 0.9)]
	)
	t.lathe(white, stalk, at, 14)
	var top := PackedVector2Array(
		[
			Vector2(r * 0.4, r * 0.75),
			Vector2(r * 1.05, r * 0.8),
			Vector2(r * 1.1, r * 1.0),
			Vector2(r * 0.85, r * 1.5),
			Vector2(r * 0.4, r * 1.85),
			Vector2(0.0, r * 1.95)
		]
	)
	t.lathe(cap, top, at, 16)


## Blue and white, waisted, with a four-armed cross on top.
static func _tower(t: ToyMesh, at: Vector3, cache: Dictionary[String, Material]) -> void:
	var checks := BrokenTiles.paint(cache, "tower")
	var white := BrokenTiles.paint(cache, "white")
	var trim := ToyMesh.paint(cache, "_guell_trim", WHITE_TRIM, 0.6)
	t.box(white, Vector3(3.0, 1.6, 3.0), at + Vector3.UP * 0.8)  # coord-ok: a size
	var shaft := PackedVector2Array(
		[
			Vector2(1.55, 1.4),
			Vector2(1.15, 3.6),
			Vector2(0.86, 7.0),
			Vector2(0.74, 10.5),
			Vector2(0.95, 11.6),
			Vector2(0.95, 12.0),
			Vector2(0.42, 12.6),
			Vector2(0.2, 14.0)
		]
	)
	t.lathe(checks, shaft, at, 18)
	var tip := at + Vector3.UP * 14.6
	t.box(trim, Vector3(0.22, 1.9, 0.22), tip)  # coord-ok: a size
	for turn: float in [0.0, PI * 0.5]:
		var arm := Vector3(1.3, 0.22, 0.22)  # coord-ok: a size
		t.box(trim, arm, tip + Vector3.UP * 0.35, Basis(Vector3.UP, turn))
	for k in 4:
		var end := HillFurniture.round_at(k * PI * 0.5, 0.65)
		t.ball(trim, 0.2, tip + end + Vector3.UP * 0.35, Vector3.ONE, 8)
	t.ball(trim, 0.24, tip + Vector3.UP * 0.95, Vector3.ONE, 8)


## The pink house: plain walls, a stepped gable, green shutters, a turret.
static func _casa(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var pink := ToyMesh.paint(cache, "_guell_pink", PINK, 0.9)
	var white := BrokenTiles.paint(cache, "white")
	var roof := BrokenTiles.paint(cache, "roof")
	var green := ToyMesh.paint(cache, "_guell_green", GREEN, 0.7)
	var foot := -half.y
	var top := foot + half.y * 2.0 * WALLS
	var size := Vector3(half.x * 2.0, top - foot, half.z * 2.0)
	t.box(pink, size, Vector3.UP * (foot + size.y * 0.5))
	for storey in maxi(1, floori(size.y / 3.0)):
		_windows(t, half, foot + storey * 3.0, 1.9, cache)
	t.box(white, Vector3(size.x + 0.44, 0.3, size.z + 0.44), Vector3.UP * (top + 0.05))
	var gable := PackedVector2Array(
		[Vector2(1.0, 0.0), Vector2(0.52, 0.62), Vector2(0.5, 0.7), Vector2(0.0, 1.0)]
	)
	var swell := Basis.from_scale(Vector3(half.x * 1.38, half.y * 0.62, half.z * 1.38))
	t.lathe(roof, gable, Vector3.UP * (top + 0.18), 4, swell)
	var turret := Vector3(half.x * 0.55, top, half.z * 0.45)
	t.box(pink, Vector3(2.0, 3.2, 2.0), turret + Vector3.UP * 1.6)  # coord-ok: a size
	t.box(green, Vector3(0.8, 1.4, 2.1), turret + Vector3.UP * 1.9)  # coord-ok: a size
	var spire := PackedVector2Array(
		[Vector2(1.6, 0.0), Vector2(0.9, 0.9), Vector2(0.35, 2.4), Vector2(0.12, 3.6)]
	)
	t.lathe(white, spire, turret + Vector3.UP * 3.2, 12)
	t.ball(green, 0.24, turret + Vector3.UP * 6.9, Vector3.ONE, 8)
