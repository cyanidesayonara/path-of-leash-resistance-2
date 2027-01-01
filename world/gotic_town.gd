class_name GoticTown
extends RefCounted
## The old town's own buildings (docs/specs/gotic.md), sculpted: the cathedral
## with its front of needles and the great spire over it, the cloister and its
## garden, a tower of the Roman gate and the bridge over Carrer del Bisbe.
## Modelled facing +z, their feet on the frame's floor.

const CHURCH := "gotic_cathedral"
const CLOISTER := "gotic_cloister"
const TOWER := "gotic_torre"
const BRIDGE := "stone_bridge"
const COLUMN := "temple_column"
const WALLS := 0.7  # share of the parcel's height its walls surely fill
const STONE := Color("#c4b394")
const PALE := Color("#dccdb0")
const DARK := Color("#8f7f66")
const HOLE := Color("#2d3440")
const TILE := Color("#a9674a")
const DOOR := Color("#5d3526")
const LEAF := Color("#5f7c44")
const WATER := Color("#6fa7a6")
const NAVE := 7.6  # m, half its width
const PALMS: Array[Vector3] = [
	Vector3(4.0, 0.0, 1.6), Vector3(8.4, 0.0, -1.8), Vector3(-8.6, 0.0, 1.0)  # coord-ok
]
const POND := Vector3(-3.0, 0.98, 0.0)
const FRONT := 21.0  # m, the front's wall in the middle
const SKIN := 0.5  # m the tiers stop behind the front, or the two fight over one plane
const LEADED: Array[Color] = [
	Color("#8f3b34"), Color("#2f5f86"), Color("#b0832f"), Color("#3c6f58"), Color("#5a3f6e")
]
const SILL := 0.15  # m the cloister's walls stand back, for what sticks out of them
const PANE := 0.9  # m, about the height of one color in a window


static func is_part(id: String) -> bool:
	return id.begins_with(CHURCH) or id.begins_with(CLOISTER) or id.begins_with(TOWER)


static func mesh(s: Solid, cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	var foot := Vector3.DOWN * s.half.y
	t.frame = Transform3D(Basis.IDENTITY, foot)
	if s.id.begins_with(CHURCH):  # its front looks toward the mountain
		t.frame = Transform3D(Basis(Vector3.UP, -PI * 0.5), foot)
		_cathedral(t, Vector3(s.half.z, s.half.y, s.half.x), cache)
	elif s.id.begins_with(CLOISTER):
		_cloister(t, s.half, cache)
	else:
		_tower(t, s.half, cache)
	return t.mesh()


static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if s.kind.id != BRIDGE and s.kind.id != COLUMN:
		return null
	var key := "gotic %s %.2f" % [s.kind.id, s.half.x]
	if not meshes.has(key):
		var t := ToyMesh.new()
		t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * s.half.y)
		if s.kind.id == COLUMN:
			_column(t, s.half, cache)
		else:
			_bridge(t, s.half, cache)
		meshes[key] = t.mesh()
	return meshes[key]


static func _stones(cache: Dictionary[String, Material]) -> Array[Material]:
	return [
		_laid(cache, "_got_laid_stone", STONE),
		_laid(cache, "_got_laid_pale", PALE),
		_laid(cache, "_got_laid_dark", DARK)
	]


## Stone in courses, for walls.
static func _laid(cache: Dictionary[String, Material], key: String, col: Color) -> Material:
	if not cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = Basilica.STONE_SHADER
		m.set_shader_parameter("stone_color", col)
		cache[key] = m
	return cache[key]


## The same stones cut from one piece each, for columns.
static func _whole(cache: Dictionary[String, Material]) -> Array[Material]:
	return [
		ToyMesh.paint(cache, "_got_stone", STONE, 0.95),
		ToyMesh.paint(cache, "_got_pale", PALE, 0.95),
		ToyMesh.paint(cache, "_got_dark", DARK, 0.96)
	]


static func _hole(cache: Dictionary[String, Material]) -> Material:
	return ToyMesh.paint(cache, "_got_hole", HOLE, 0.35, 0.1)


# --- the cathedral ----------------------------------------------------------


static func _cathedral(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var m := _stones(cache)
	var tile := ToyMesh.paint(cache, "_got_tile", TILE, 0.92)
	var z := half.z - 1.6  # the wall of the front, behind its buttresses
	var long := z + half.z - SKIN
	var mid := (z - SKIN - half.z) * 0.5
	# flat roofs in tiers, as Catalan Gothic has them: nave, aisles, chapels
	t.box(m[0], Vector3(NAVE * 2.0, 18.0, long - 5.0), Vector3(0.0, 9.0, mid + 2.5))
	t.box(tile, Vector3(NAVE * 2.0 - 1.0, 0.3, long - 6.0), Vector3(0.0, 18.1, mid + 2.5))
	for side: float in [-1.0, 1.0]:
		var x := side * (NAVE + 2.8)
		t.box(m[0], Vector3(5.6, 14.0, long - 3.0), Vector3(x, 7.0, mid + 1.5))
		t.box(tile, Vector3(5.0, 0.3, long - 4.0), Vector3(x, 14.1, mid + 1.5))
		var wide := half.x - NAVE - 5.6
		var out := side * (half.x - wide * 0.5 - 0.05)
		t.box(m[2], Vector3(wide, 9.0, long), Vector3(out, 4.5, mid))
		t.box(tile, Vector3(wide - 0.5, 0.3, long - 1.6), Vector3(out, 9.1, mid + 0.5))
		for k in 7:  # buttresses from the chapels up to the nave, needles on top
			var at := -half.z + 5.0 + k * (long - 8.0) / 6.5
			t.box(m[1], Vector3(5.4, 1.0, 0.8), Vector3(side * (NAVE + 2.7), 15.4, at))  # coord-ok
			t.box(m[1], Vector3(0.9, 5.4, 0.9), Vector3(side * (NAVE + 5.6), 12.0, at))  # coord-ok
			_needle(t, m[1], Vector3(side * (NAVE + 5.6), 14.7, at), 0.55, 2.8)
	t.cylinder(m[0], NAVE, NAVE, 16.0, Vector3(0.0, 8.0, -half.z + NAVE), 10)
	t.cylinder(tile, NAVE - 0.4, 0.8, 1.2, Vector3(0.0, 16.6, -half.z + NAVE), 10)
	_chapels(t, half, cache)
	_back(t, half, cache)
	for side: float in [-1.0, 1.0]:  # the two old bell towers over the crossing
		var foot := Vector3(side * (NAVE + 3.4), 12.0, -half.z * 0.36)
		_eight(t, foot, 19.0, 3.0, cache)
	_front(t, half, z, cache)
	_spire(t, Vector3(0.0, 0.0, z - 6.0), cache)


## The chapels' walls down both sides: a window to a bay, piers between them,
## a plinth and a cornice, and a dog for a gargoyle on every pier.
static func _chapels(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var m := _stones(cache)
	var was := t.frame
	var bays := 7
	var long := half.z * 2.0 - 2.4
	for side: float in [-1.0, 1.0]:
		t.frame = was * Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3.ZERO)
		var wall := half.x - 0.05
		t.box(m[1], Vector3(long, 0.9, 0.3), Vector3(0.0, 0.45, wall))
		t.box(m[1], Vector3(long, 0.4, 0.4), Vector3(0.0, 8.5, wall))
		for k in bays + 1:
			var x := (k / float(bays) - 0.5) * (long - 0.8)
			t.box(m[0], Vector3(0.8, 8.4, 0.34), Vector3(x, 4.2, wall))  # coord-ok: sculpted
			_gargoyle(t, Vector3(x, 8.1, wall + 0.1), cache)
			if k < bays:
				var mid := x + (long - 0.8) * 0.5 / bays
				_arch(t, Vector3(mid, 2.6, wall + 0.04), 0.95, 3.0, cache, LEADED)
	t.frame = was


## Behind, on Carrer dels Comtes and Plaça del Rei: the round end of the nave
## with its windows and buttresses, and a window in each aisle and chapel.
static func _back(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var m := _stones(cache)
	var was := t.frame
	t.frame = was * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var aisle := Vector3(side * (NAVE + 2.8), 3.0, half.z - 3.0 + 0.04)
		_arch(t, aisle, 1.2, 6.4, cache, LEADED)
		t.box(m[1], Vector3(5.6, 0.4, 0.4), Vector3(aisle.x, 13.4, aisle.z))  # coord-ok: sculpted
		t.box(m[1], Vector3(5.6, 0.9, 0.3), Vector3(aisle.x, 0.45, aisle.z))  # coord-ok: sculpted
		var wide := half.x - NAVE - 5.6
		var chapel := Vector3(side * (half.x - wide * 0.5 - 0.05), 4.8, half.z + 0.02)
		_arch(t, chapel, 0.8, 1.9, cache, LEADED)
		t.box(m[1], Vector3(wide, 0.4, 0.3), Vector3(chapel.x, 8.5, half.z))
	for y: Vector2 in [Vector2(0.45, 0.9), Vector2(3.0, 0.3), Vector2(15.4, 0.5)]:
		var r := NAVE + 0.16
		t.cylinder(m[1], r, r, y.y, Vector3(0.0, y.x, half.z - NAVE), 10)
	var middle := t.frame
	for k in 5:
		var turn := Basis(Vector3.UP, TAU * (k - 2) / 10.0)
		t.frame = middle * Transform3D(turn, Vector3(0.0, 0.0, half.z - NAVE))
		_arch(t, Vector3(0.0, 4.6, NAVE * cos(PI * 0.1) + 0.04), 1.15, 7.0, cache, LEADED)
	for k in 4:
		var turn := Basis(Vector3.UP, TAU * (k - 1.5) / 10.0)
		t.frame = middle * Transform3D(turn, Vector3(0.0, 0.0, half.z - NAVE))
		t.box(m[0], Vector3(0.9, 14.6, 0.9), Vector3(0.0, 7.3, NAVE - 0.1))  # coord-ok: sculpted
		_needle(t, m[1], Vector3(0.0, 14.6, NAVE - 0.1), 0.6, 3.4)
	t.frame = was


## A dog of stone leaning out, its ears back: this one only drools when it rains.
static func _gargoyle(t: ToyMesh, at: Vector3, cache: Dictionary[String, Material]) -> void:
	var m := _stones(cache)[1]
	var throat := at + Vector3(0.0, 0.16, 0.5)  # coord-ok: sculpted
	var neck := PackedVector3Array([at, throat, at + Vector3(0.0, 0.3, 0.9)])  # coord-ok: sculpted
	t.tube(m, neck, 0.17, 6)
	var head := at + Vector3(0.0, 0.36, 1.0)  # coord-ok: sculpted
	t.ball(m, 0.25, head, Vector3.ONE, 8)
	t.box(m, Vector3(0.2, 0.16, 0.36), head + Vector3(0.0, -0.05, 0.3))  # coord-ok: sculpted
	for x: float in [-0.2, 0.2]:
		var ear := Vector3(0.08, 0.3, 0.18)  # coord-ok: sculpted
		t.box(m, ear, head + Vector3(x, 0.14, -0.14), Basis(Vector3.BACK, -x))


## The front: a wall of ribs in steps up to the middle, three pointed windows,
## the great door under its gable and a needle on every rib.
static func _front(
	t: ToyMesh, half: Vector3, z: float, cache: Dictionary[String, Material]
) -> void:
	var m := _stones(cache)
	var steps: Array[Vector2] = [Vector2(4.6, FRONT), Vector2(10.6, 17.0), Vector2(half.x, 11.6)]
	var from := 0.0
	for s in steps:
		for side: float in [-1.0, 1.0]:
			var wide := s.x - from
			var x := side * (from + wide * 0.5)
			t.box(m[1], Vector3(wide, s.y, 1.2), Vector3(x, s.y * 0.5, z - 0.6))
			t.box(m[0], Vector3(wide, 0.4, 1.7), Vector3(x, s.y, z - 0.5))
			var rib := side * (s.x - 0.5)
			t.box(m[0], Vector3(1.0, s.y + 1.4, 1.5), Vector3(rib, s.y * 0.5 + 0.7, half.z - 0.8))
			_needle(t, m[1], Vector3(rib, s.y + 1.4, half.z - 0.8), 0.7, 5.0)
			for k in 3:
				var row := x + (k - 1) * wide / 3.2
				if k != 1 or from == 0.0:  # a window there
					t.box(m[0], Vector3(0.22, s.y - 1.0, 0.24), Vector3(row, s.y * 0.5, z + 0.1))
				_needle(t, m[1], Vector3(row, s.y + 0.2, z - 0.4), 0.26, 1.9)
		from = s.x
	for x: float in [-7.4, 7.4]:
		_arch(t, Vector3(x, 3.4, z + 0.02), 1.5, 6.6, cache, LEADED)
	for x: float in [-13.6, 13.6]:
		_arch(t, Vector3(x, 2.8, z + 0.02), 1.1, 4.4, cache, LEADED)
	_arch(t, Vector3(0.0, 11.4, z + 0.02), 2.0, 4.6, cache, LEADED)
	# the door: arches one inside the other, a steep gable, steps before it
	var wood := ToyMesh.paint(cache, "_got_door", DOOR, 0.8)
	t.box(wood, Vector3(3.6, 4.4, 0.2), Vector3(0.0, 2.7, z + 0.1))  # coord-ok: sculpted
	for k in 4:
		var wide := 3.4 - 0.45 * k
		_rib(t, m[1 if k % 2 == 0 else 0], Vector3(0.0, 0.5, z + 1.0 - 0.22 * k), wide, 4.2, 0.26)
	for side: float in [-1.0, 1.0]:
		var line := PackedVector3Array(
			[Vector3(side * 4.2, 5.6, z + 0.9), Vector3(0.0, 11.0, z + 0.7)]
		)
		t.tube(m[1], line, 0.26, 6)
	_needle(t, m[1], Vector3(0.0, 10.8, z + 0.7), 0.3, 1.8)
	for k in 3:
		t.box(
			m[1],
			Vector3(9.0 - k * 0.8, 0.18, 1.5 - k * 0.3),
			Vector3(0.0, 0.09 + 0.18 * k, half.z - 0.8)
		)


## The great spire over the first bay: eight sides, a gallery, openwork ribs
## up to the cross.
static func _spire(t: ToyMesh, foot: Vector3, cache: Dictionary[String, Material]) -> void:
	var m := _stones(cache)
	var hole := _hole(cache)
	t.cylinder(m[1], 5.0, 5.0, 9.0, foot + Vector3.UP * 22.5, 8)
	t.cylinder(m[0], 5.5, 5.5, 0.6, foot + Vector3.UP * 27.0, 8)
	t.cylinder(m[1], 3.7, 3.4, 6.4, foot + Vector3.UP * 30.4, 8)
	t.cylinder(m[0], 3.9, 3.9, 0.5, foot + Vector3.UP * 33.6, 8)
	t.cylinder(hole, 2.1, 0.3, 14.0, foot + Vector3.UP * 40.6, 8)
	for k in 8:
		var way := HillFurniture.round_at(TAU * k / 8.0, 1.0)
		_needle(t, m[1], foot + way * 5.0 + Vector3.UP * 27.2, 0.5, 4.4)
		_needle(t, m[1], foot + way * 3.6 + Vector3.UP * 33.6, 0.34, 2.8)
		var rib := PackedVector3Array(
			[foot + way * 3.1 + Vector3.UP * 33.6, foot + way * 0.2 + Vector3.UP * 49.0]
		)
		t.tube(m[1], rib, 0.24, 5)
		var pane := foot + HillFurniture.round_at(TAU * (k + 0.5) / 8.0, 3.35) + Vector3.UP * 30.4
		t.box(hole, Vector3(1.0, 4.2, 0.5), pane, Basis(Vector3.UP, _facing(k)))  # coord-ok
	for ring: Vector2 in [Vector2(2.4, 37.4), Vector2(1.7, 41.0), Vector2(1.0, 44.6)]:
		t.cylinder(m[1], ring.x, ring.x - 0.1, 0.36, foot + Vector3.UP * ring.y, 8)
	t.box(m[1], Vector3(0.26, 2.6, 0.26), foot + Vector3.UP * 50.2)  # coord-ok: sculpted
	t.box(m[1], Vector3(1.4, 0.26, 0.26), foot + Vector3.UP * 50.5)  # coord-ok: sculpted


## The yaw of the flat between spokes `k` and `k + 1` of eight.
static func _facing(k: int) -> float:
	var out := HillFurniture.round_at(TAU * (k + 0.5) / 8.0, 1.0)
	return atan2(out.x, out.z)


## An eight-sided bell tower with tall openings and a flat top.
static func _eight(
	t: ToyMesh, foot: Vector3, high: float, r: float, cache: Dictionary[String, Material]
) -> void:
	var m := _stones(cache)
	t.cylinder(m[0], r, r, high, foot + Vector3.UP * high * 0.5, 8)
	for f: float in [0.55, 1.0]:
		t.cylinder(m[1], r + 0.4, r + 0.4, 0.5, foot + Vector3.UP * high * f, 8)
	for k in 8:
		var out := HillFurniture.round_at(TAU * (k + 0.5) / 8.0, r * 0.93)
		var turn := Basis(Vector3.UP, _facing(k))
		var gap := Vector3(0.9, 5.0, 0.3)  # coord-ok
		t.box(_hole(cache), gap, foot + out + Vector3.UP * high * 0.78, turn)
	t.box(m[2], Vector3(0.2, 3.0, 0.2), foot + Vector3.UP * (high + 1.4))  # coord-ok: sculpted


static func _needle(t: ToyMesh, m: Material, foot: Vector3, r: float, high: float) -> void:
	t.cylinder(m, r, 0.03, high, foot + Vector3.UP * high * 0.5, 4)


## A pointed opening in a wall that faces +z, `half` wide each way: dark, or
## leaded in the colors of `panes`.
static func _arch(
	t: ToyMesh,
	foot: Vector3,
	half: float,
	high: float,
	cache: Dictionary[String, Material],
	panes: Array[Color] = []
) -> void:
	var top := TarracoTown.pointed(half, 9)
	var rows := 1 if panes.is_empty() else maxi(1, roundi(high / PANE))
	for k in 8:
		var a := foot.x + top[k].x
		var b := foot.x + top[k + 1].x
		for row in rows + 1:
			var y0 := foot.y + high * row / rows
			var y1 := foot.y + high * (row + 1) / rows
			var ends := Vector2(y1, y1)
			if row == rows:  # what the arch leaves of the last row
				ends = Vector2(y0 + top[k].y, y0 + top[k + 1].y)
			var mat := _hole(cache)
			if not panes.is_empty():
				var pick := ((k >> 1) * 2 + row * 3 + (k >> 1) * row) % panes.size()
				mat = ToyMesh.paint(cache, "_got_pane%d" % pick, panes[pick], 0.3)
			var pane: Array[Vector3] = [
				Vector3(a, y0, foot.z),
				Vector3(b, y0, foot.z),
				Vector3(b, ends.y, foot.z),
				Vector3(a, ends.x, foot.z)
			]
			t.sheet(mat, pane, Vector3.BACK)
	var m := _stones(cache)[1]
	_rib(t, m, foot + Vector3.BACK * 0.1, half + 0.1, high, 0.16)
	t.box(m, Vector3(half * 2.0 + 0.7, 0.24, 0.34), foot + Vector3(0.0, -0.1, 0.1))  # coord-ok
	for x: float in [-half * 0.34, half * 0.34]:
		var up := high + half * 1.2
		t.box(m, Vector3(0.12, up, 0.12), foot + Vector3(x, up * 0.5, 0.04))


## The molding of a pointed arch and its two sides.
static func _rib(
	t: ToyMesh, m: Material, foot: Vector3, half: float, high: float, r: float
) -> void:
	var line := PackedVector3Array([foot + Vector3(-half, 0.0, 0.0)])
	for p in TarracoTown.pointed(half, 11):
		line.append(foot + Vector3(p.x, high + p.y, 0.0))
	line.append(foot + Vector3(half, 0.0, 0.0))
	t.tube(m, line, r, 5)


# --- the cloister -----------------------------------------------------------


## Four walks round a garden: palms, magnolias and the pond where the geese are.
static func _cloister(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var m := _stones(cache)
	var tile := ToyMesh.paint(cache, "_got_tile", TILE, 0.92)
	var leaf := ToyMesh.paint(cache, "_got_leaf", LEAF, 0.95)
	var high := half.y * 2.0
	var deep := 4.2
	for side: float in [-1.0, 1.0]:
		var long := Vector3(half.x * 2.0, high, deep - SILL)
		t.box(m[0], long, Vector3(0.0, high * 0.5, side * (half.z - (deep + SILL) * 0.5)))
		t.box(
			tile,
			Vector3(long.x - 0.4, 0.3, deep - 0.4),
			Vector3(0.0, high, side * (half.z - deep * 0.5))
		)
		var short := Vector3(deep, high, half.z * 2.0 - deep * 2.0)
		t.box(m[0], short, Vector3(side * (half.x - deep * 0.5), high * 0.5, 0.0))
		t.box(
			tile,
			Vector3(deep - 0.4, 0.3, short.z),
			Vector3(side * (half.x - deep * 0.5), high, 0.0)
		)
	var bays := int(half.x * 2.0 / 3.4)
	for k in bays:  # tall windows on Carrer del Bisbe
		var x := (k + 0.5) * half.x * 2.0 / bays - half.x
		_arch(t, Vector3(x, 1.8, half.z - SILL + 0.02), 0.9, 1.8, cache)
	t.box(
		leaf, Vector3(half.x * 2.0 - deep * 2.0, 0.4, half.z * 2.0 - deep * 2.0), Vector3.UP * 0.2
	)
	t.cylinder(m[1], 2.4, 2.4, 0.9, Vector3(-3.0, 0.5, 0.0), 14)  # coord-ok: sculpted
	t.cylinder(ToyMesh.paint(cache, "_got_water", WATER, 0.1), 2.1, 2.1, 0.1, POND, 14)
	for at: Vector3 in PALMS:
		t.cylinder(m[2], 0.24, 0.18, 7.4, at + Vector3.UP * 3.7, 6)
		for k in 9:
			var way := HillFurniture.round_at(TAU * k / 9.0, 1.0)
			var frond := PackedVector3Array(
				[
					at + Vector3.UP * 7.3,
					at + way * 1.4 + Vector3.UP * 8.0,
					at + way * 2.8 + Vector3.UP * 6.9
				]
			)
			t.tube(leaf, frond, 0.2, 4)


# --- the Roman gate ---------------------------------------------------------


## A round tower of the Roman gate: great blocks below, small stones and a
## medieval window above.
static func _tower(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var m := _stones(cache)
	var high := half.y * 2.0
	var r := minf(half.x, half.z)
	t.cylinder(m[2], r - 0.05, r - 0.1, high * 0.42, Vector3.UP * high * 0.21, 14)
	t.cylinder(m[0], r - 0.3, r - 0.35, high * 0.58, Vector3.UP * high * 0.71, 14)
	t.cylinder(m[1], r - 0.05, r - 0.05, 0.4, Vector3.UP * high, 14)
	var rng := RandomNumberGenerator.new()
	rng.seed = 15
	for k in 46:  # blocks that weathered another shade
		var turn := rng.randf() * TAU
		var out := HillFurniture.round_at(turn, r - 0.2)
		var y := (rng.randi() % 9 + 0.5) * high * 0.42 / 9.0
		var size := Vector3(rng.randf_range(0.8, 1.4), high * 0.42 / 9.0 - 0.08, 0.24)
		t.box(
			m[rng.randi() % 2], size, out + Vector3.UP * y, Basis(Vector3.UP, atan2(out.x, out.z))
		)
	for k in 4:
		var out := HillFurniture.round_at(TAU * k / 4.0, r - 0.36)
		var turn := Basis(Vector3.UP, atan2(out.x, out.z))
		t.box(_hole(cache), Vector3(0.9, 1.9, 0.2), out + Vector3.UP * high * 0.76, turn)  # coord-ok


# --- the temple -------------------------------------------------------------


## A column of the Roman temple: fluted, taller than the houses' first floors,
## a leafy capital and a piece of the beam it carried.
static func _column(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var m := _whole(cache)
	var high := half.y * 2.0
	var r := half.x
	t.cylinder(m[2], r, r, 0.3, Vector3.UP * 0.15, 14)
	t.cylinder(m[1], r - 0.02, r - 0.1, 0.26, Vector3.UP * 0.43, 14)
	t.cylinder(m[2], r - 0.16, r - 0.22, high - 2.4, Vector3.UP * (high * 0.5 - 0.64), 12)
	for k in 12:  # the ridges between the flutes
		var way := HillFurniture.round_at(TAU * k / 12.0, 1.0)
		var line := PackedVector3Array(
			[way * (r - 0.14) + Vector3.UP * 0.56, way * (r - 0.2) + Vector3.UP * (high - 1.84)]
		)
		t.tube(m[0], line, 0.055, 4)
	t.cylinder(m[1], r - 0.2, r, 1.0, Vector3.UP * (high - 1.34), 10)
	for k in 8:
		var way := HillFurniture.round_at(TAU * k / 8.0, 1.0)
		t.ball(m[0], 0.17, way * (r - 0.12) + Vector3.UP * (high - 1.36 + 0.3 * (k % 2)))
	t.box(m[1], Vector3(r * 2.0, 0.24, r * 2.0), Vector3.UP * (high - 0.72))
	t.box(m[2], Vector3(r * 2.0 - 0.14, 0.6, r * 2.0 - 0.14), Vector3.UP * (high - 0.3))


# --- the bridge -------------------------------------------------------------


## The bridge over Carrer del Bisbe: a flat arch full of tracery, a covered
## walk of slim pointed windows, a parapet of needles. Along x.
static func _bridge(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var m := _stones(cache)
	var long := half.x * 2.0
	var high := half.y * 2.0
	var deep := half.z * 2.0 - 0.3
	t.box(m[1], Vector3(long, 0.5, deep), Vector3(0.0, 1.0, 0.0))  # coord-ok: sculpted
	t.box(m[0], Vector3(long, 0.4, half.z * 2.0), Vector3(0.0, 1.34, 0.0))  # coord-ok: sculpted
	t.box(m[0], Vector3(long, 0.34, half.z * 2.0), Vector3(0.0, high - 0.9, 0.0))
	t.box(m[2], Vector3(long, 0.2, deep), Vector3(0.0, high - 0.66, 0.0))
	t.box(_hole(cache), Vector3(long, high - 2.4, deep - 0.9), Vector3(0.0, high * 0.5 + 0.3, 0.0))
	for side: float in [-1.0, 1.0]:
		var z := side * (half.z - 0.2)
		var line := PackedVector3Array()
		for k in 13:  # the arch under it
			var f := k / 6.0 - 1.0
			line.append(Vector3(f * half.x, 0.92 * (1.0 - f * f), z * 0.9))
		t.tube(m[1], line, 0.14, 5)
		var bays := maxi(3, int(long / 1.1))
		for k in bays + 1:
			var x := k * long / bays - half.x
			var post := clampf(x, -half.x + 0.1, half.x - 0.1)
			t.box(m[1], Vector3(0.18, high - 2.2, 0.24), Vector3(post, high * 0.5 + 0.3, z))
			_needle(t, m[1], Vector3(post, high - 0.75, z), 0.16, 0.72)
			if k < bays:
				var mid := Vector3(x + long / bays * 0.5, high - 1.75, z)
				_rib(t, m[1], mid, long / bays * 0.4, 0.0, 0.07)
