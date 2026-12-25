class_name ForestTrails
extends RefCounted
## The paths of a forest barri (docs/specs/collserola.md): a trodden ribbon of
## sand wherever a walk goes, rounded at the corners and ragged at its edges,
## and ferns, grass and fallen branches everywhere else. Scenery: no collider.

const WOODS := "woods_"  # ground the undergrowth stands on
const OVER := 0.012  # m the ribbon lies on the ground
const HALF := 1.25  # m
const RAGGED := 0.22  # m
const EVERY := 0.7  # m between its cross sections
const ROUND := 3.2  # m either side of a corner it is rounded over
const CELL := 0.5  # m
const CLEAR := 1.7  # m of path nothing grows on
const FERN_EVERY := Vector2(2.3, 2.3)
const GRASS_EVERY := Vector2(1.7, 1.7)
const SHRUB_EVERY := Vector2(3.6, 3.6)
const TWIG_EVERY := Vector2(5.0, 5.0)
const SAND := Color("#ab9169")
const FERN := Color("#587536")
const FERN_DARK := Color("#42602e")
const GRASS := Color("#7d8746")
const SHRUB := Color("#4d6b36")
const BERRY := Color("#c4472f")
const TWIG := Color("#6d5844")
const FRONDS := 7
const LEAFLETS := 6


static func add(root: Node3D, layout: Layout) -> void:
	var ways := lines(layout)
	var pieces: Array[MeshInstance3D] = []
	for way in ways:
		var mi := MeshInstance3D.new()
		mi.name = "Trail%d" % pieces.size()
		mi.mesh = ribbon(way, pieces.size())
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		pieces.append(mi)
	_grow(root, layout, ways)


## Where the paths run: each leg of the first and the third walk on one level,
## strung together until a flight of steps breaks them.
static func lines(layout: Layout) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	if not layout.anchors.has("spawn_human"):  # a test's bare ground
		return out
	for prefix: String in ["route", "far"]:
		var corners: Array[Vector3] = [layout.anchor("spawn_human")]
		corners.append_array(layout.route(prefix))
		var run := PackedVector3Array()
		for p in corners:
			if not run.is_empty() and absf(run[-1].y - p.y) > 0.05:
				if run.size() > 1:
					out.append(_rounded(run))
				run = PackedVector3Array()
			run.append(p)
		if run.size() > 1:
			out.append(_rounded(run))
	return out


## The corners cut into curves.
static func _rounded(run: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array([run[0]])
	for k in range(1, run.size() - 1):
		var at := run[k]
		var back := minf(ROUND, at.distance_to(run[k - 1]) * 0.45)
		var on := minf(ROUND, at.distance_to(run[k + 1]) * 0.45)
		var a := at.move_toward(run[k - 1], back)
		var b := at.move_toward(run[k + 1], on)
		for j in 6:
			var f := j / 5.0
			out.append(a.lerp(at, f).lerp(at.lerp(b, f), f))
	out.append(run[-1])
	return out


## The way as a strip: trodden sand with ragged edges.
static func ribbon(way: PackedVector3Array, salt: int) -> Mesh:
	var spots := PackedVector3Array()
	for k in way.size() - 1:
		var steps := maxi(1, roundi(way[k].distance_to(way[k + 1]) / EVERY))
		for j in steps:
			spots.append(way[k].lerp(way[k + 1], float(j) / steps))
	spots.append(way[-1])
	var points := PackedVector3Array()
	var index := PackedInt32Array()
	var normals := PackedVector3Array()
	var across: Array[float] = [-1.0, 0.0, 1.0]
	for k in spots.size():
		var on := spots[mini(k + 1, spots.size() - 1)] - spots[maxi(k - 1, 0)]
		var side := Vector3(-on.z, 0.0, on.x).normalized()
		var end := minf(minf(k, spots.size() - 1 - k) * EVERY / 1.6, 1.0)
		for f in across:
			var rough := sin(k * 0.83 + f * 4.0 + salt) * 0.5 + sin(k * 0.29 + f * 9.0) * 0.5
			var wide := (HALF + RAGGED * rough * absf(f)) * sqrt(maxf(end, 0.04))
			points.append(spots[k] + side * f * wide + Vector3.UP * (OVER + 0.004 * salt))
			normals.append(Vector3.UP)
	for k in spots.size() - 1:
		for j in across.size() - 1:
			var a := k * across.size() + j
			var b := a + across.size()
			index.append_array([a, b, a + 1, a + 1, b, b + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, Paving.make("saulo", SAND, 0.5).material(false))
	return mesh


## The squares of CELL within CLEAR of a path, where everything is trodden
## flat; the third number is the level.
static func beaten(ways: Array[PackedVector3Array]) -> Dictionary[Vector3i, bool]:
	var out: Dictionary[Vector3i, bool] = {}
	var reach := ceili(CLEAR / CELL)
	for way in ways:
		for k in way.size() - 1:
			var steps := maxi(1, ceili(way[k].distance_to(way[k + 1]) / CELL))
			for j in steps + 1:
				var mid := cell_of(way[k].lerp(way[k + 1], float(j) / steps))
				for dx in range(-reach, reach + 1):
					for dz in range(-reach, reach + 1):
						if dx * dx + dz * dz <= reach * reach:
							out[mid + Vector3i(dx, dz, 0)] = true
	return out


static func cell_of(p: Vector3) -> Vector3i:
	return Vector3i(floori(p.x / CELL), floori(p.z / CELL), roundi(p.y))


static func _grow(root: Node3D, layout: Layout, ways: Array[PackedVector3Array]) -> void:
	var grid := SolidGrid.new(layout.solids)
	var flat := beaten(ways)
	var cache: Dictionary[String, Material] = {}
	var kinds: Array[Array] = [
		[_fern(cache, FERN), FERN_EVERY, 0.55],
		[_fern(cache, FERN_DARK), FERN_EVERY * 1.2, 0.45],
		[WildWeeds.tuft(cache, GRASS, 0.24), GRASS_EVERY, 0.5],
		[_shrub(cache), SHRUB_EVERY, 0.4],
		[_twigs(cache), TWIG_EVERY, 0.5]
	]
	var paved: Array[Rect2] = []
	for s in layout.solids:
		if s.kind.id == "ground" and s.id.begins_with("col_"):
			paved.append(GroundMesh.rect_of(s).grow(0.3))
	for s in layout.solids:
		if s.kind.id != "ground" or not s.id.begins_with(WOODS):
			continue
		var box := GroundMesh.rect_of(s)
		for k in kinds.size():
			var mesh: Mesh = kinds[k][0]
			var every: Vector2 = kinds[k][1]
			var share: float = kinds[k][2]
			var stands: Array[Transform3D] = []
			for xf in WildWeeds.spots(grid, box, s.top(), every, share, 10 + k):
				var at := Vector2(xf.origin.x, xf.origin.z)
				var free := not paved.any(func(r: Rect2) -> bool: return r.has_point(at))
				if free and not flat.has(cell_of(xf.origin)):
					stands.append(xf)
			WildWeeds.lay(root, mesh, stands, s.top(), 10 + k)


## Fronds arching out of one crown, leaflets down both sides of each.
static func _fern(cache: Dictionary[String, Material], col: Color) -> Mesh:
	var t := ToyMesh.new()
	var mat: StandardMaterial3D = ToyMesh.paint(cache, "fern " + col.to_html(), col, 0.95)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var none: Array[Vector2] = []
	for k in FRONDS:
		var a := TAU * k / FRONDS + 0.3 * sin(k * 2.0)
		var out := Vector3(sin(a), 0.0, cos(a))
		var side := out.cross(Vector3.UP)
		var long := 0.5 + 0.12 * sin(k * 3.7)
		var last := Vector3.ZERO
		for j in LEAFLETS:
			var f := (j + 1.0) / LEAFLETS
			var at := out * long * f + Vector3.UP * long * (0.95 * f - 0.85 * f * f)
			var wide := 0.15 * long * 2.0 * sin(PI * (0.18 + 0.8 * f))
			var up := (Vector3.UP + out * 0.4 * f).normalized()
			t.leaf(mat, [last, at, last.lerp(at, 0.8) + side * wide], up, none)
			t.leaf(mat, [last, last.lerp(at, 0.8) - side * wide, at], up, none)
			last = at
	return t.mesh()


## Arboç and mastic: a low dark bush, a few red berries on it.
static func _shrub(cache: Dictionary[String, Material]) -> Mesh:
	var t := ToyMesh.new()
	var leaves := ToyMesh.paint(cache, "shrub", SHRUB, 0.95)
	var pale := ToyMesh.paint(cache, "shrub pale", SHRUB.lightened(0.16), 0.95)
	var berry := ToyMesh.paint(cache, "berry", BERRY, 0.5)
	for k in 6:
		var a := k * 2.4
		var out := 0.12 + 0.05 * k
		var at := Vector3(cos(a) * out, 0.2 + 0.06 * sin(k * 2.0), sin(a) * out)
		t.ball(leaves if k % 3 else pale, 0.2 - 0.012 * k, at, Vector3.ONE, 8)
		var on := at + Vector3(cos(a), 0.5, sin(a)).normalized() * 0.17
		if k % 2 == 0:
			t.ball(berry, 0.022, on, Vector3.ONE, 6)
	return t.mesh()


static func _twigs(cache: Dictionary[String, Material]) -> Mesh:
	var t := ToyMesh.new()
	var mat := ToyMesh.paint(cache, "twig", TWIG, 0.95)
	for k in 3:
		var a := k * 1.9
		var along := Vector3(cos(a), 0.0, sin(a))
		var at := Vector3(0.12 * k, 0.03, -0.1 * k)
		var bent := at + along * 0.05 + Vector3.UP * 0.04
		t.tube(mat, PackedVector3Array([at - along * 0.34, bent, at + along * 0.3]), 0.016, 4)
	return t.mesh()
