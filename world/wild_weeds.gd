class_name WildWeeds
extends RefCounted
## What comes up where nobody sweeps (docs/specs/sant-adria.md): grass and
## rubble all over a yard, and dune grass along the top of the beach beside
## it. Scenery under a dog's knee: no collider, nothing in the way.

const YARD := "yard"  # the paving it grows through (Paving.KINDS)
const CELL := 40.0  # m, one MultiMesh's square
const EVERY := Vector2(2.4, 2.4)  # m between two places a tuft may stand
const SHARE := 0.7
const DUNES := 7.0  # m of beach under grass, from its land side
const DUNE_EVERY := Vector2(1.5, 1.2)
const RUBBLE_EVERY := Vector2(9.0, 9.0)
const RUBBLE_SHARE := 0.4
const RANGE := 85.0  # m
const CLEAR := 0.35  # m off anything solid
const BLADES := 11
const GRASS := Color("#7d8a45")
const DRY := Color("#b9a869")
const CHUNK := Color("#8e887d")


static func add(root: Node3D, layout: Layout, style: BarriStyle) -> void:
	var yards: Array[Solid] = []
	for s in layout.solids:
		if s.kind.shape == KindRecord.Shape.GROUND and style.paving_of(s.id).kind == YARD:
			yards.append(s)
	if yards.is_empty():
		return
	var grid := SolidGrid.new(layout.solids)
	var cache: Dictionary[String, Material] = {}
	var green := tuft(cache, GRASS, 0.34)
	var dry := tuft(cache, DRY, 0.42)
	var chunks := _rubble(cache)
	for s in yards:
		var box := Rect2(
			s.center.x - s.half.x, s.center.z - s.half.z, s.half.x * 2.0, s.half.z * 2.0
		)
		_scatter(root, grid, green, box, s.top(), EVERY, SHARE, 1)
		_scatter(root, grid, dry, box, s.top(), EVERY * 1.3, SHARE * 0.6, 2)
		_scatter(root, grid, chunks, box, s.top(), RUBBLE_EVERY, RUBBLE_SHARE, 3)
	for s in layout.solids:
		if s.id.begins_with(BeachDressing.SAND):
			var box := Rect2(s.center.x - s.half.x, s.center.z - s.half.z, s.half.x * 2.0, DUNES)
			_scatter(root, grid, dry, box, s.top(), DUNE_EVERY, 0.6, 4)
			_scatter(root, grid, green, box, s.top(), DUNE_EVERY * 1.6, 0.6, 5)


## Where they stand: jittered off a grid, `share` of the places taken, none
## inside anything.
static func spots(
	grid: SolidGrid, box: Rect2, y: float, every: Vector2, share: float, salt: int
) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(("%d %s" % [salt, box]).hash())
	for i in floori(box.size.x / every.x):
		for j in floori(box.size.y / every.y):
			var at := box.position + (Vector2(i, j) + Vector2(rng.randf(), rng.randf())) * every
			var turn := rng.randf() * TAU
			var big := rng.randf_range(0.6, 1.35)
			if rng.randf() > share:
				continue
			var p := Vector3(at.x, y, at.y)
			var body := p + Vector3.UP * 0.05
			if Collide.push_out_near(grid, body, CLEAR, 0.4).is_equal_approx(body):
				out.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * big), p))
	return out


static func _scatter(
	root: Node3D,
	grid: SolidGrid,
	mesh: Mesh,
	box: Rect2,
	y: float,
	every: Vector2,
	share: float,
	salt: int
) -> void:
	lay(root, mesh, spots(grid, box, y, every, share, salt), y, salt)


## `mesh` at each of `stands`, a MultiMesh to each CELL square of them.
static func lay(root: Node3D, mesh: Mesh, stands: Array[Transform3D], y: float, salt: int) -> void:
	var cells: Dictionary[Vector2i, Array] = {}
	for xf in stands:
		var cell := Vector2i((Vector2(xf.origin.x, xf.origin.z) / CELL).floor())
		if not cells.has(cell):
			cells[cell] = []
		cells[cell].append(xf)
	for cell: Vector2i in cells:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = cells[cell].size()
		var origin := Vector3((cell.x + 0.5) * CELL, y, (cell.y + 0.5) * CELL)
		for k in cells[cell].size():
			var xf: Transform3D = cells[cell][k]
			xf.origin -= origin
			mm.set_instance_transform(k, xf)
		var mi := MultiMeshInstance3D.new()
		mi.name = "Weeds_%d_%d_%d" % [salt, cell.x, cell.y]
		mi.multimesh = mm
		mi.position = origin
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = RANGE
		root.add_child(mi)


## Blades out of one root, bending over; lit from both sides.
static func tuft(cache: Dictionary[String, Material], col: Color, tall: float) -> Mesh:
	var t := ToyMesh.new()
	var mat: StandardMaterial3D = ToyMesh.paint(cache, "weed " + col.to_html(), col, 0.95)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var none: Array[Vector2] = []
	for k in BLADES:
		var a := TAU * k * 0.618
		var lean := 0.25 + 0.6 * fposmod(k * 0.37, 1.0)
		var high := tall * (0.6 + 0.4 * fposmod(k * 0.71, 1.0))
		var out := Vector3(sin(a), 0.0, cos(a))
		var side := out.cross(Vector3.UP) * 0.024
		var mid := out * lean * high * 0.35 + Vector3.UP * high * 0.65
		var tip := out * lean * high + Vector3.UP * high
		var up := (Vector3.UP + out * 0.4).normalized()
		t.leaf(mat, [-side, side, mid + side * 0.8], up, none)
		t.leaf(mat, [-side, mid + side * 0.8, mid - side * 0.8], up, none)
		t.leaf(mat, [mid - side * 0.8, mid + side * 0.8, tip], up, none)
	return t.mesh()


static func _rubble(cache: Dictionary[String, Material]) -> Mesh:
	var t := ToyMesh.new()
	var gray := ToyMesh.paint(cache, "chunk", CHUNK, 0.95)
	var brick := ToyMesh.paint(cache, "brick", PowerStation.RUST, 0.95)
	for k in 6:
		var a := k * 2.4
		var r := 0.12 + 0.07 * k
		var size := Vector3(0.2, 0.11, 0.15) * (1.2 - 0.12 * k)  # coord-ok: a size
		var turn := Basis(Vector3(0.3, 1.0, 0.2).normalized(), a)  # coord-ok: an axis
		var at := Vector3(sin(a) * r, size.y * 0.35, cos(a) * r)
		t.box(brick if k % 3 == 1 else gray, size, at, turn)
	return t.mesh()
