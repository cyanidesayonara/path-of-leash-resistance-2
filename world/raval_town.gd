class_name RavalTown
extends RefCounted
## The Raval's three buildings that are nothing but themselves
## (docs/specs/raval.md): the white museum over the skaters' square, the old
## hospital round its courtyard, and the little church in the fields that a
## city grew round. Our own versions, modelled with their feet on the frame's
## floor.

const MUSEUM := "rav_museu"
const HOSPITAL := "rav_hosp_"
const CHURCH := "rav_sant_pau_camp"
const FLATS := "rav_hosp_flats"
const WALLS := 0.55  # share of the parcel's height its walls surely fill
const WHITE := Color("#f4f3ee")
const SEAM := Color("#cfd2d1")
const GLASS := Color("#7f9aa3")
const DEEP := Color("#4d626b")
const STONE := Color("#b9a27c")
const PALE := Color("#cdb991")
const DARK := Color("#8f7b5b")
const SHADE := Color("#2c2620")
const TILE := Color("#a8623f")
const WALK := Color("#6f5f49")  # the arcade's back wall, in the shade
const SASH := Color("#5d4a38")
const WOOD := Color("#5c4030")
const PANEL := 2.0  # m, the museum's square panels
const VOUSSOIR := Vector3(0.24, 0.34, 0.12)  # m
const DOORWAY := Vector2(1.5, 2.3)  # m, and a window by it under an arch
const LIGHT := Vector2(1.1, 1.3)
const ARCH := 4.0  # m from pier to pier in the courtyard


static func is_part(id: String) -> bool:
	return id == MUSEUM or id == CHURCH or (id.begins_with(HOSPITAL) and id != FLATS)


static func mesh(s: Solid, cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * s.half.y)
	if s.id == MUSEUM:
		_museum(t, s.half, cache)
	elif s.id == CHURCH:
		_church(t, s.half, cache)
	else:
		_hospital(t, s, cache)
	return t.mesh()


# --- the white museum -------------------------------------------------------


## White panels round a long wall of glass with a ramp climbing behind it, a
## round white tower standing in front of nothing, and one wall that curls.
static func _museum(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var white := ToyMesh.paint(cache, "_rav_white", WHITE, 0.55)
	var seam := ToyMesh.paint(cache, "_rav_seam", SEAM, 0.7)
	var glass := ToyMesh.paint(cache, "_rav_glass", GLASS, 0.12, 0.25)
	var dark := ToyMesh.paint(cache, "_rav_deep", DEEP, 0.3, 0.1)
	var h := half.y * 2.0
	var front := half.z - 0.45
	t.box(
		white,
		Vector3(half.x * 2.0 - 0.2, h * 0.86, half.z * 2.0 - 1.6),
		Vector3(0.0, h * 0.43, -0.7)
	)
	# the glass, from the entrance to the tower
	var from := -half.x * 0.42
	var to := half.x * 0.5
	var wide := to - from
	var mid := (from + to) * 0.5
	t.box(dark, Vector3(wide, h * 0.74, 0.1), Vector3(mid, h * 0.42, front - 0.32))
	t.box(glass, Vector3(wide, h * 0.74, 0.06), Vector3(mid, h * 0.42, front - 0.2))
	# the ramp behind it, three flights
	for k in 3:
		var a := Vector3(from + 1.0, h * (0.1 + 0.2 * k), front - 0.12)
		var b := Vector3(to - 1.0, h * (0.1 + 0.2 * k) + h * 0.17, front - 0.12)
		if k % 2 == 1:
			var y := a.y
			a.y = b.y
			b.y = y
		_bar(t, white, a, b, 0.34, 0.1)
	var posts := int(wide / PANEL)
	for k in posts + 1:
		var x := from + wide * k / posts
		t.box(white, Vector3(0.09, h * 0.74, 0.16), Vector3(x, h * 0.42, front - 0.06))
	for y: float in [0.05, 0.27, 0.5, 0.79]:
		t.box(white, Vector3(wide, 0.14, 0.2), Vector3(mid, h * y, front - 0.04))
	# panels either side, cut by their seams
	for part: Vector2 in [Vector2(-half.x + 0.1, from), Vector2(to, half.x - 0.1)]:
		var w := part.y - part.x
		var x := (part.x + part.y) * 0.5
		t.box(white, Vector3(w, h * 0.92, 0.7), Vector3(x, h * 0.46, front - 0.05))
		for k in range(1, int(w / PANEL)):
			var at := Vector3(part.x + PANEL * k, h * 0.46, front + 0.31)
			t.box(seam, Vector3(0.035, h * 0.92, 0.02), at)
		for k in range(1, int(h * 0.92 / PANEL)):
			t.box(seam, Vector3(w, 0.035, 0.02), Vector3(x, PANEL * k, front + 0.31))
	# windows punched in the west end, one square and one long
	var square := Vector3(4.0, 4.0, 0.05)  # coord-ok: a size
	var long := Vector3(9.0, 1.2, 0.05)  # coord-ok: a size
	t.box(dark, square, Vector3(-half.x * 0.72, h * 0.62, front + 0.32))
	t.box(dark, long, Vector3(half.x * 0.75, h * 0.3, front + 0.32))
	# the round tower and the wall that curls over the door
	t.cylinder(white, 3.6, 3.6, h * 0.98, Vector3(from - 4.2, h * 0.49, front - 3.4), 28)
	t.box(dark, Vector3(5.0, 2.8, 0.1), Vector3(from + 3.2, 1.4, front + 0.02))  # coord-ok: a size
	t.box(white, Vector3(7.0, 0.3, 0.8), Vector3(from + 3.2, 3.0, front))  # coord-ok: a size
	var curl := PackedVector2Array()
	for k in 13:
		var a := PI * k / 12.0
		curl.append(Vector2(to - 5.0 - cos(a) * 5.0, front - 1.0 - sin(a) * 4.2))
	t.curtain(white, curl, Vector2(to - 5.0, front - 1.0), h * 0.84, h)
	t.box(
		white,
		Vector3(half.x * 0.9, h * 0.1, half.z),
		Vector3(-half.x * 0.3, h * 0.9, -half.z * 0.3)
	)


## A beam from `a` to `b`, both on one plane of the front.
static func _bar(
	t: ToyMesh, mat: Material, a: Vector3, b: Vector3, tall: float, deep: float
) -> void:
	var d := b - a
	var tilt := Basis(Vector3.BACK, atan2(d.y, d.x))
	t.box(mat, Vector3(d.length(), tall, deep), (a + b) * 0.5, tilt)


# --- the old hospital -------------------------------------------------------


## Gothic wards: bare ashlar with small high windows to the street, and to the
## courtyard an arcade of low round arches under a tiled roof.
static func _hospital(t: ToyMesh, s: Solid, cache: Dictionary[String, Material]) -> void:
	var stone := ToyMesh.stone(cache, "_rav_stone", STONE)
	var pale := ToyMesh.paint(cache, "_rav_pale", PALE, 0.95)
	var tile := ToyMesh.paint(cache, "_rav_tile", TILE, 0.92)
	var half := s.half
	var h := half.y * 2.0
	var wall := h * 0.72
	t.box(stone, Vector3(half.x * 2.0 - 0.3, wall, half.z * 2.0 - 0.3), Vector3.UP * wall * 0.5)
	t.box(pale, Vector3(half.x * 2.0 - 0.06, 0.24, half.z * 2.0 - 0.06), Vector3.UP * (wall - 0.1))
	# a roof along the longer way, its ridge in the middle
	var long_x := half.x >= half.z
	var along := half.x if long_x else half.z
	var across := half.z if long_x else half.x
	var turned := Basis.IDENTITY if long_x else Basis(Vector3.UP, PI * 0.5)
	var rise := minf(across * 0.42, h - wall)
	var pitch := atan2(rise, across)
	for side: float in [-1.0, 1.0]:
		var size := Vector3(along * 2.0 - 0.1, 0.16, Vector2(across, rise).length())
		var at := turned * Vector3(0.0, 0.0, side * across * 0.5) + Vector3.UP * (wall + rise * 0.5)
		t.box(tile, size, at, turned * Basis(Vector3.RIGHT, side * pitch))
	for end: float in [-1.0, 1.0]:
		var c := turned * Vector3(end * (along - 0.3), 0.0, 0.0)
		_gable(t, stone, c + Vector3.UP * wall, turned, across - 0.2, rise)
	var inside := _court_side(s.id)
	for face: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]:
		var out := absf(half.dot(face))
		var wide := (half.x if absf(face.z) > 0.5 else half.z) * 2.0
		if face == inside:
			_arcade(t, face, out, wide, wall, cache)
		else:
			_street_side(t, face, out, wide, wall, cache)


## Which way a ward's courtyard lies.
static func _court_side(id: String) -> Vector3:
	match id.trim_prefix(HOSPITAL):
		"w":
			return Vector3.RIGHT
		"e":
			return Vector3.LEFT
		"nw", "ne":
			return Vector3.BACK
	return Vector3.FORWARD


static func _gable(
	t: ToyMesh, mat: Material, at: Vector3, turned: Basis, w: float, h: float
) -> void:
	var steps := 6
	for k in steps:
		var share := 1.0 - (k + 0.5) / steps
		var y := h * (k + 0.5) / steps
		var size := Vector3(0.4, h / steps, w * 2.0 * share)
		t.box(mat, size, at + Vector3.UP * y, turned)


static func _facing(face: Vector3) -> Basis:
	return Basis(Vector3.UP, atan2(face.x, face.z))


## Arches drawn on the wall: a dark walk behind, a pier between each two.
static func _arcade(
	t: ToyMesh,
	face: Vector3,
	out: float,
	wide: float,
	wall: float,
	cache: Dictionary[String, Material]
) -> void:
	var pale := ToyMesh.paint(cache, "_rav_pale", PALE, 0.95)
	var dark := ToyMesh.paint(cache, "_rav_dark", DARK, 0.95)
	var walk := ToyMesh.paint(cache, "_rav_walk", WALK, 1.0)
	var turn := _facing(face)
	var was := t.frame
	var n := maxi(1, int(wide / ARCH))
	var bay := wide / n
	var r := bay * 0.36
	for k in n:
		var x := -wide * 0.5 + bay * (k + 0.5)
		var mid := turn * Vector3(x, 0.0, out - 0.13)
		t.box(walk, Vector3(r * 2.0, 2.2, 0.06), mid + Vector3.UP * 1.1, turn)
		var round_top := turn * Basis(Vector3.RIGHT, PI * 0.5)
		t.cylinder(walk, r, r, 0.06, mid + Vector3.UP * 2.2, 20, round_top)
		for i in 9:
			var a := PI * i / 8.0
			var stone_at := (
				turn * Vector3(x + cos(a) * (r + 0.12), 2.2 + sin(a) * (r + 0.12), out - 0.08)
			)
			t.box(pale, VOUSSOIR, stone_at, turn * Basis(Vector3.BACK, a - PI * 0.5))
		# what opens on the walk, and a window over it with its sill
		t.frame.basis = was.basis * turn
		if k % 2 == 0:
			Openings.door(t, Vector3(x, 0.02, out - 0.14), DOORWAY, cache, false, WOOD)
		else:
			Openings.window(t, Vector3(x, 0.9, out - 0.14), LIGHT, cache, false, SASH)
		var sill := Vector3(x, wall * 0.78 - 0.75, out - 0.16)
		Openings.window(t, sill, Vector2(0.9, 1.5), cache, false, SASH)
		t.frame = was
		var up := turn * Vector3(x, wall * 0.78, out - 0.12)
		t.box(pale, Vector3(1.2, 0.14, 0.12), up + Vector3.DOWN * 0.82, turn)  # coord-ok: a size
	for k in n + 1:
		var x := clampf(-wide * 0.5 + bay * k, -wide * 0.5 + 0.3, wide * 0.5 - 0.3)
		t.box(dark, Vector3(0.5, wall, 0.14), turn * Vector3(x, wall * 0.5, out - 0.09), turn)


static func _street_side(
	t: ToyMesh,
	face: Vector3,
	out: float,
	wide: float,
	wall: float,
	cache: Dictionary[String, Material]
) -> void:
	var pale := ToyMesh.paint(cache, "_rav_pale", PALE, 0.95)
	var turn := _facing(face)
	var was := t.frame
	var n := maxi(1, int(wide / 5.0))
	for k in n:
		var x := -wide * 0.5 + wide * (k + 0.5) / n
		var at := turn * Vector3(x, wall * 0.66, out - 0.13)
		t.box(pale, Vector3(1.3, 2.3, 0.05), at, turn)  # coord-ok: a size
		t.frame.basis = was.basis * turn
		var sill := Vector3(x, wall * 0.66 - 0.9, out - 0.14)
		Openings.window(t, sill, Vector2(0.8, 1.8), cache, false, SASH)
		t.frame = was
	t.box(pale, Vector3(wide - 0.3, 0.5, 0.12), turn * Vector3(0.0, 0.25, out - 0.09), turn)


# --- Sant Pau del Camp ------------------------------------------------------


## Small, square and a thousand years old: a nave, two low arms, an eight-sided
## lantern on the crossing, and a round door between two borrowed columns.
static func _church(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var stone := ToyMesh.stone(cache, "_rav_stone", STONE)
	var pale := ToyMesh.paint(cache, "_rav_pale", PALE, 0.95)
	var dark := ToyMesh.paint(cache, "_rav_dark", DARK, 0.95)
	var shade := ToyMesh.paint(cache, "_rav_shade", SHADE, 1.0)
	var tile := ToyMesh.paint(cache, "_rav_tile", TILE, 0.92)
	var wood := ToyMesh.paint(cache, "_rav_wood", WOOD, 0.85)
	var h := half.y * 2.0
	var x := half.x - 0.1
	var was := t.frame
	t.box(stone, Vector3(x * 2.0, h * 0.62, half.z * 2.0 - 0.2), Vector3.UP * h * 0.31)
	t.box(stone, Vector3(7.0, h * 0.84, half.z * 2.0 - 0.2), Vector3.UP * h * 0.42)
	t.box(tile, Vector3(7.4, 0.16, half.z * 2.0 - 0.1), Vector3.UP * h * 0.85)
	t.box(tile, Vector3(x * 2.0 + 0.1, 0.14, half.z * 2.0 - 0.1), Vector3.UP * h * 0.625)
	t.cylinder(stone, 2.5, 2.5, h * 0.24, Vector3(0.0, h * 0.95, -1.5), 8)
	t.cylinder(tile, 2.8, 0.3, h * 0.16, Vector3(0.0, h * 1.13, -1.5), 8)
	# the door on the street to the south: columns, a lintel, three rings
	var z := half.z - 0.08
	t.box(wood, Vector3(1.9, 2.5, 0.08), Vector3(0.0, 1.25, z))  # coord-ok: a size
	t.cylinder(shade, 1.0, 1.0, 0.08, Vector3(0.0, 2.5, z), 20, Basis(Vector3.RIGHT, PI * 0.5))
	for ring in 3:
		var r := 1.15 + 0.24 * ring
		for k in 13:
			var a := PI * k / 12.0
			var at := Vector3(cos(a) * r, 2.5 + sin(a) * r, z + 0.02 + 0.015 * ring)
			t.box(
				pale if ring % 2 == 0 else dark,
				Vector3(0.3, 0.2, 0.1),  # coord-ok: a size
				at,
				Basis(Vector3.BACK, a - PI * 0.5)
			)
	for side: float in [-1.0, 1.0]:
		t.cylinder(pale, 0.14, 0.12, 2.3, Vector3(side * 1.25, 1.15, z - 0.02), 10)
		t.box(dark, Vector3(0.42, 0.3, 0.2), Vector3(side * 1.25, 2.42, z))  # coord-ok: a size
	# little blind arches under the eaves, and an eye over the door
	for k in 9:
		var at := Vector3(-3.0 + 0.75 * k, h * 0.76, z)
		t.box(dark, Vector3(0.44, 0.5, 0.06), at)  # coord-ok: a size
	t.cylinder(shade, 0.5, 0.5, 0.06, Vector3(0.0, h * 0.6, z), 16, Basis(Vector3.RIGHT, PI * 0.5))
	for k in 3:
		var along := -half.z * 0.6 + half.z * 0.6 * k
		for side: float in [-1.0, 1.0]:
			t.frame.basis = was.basis * Basis(Vector3.UP, side * PI * 0.5)
			var sill := Vector3(-side * along, h * 0.28, x)
			t.box(pale, Vector3(1.1, 2.5, 0.06), sill + Vector3.UP * 0.95)  # coord-ok: a size
			Openings.window(t, sill, Vector2(0.56, 1.5), cache, true, SASH)
	# strips of wall standing out, and a row of blind arches between them
	for side: float in [-1.0, 1.0]:
		t.frame.basis = was.basis * Basis(Vector3.UP, side * PI * 0.5)
		for k in 4:
			var along := (k - 1.5) * half.z * 0.6
			t.box(pale, Vector3(0.5, h * 0.6, 0.14), Vector3(along, h * 0.3, x))
		for k in int(half.z * 2.4):
			var along := -half.z + 0.4 + k * (half.z * 2.0 - 0.8) / int(half.z * 2.4)
			t.box(dark, Vector3(0.44, 0.5, 0.06), Vector3(along, h * 0.56, x))  # coord-ok: a size
	t.frame = was
