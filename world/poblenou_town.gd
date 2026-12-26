class_name PoblenouTown
extends RefCounted
## Poblenou's mills (docs/specs/poblenou.md): brick with a row of tall arched
## windows, brick piers between them, a stepped cornice, and a saw-toothed
## roof with its glass to the north. Modelled with their feet on the frame's
## floor, inside their parcels.

const MILLS := "pob_mill_"
const SHED := "pob_nau"
const WALLS := 0.7  # share of the parcel's height its walls surely fill
const BRICK := Color("#a65f45")
const DEEP_BRICK := Color("#84452f")
const LIME := Color("#d9cbb0")
const PANE := Color("#5f7680")
const FRAME := Color("#2f3a3c")
const ZINC := Color("#8c9698")
const BAY := 4.0  # m from pier to pier
const TOOTH := 6.0  # m, one tooth of the roof
const DOOR_EVERY := 5


static func is_part(id: String) -> bool:
	return id == SHED or id.begins_with(MILLS)


static func mesh(s: Solid, cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * s.half.y)
	var half := s.half
	var tall := half.y * 2.0
	var wall := tall * WALLS
	var brick := ToyMesh.paint(cache, "_pob_brick", BRICK, 0.95)
	var deep := ToyMesh.paint(cache, "_pob_deep", DEEP_BRICK, 0.95)
	t.box(brick, Vector3(half.x * 2.0 - 0.5, wall, half.z * 2.0 - 0.5), Vector3.UP * wall * 0.5)
	for k in 3:
		var out := 0.36 - 0.12 * k
		var size := Vector3(half.x * 2.0 - out, 0.16, half.z * 2.0 - out)
		t.box(deep if k == 1 else brick, size, Vector3.UP * (wall + 0.08 - 0.16 * k))
	for face: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]:
		_front(t, face, half, wall, cache)
	_teeth(t, half, wall, tall, cache)
	return t.mesh()


## One face: piers, and between them a tall window under a brick arch.
static func _front(
	t: ToyMesh, face: Vector3, half: Vector3, wall: float, cache: Dictionary[String, Material]
) -> void:
	var brick := ToyMesh.paint(cache, "_pob_brick", BRICK, 0.95)
	var deep := ToyMesh.paint(cache, "_pob_deep", DEEP_BRICK, 0.95)
	var lime := ToyMesh.paint(cache, "_pob_lime", LIME, 0.9)
	var pane := ToyMesh.paint(cache, "_pob_pane", PANE, 0.15, 0.2)
	var iron := ToyMesh.paint(cache, "_pob_frame", FRAME, 0.6)
	var wide := (half.x if absf(face.z) > 0.5 else half.z) * 2.0
	var turned := Basis(Vector3.UP, atan2(face.x, face.z))
	var out := absf(half.dot(face)) - 0.25
	var bays := maxi(1, roundi((wide - 0.6) / BAY))
	var step := (wide - 0.6) / bays
	for k in bays + 1:
		var x := -wide * 0.5 + 0.3 + step * k
		var pier := Vector3(0.5, wall - 0.3, 0.2)  # coord-ok: a size
		t.box(brick, pier, turned * Vector3(x, (wall - 0.3) * 0.5, out + 0.1), turned)
	var sill := 1.1
	var opening := minf(step - 1.4, 1.9)
	var high := wall * 0.62
	for k in bays:
		var x := -wide * 0.5 + 0.3 + step * (k + 0.5)
		var door := k % DOOR_EVERY == 2
		var foot := 0.0 if door else sill
		var mid := (foot + high) * 0.5
		t.box(
			pane, Vector3(opening, high - foot, 0.06), turned * Vector3(x, mid, out + 0.02), turned
		)
		t.cylinder(
			pane,
			opening * 0.5,
			opening * 0.5,
			0.06,
			turned * Vector3(x, high, out + 0.02),
			18,
			turned * Basis(Vector3.RIGHT, PI * 0.5)
		)
		for bar: float in [-0.25, 0.25]:
			var at := turned * Vector3(x + bar * opening, mid + opening * 0.2, out + 0.06)
			t.box(iron, Vector3(0.06, high - foot + opening * 0.4, 0.05), at, turned)
		for n in range(1, 4):
			var y := lerpf(foot, high, n / 3.0)
			t.box(iron, Vector3(opening, 0.06, 0.05), turned * Vector3(x, y, out + 0.06), turned)
		if not door:
			var ledge := Vector3(opening + 0.3, 0.14, 0.2)
			t.box(lime, ledge, turned * Vector3(x, sill - 0.07, out + 0.1), turned)
		for n in 9:
			var a := PI * n / 8.0
			var r := opening * 0.5 + 0.14
			var at := turned * Vector3(x + cos(a) * r, high + sin(a) * r, out + 0.07)
			var brick_size := Vector3(0.2, 0.3, 0.14)  # coord-ok: a size
			t.box(deep, brick_size, at, turned * Basis(Vector3.BACK, a - PI * 0.5))


## The saw-tooth: a steep pane to the north, a long zinc slope to the south.
static func _teeth(
	t: ToyMesh, half: Vector3, wall: float, tall: float, cache: Dictionary[String, Material]
) -> void:
	var zinc := ToyMesh.paint(cache, "_pob_zinc", ZINC, 0.55, 0.3)
	var brick := ToyMesh.paint(cache, "_pob_brick", BRICK, 0.95)
	var pane := ToyMesh.paint(cache, "_pob_pane", PANE, 0.15, 0.2)
	var long_x := half.x >= half.z
	var along := (half.x if long_x else half.z) - 0.4
	var across := (half.z if long_x else half.x) - 0.4
	var turned := Basis.IDENTITY if long_x else Basis(Vector3.UP, PI * 0.5)
	var n := maxi(1, roundi(along * 2.0 / TOOTH))
	var each := along * 2.0 / n
	var rise := minf(tall - wall - 0.2, each * 0.5)
	for k in n:
		var x := -along + each * k
		var upright := Vector3(0.1, rise, across * 2.0)
		t.box(pane, upright, turned * Vector3(x + 0.1, wall + rise * 0.5, 0.0), turned)
		var span := Vector2(each, rise).length()
		var lie := turned * Basis(Vector3.BACK, -atan2(rise, each))
		t.box(
			zinc,
			Vector3(span, 0.12, across * 2.0 + 0.1),
			turned * Vector3(x + each * 0.5, wall + rise * 0.5, 0.0),
			lie
		)
		for end: float in [-1.0, 1.0]:
			_gable(t, brick, turned, Vector3(x, wall, end * across), Vector2(each, rise), end)


static func _gable(
	t: ToyMesh, mat: Material, turned: Basis, at: Vector3, size: Vector2, end: float
) -> void:
	var a := turned * at
	var b := turned * (at + Vector3(0.0, size.y, 0.0))
	var c := turned * (at + Vector3(size.x, 0.0, 0.0))
	var uvs: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var verts: Array[Vector3] = [a, b, c]
	if end < 0.0:
		verts = [a, c, b]
	var down := t.frame.origin
	for k in 3:
		verts[k] += down
	t.leaf(mat, verts, turned * Vector3(0.0, 0.0, end), uvs)
