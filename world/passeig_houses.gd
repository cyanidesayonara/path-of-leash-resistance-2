class_name PasseigHouses
extends RefCounted
## The famous houses of the Passeig de Gràcia (docs/specs/eixample.md): the
## house of bones under its dragon and, against it, the chocolate maker's
## stepped gable. Modelled facing +z, their parcel's street front; the walls
## keep to the parcel's box, the balconies and the roof come out of it. The
## stone quarry over the way is world/pedrera.gd.

const PART := "pg_"
const WALLS := 0.8  # share of the parcel's height its walls surely fill
const BATLLO := "pg_batllo"
const AMATLLER := "pg_amatller"
const FRONT := 0.55  # m
const STONE := Color("#c9b391")
const BONE := Color("#ded0b2")
const GLASS := Color("#34454f")
const GLOW := Color("#7d5a38")
const SHUTTER := Color("#6f8f7c")
const IVORY := Color("#e9e0c8")
const IRON := Color("#2d2c2b")
const BROWN := Color("#7a3d31")
const GREY_STONE := Color("#a59880")
const PANES: Array[Color] = [Color("#4f7f9a"), Color("#b98a4a"), Color("#5f8f6c")]
const CERAMIC: Array[Color] = [Color("#3f7f7a"), Color("#d08a3a"), Color("#3e62a0")]
## Casa Batlló, up from the pavement: where the arches end, the great
## windows, the stone, the tiled wall and the tip of the cross.
const ARCHES := 3.9  # m
const NOBLE := 7.4
const BONES_END := 10.9
const EAVES := 18.6
const WAVE := 0.14  # m, the swell of the tiled wall
## Its roof, across the front from -1 to 1: the eave and the ridge.
const ACROSS: Array[float] = [-1.0, -0.72, -0.5, -0.25, 0.05, 0.3, 0.5, 0.7, 0.88, 1.0]
const EAVE: Array[float] = [18.4, 19.0, 20.0, 21.4, 22.0, 21.4, 20.6, 20.0, 19.3, 18.9]
const RIDGE: Array[float] = [18.9, 20.2, 21.4, 24.2, 25.4, 24.8, 22.3, 22.0, 20.6, 19.5]


static func is_house(id: String) -> bool:
	return id.begins_with(PART)


## Its street front, by the end of its id: `_e` looks east, `_w` west.
static func turned(id: String) -> Basis:
	return Basis(Vector3.UP, PI * 0.5 * (1.0 if id.ends_with("_e") else -1.0))


static func mesh(s: Solid, cache: Dictionary[String, Material]) -> ArrayMesh:
	var t := ToyMesh.new()
	t.frame = Transform3D(turned(s.id), Vector3.DOWN * s.half.y)
	var half := Vector3(s.half.z, s.half.y, s.half.x)
	if s.id.begins_with("pg_pedrera"):
		Pedrera.add(t, half, cache)
		return t.mesh()
	# room in front for what stands out at body height, inside the collider
	half.z -= FRONT * 0.5
	t.frame *= Transform3D(Basis.IDENTITY, Vector3.FORWARD * FRONT * 0.5)
	if s.id.begins_with(BATLLO):
		_batllo(t, half, cache)
	else:
		# and at its corner, but hard against the house of bones
		t.frame *= Transform3D(Basis.IDENTITY, Vector3.RIGHT * FRONT * 0.5)
		_amatller(t, half - Vector3.RIGHT * FRONT * 0.5, cache)
	return t.mesh()


# --- the house of bones -----------------------------------------------------


static func _batllo(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var stone := ToyMesh.paint(cache, "pg_stone", STONE, 0.9)
	var tiles := BrokenTiles.paint(cache, "batllo")
	var z := half.z
	var body := Vector3(half.x * 2.0, EAVES, half.z * 2.0 - 0.3)
	t.box(stone, body, Vector3(0.0, EAVES * 0.5, -0.15))
	_tiled_wall(t, half, tiles)
	_dragon(t, half, cache)
	_bones(t, half, cache)
	var bone := ToyMesh.paint(cache, "pg_bone", BONE, 0.85)
	var glass := ToyMesh.paint(cache, "pg_glass", GLASS, 0.18)
	var shutter := ToyMesh.paint(cache, "pg_shutter", SHUTTER, 0.8)
	for row in 3:
		var y := BONES_END + 1.35 + row * 2.62
		for col in 4:
			var x: float = half.x * [-0.74, -0.26, 0.26, 0.74][col]
			var tall := 1.7 - row * 0.08
			_window(t, Vector3(x, y, z), Vector2(1.0, tall), [bone, glass, shutter])
			if row == 2 and col in [1, 2]:
				continue
			_mask(t, Vector3(x, y - tall * 0.5 - 0.12, z + 0.12), 0.86, cache)
	# the lily under the ridge, the smallest balcony of them all
	var lily := PackedVector2Array(
		[Vector2(0.0, -0.75), Vector2(0.3, -0.5), Vector2(0.42, 0.0), Vector2(0.62, 0.42)]
	)
	t.lathe(bone, lily, Vector3(0.0, 19.6, z + 0.2), 12)
	t.ball(glass, 0.42, Vector3(0.0, 20.3, z), Vector3(1.0, 1.5, 0.3), 10)  # coord-ok: a size
	_tower(t, Vector3(half.x * -0.42, 0.0, z - 0.75), cache)


## The wall that shimmers: broken tiles over a swell, a disc here and there.
static func _tiled_wall(t: ToyMesh, half: Vector3, tiles: Material) -> void:
	var cols := 29
	var points := PackedVector3Array()
	var pick := PackedInt32Array()
	var levels: Array[float] = []
	for k in 13:
		levels.append(lerpf(BONES_END - 1.2, EAVES - 0.4, k / 12.0))
	for r in levels.size() + 3:
		for c in cols:
			var u := 2.0 * c / (cols - 1) - 1.0
			var top := _dragon_at(u).x
			var y := (
				levels[r]
				if r < levels.size()
				else lerpf(EAVES - 0.4, top, (r - levels.size() + 1) / 3.0)
			)
			var out := 0.1 + WAVE * (sin(u * 7.0 + y * 0.7) * 0.5 + sin(y * 1.9 - u * 3.0) * 0.5)
			points.append(Vector3(u * half.x, y, half.z + out))
			if r > 0 and c > 0:
				pick.append(0)
	t.skin(points, cols, [tiles], pick)


## The eave (x) and the ridge (y) `u` across the front.
static func _dragon_at(u: float) -> Vector2:
	for k in ACROSS.size() - 1:
		if u <= ACROSS[k + 1]:
			var f := smoothstep(ACROSS[k], ACROSS[k + 1], u)
			return Vector2(lerpf(EAVE[k], EAVE[k + 1], f), lerpf(RIDGE[k], RIDGE[k + 1], f))
	return Vector2(EAVE[-1], RIDGE[-1])


## The dragon's back: scales from rose to sea blue, a spine of glazed balls.
static func _dragon(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var mats: Array[Material] = [
		BrokenTiles.paint(cache, "scales_pink"), BrokenTiles.paint(cache, "scales")
	]
	var cols := 37
	var points := PackedVector3Array()
	var pick := PackedInt32Array()
	# over the front, up to the ridge and down behind
	for r in 13:
		var a := lerpf(-0.12, 1.0, r / 12.0) * PI
		for c in cols:
			var u := 2.0 * c / (cols - 1) - 1.0
			var at := _dragon_at(u)
			var y := at.x + (at.y - at.x) * maxf(sin(a), -0.25)
			points.append(Vector3(u * half.x, y, half.z - 2.0 + 2.45 * cos(a)))
			if r > 0 and c > 0:
				pick.append(0 if u < -0.5 else 1)
	t.skin(points, cols, mats, pick)
	# what stands behind the ridge, so the gable is no stage flat
	var back := BrokenTiles.paint(cache, "scales")
	t.box(back, Vector3(half.x * 1.96, 1.2, half.z * 2.0 - 3.6), Vector3(0.0, EAVES + 0.4, -1.8))
	for k in 30:
		var u := lerpf(-0.98, 0.98, k / 29.0)
		var hue := 1 if u > 0.45 else (0 if u > -0.35 else 2)
		var glaze := ToyMesh.paint(cache, "pg_glaze%d" % hue, CERAMIC[hue], 0.25)
		var up := _dragon_at(u).y
		t.ball(glaze, 0.27, Vector3(u * half.x, up + 0.08, half.z - 2.0), Vector3.ONE, 7)
		if k % 2 == 0:
			var lip := Vector3(u * half.x, _dragon_at(u).x - 0.1, half.z + 0.38)
			t.ball(glaze, 0.17, lip, Vector3(1.5, 0.8, 0.8), 6)  # coord-ok: a size


## Sandstone like something grown: five arches on the pavement, the wide
## yawning windows over them with bones for columns, an oriel at either end.
static func _bones(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var stone := ToyMesh.paint(cache, "pg_stone", STONE, 0.9)
	var bone := ToyMesh.paint(cache, "pg_bone", BONE, 0.85)
	var glass := ToyMesh.paint(cache, "pg_glass", GLASS, 0.18)
	var glow := ToyMesh.paint(cache, "pg_glow", GLOW, 0.25)
	var z := half.z
	var w := half.x
	for k in 5:
		var x: float = w * [-0.74, -0.33, 0.0, 0.33, 0.74][k]
		var wide := w * (0.17 if k in [0, 4] else 0.12)
		_mouth(t, Vector3(x, ARCHES * 0.4, z), Vector2(wide, ARCHES * 0.54), 0.2, [stone, glass])
	for k in 6:
		var x: float = w * [-0.94, -0.52, -0.17, 0.17, 0.52, 0.94][k]
		_leg(t, Vector3(x, 0.0, z + 0.1), ARCHES, stone)
	# the brow over the arches and the lips over the great window
	_lip(t, half, ARCHES + 0.1, 0.24, 0.5, stone)
	for k in 5:
		var x: float = w * [-0.72, -0.31, 0.0, 0.31, 0.72][k]
		var wide := w * (0.2 if k in [0, 4] else 0.165)
		var at := Vector3(x, (ARCHES + NOBLE) * 0.5 + 0.1, z + 0.1)
		_mouth(t, at, Vector2(wide, 1.42), 0.17, [stone, glow])
		for pane in 5:  # leaded roundels along the top
			var a := lerpf(0.55, 2.6, pane / 4.0)
			var hue := ToyMesh.paint(cache, "pg_pane%d" % (pane % 3), PANES[pane % 3], 0.2)
			var spot := Vector3(cos(a) * wide * 0.68, sin(a) * 1.0, 0.07)
			t.ball(hue, 0.2, at + spot, Vector3(1.0, 1.0, 0.25), 8)  # coord-ok: a size
		t.ball(glass, 1.0, at + Vector3.DOWN * 0.55, Vector3(wide * 0.86, 0.6, 0.12), 10)
	for k in 8:
		var x: float = w * [-0.79, -0.65, -0.46, -0.15, 0.15, 0.46, 0.65, 0.79][k]
		_bone(t, Vector3(x, ARCHES + 0.45, z + 0.42), NOBLE - ARCHES - 0.6, bone)
	_lip(t, half, NOBLE + 0.15, 0.3, 0.62, stone)
	for side: float in [-1.0, 1.0]:
		var at := Vector3(w * 0.74 * side, (NOBLE + BONES_END) * 0.5 - 0.05, z + 0.1)
		_mouth(t, at, Vector2(w * 0.18, 1.35), 0.24, [stone, glow])
		_bone(t, at + Vector3(0.0, -1.15, 0.34), 2.3, bone)  # coord-ok: a size
		var brow := PackedVector3Array()
		for k in 9:
			var a := PI * k / 8.0
			brow.append(at + Vector3(cos(a) * w * 0.26, 0.5 + sin(a) * 1.25, 0.12))
		t.tube(stone, brow, 0.22, 7)
	# the first floor's marble balusters, between the two oriels
	var marble := ToyMesh.paint(cache, "pg_ivory", IVORY, 0.6)
	for k in 15:
		var x := lerpf(-0.44, 0.44, k / 14.0) * w
		t.cylinder(marble, 0.07, 0.05, 0.6, Vector3(x, NOBLE + 0.72, z + 0.5), 6)
	t.box(marble, Vector3(w * 0.94, 0.1, 0.24), Vector3(0.0, NOBLE + 1.06, z + 0.5))


## An opening with a round stone lip: a dark pane under a swollen rim.
static func _mouth(
	t: ToyMesh, at: Vector3, r: Vector2, thick: float, mats: Array[Material]
) -> void:
	t.ball(mats[1], 1.0, at, Vector3(r.x, r.y, 0.06), 18)
	var rim := PackedVector3Array()
	for k in 17:
		var a := TAU * k / 16.0
		rim.append(at + Vector3(cos(a) * r.x, sin(a) * r.y, 0.06))
	t.tube(mats[0], rim, thick, 7)


## A ledge right along the front that dips and swells.
static func _lip(
	t: ToyMesh, half: Vector3, y: float, thick: float, out: float, stone: Material
) -> void:
	var line := PackedVector3Array()
	for k in 25:
		var u := lerpf(-1.0, 1.0, k / 24.0)
		var dip := cos(u * PI * 3.0) * 0.16
		line.append(
			Vector3(u * (half.x - 0.2), y + dip, half.z + out * (0.55 + 0.45 * cos(u * 1.5)))
		)
	t.tube(stone, line, thick, 8)
	t.box(stone, Vector3(half.x * 1.96, thick * 1.7, out), Vector3(0.0, y, half.z + out * 0.4))


## A shin: slim, knuckled at both ends, a flower where it is thinnest.
static func _bone(t: ToyMesh, foot: Vector3, tall: float, bone: Material) -> void:
	var shape := PackedVector2Array(
		[
			Vector2(0.17, 0.0),
			Vector2(0.15, 0.09 * tall),
			Vector2(0.07, 0.26 * tall),
			Vector2(0.11, 0.48 * tall),
			Vector2(0.07, 0.7 * tall),
			Vector2(0.13, 0.9 * tall),
			Vector2(0.18, tall)
		]
	)
	t.lathe(bone, shape, foot, 8)


## An elephant's foot of a pillar, on the pavement.
static func _leg(t: ToyMesh, foot: Vector3, tall: float, stone: Material) -> void:
	var shape := PackedVector2Array(
		[
			Vector2(0.4, 0.0),
			Vector2(0.26, tall * 0.3),
			Vector2(0.24, tall * 0.7),
			Vector2(0.5, tall)
		]
	)
	t.lathe(stone, shape, foot, 9)


## A frame, two panes and the shutters folded open beside them.
static func _window(t: ToyMesh, at: Vector3, size: Vector2, mats: Array[Material]) -> void:
	t.box(mats[0], Vector3(size.x + 0.34, size.y + 0.34, 0.5), at)
	t.box(mats[1], Vector3(size.x, size.y, 0.1), at + Vector3.BACK * 0.24)
	t.box(mats[0], Vector3(0.07, size.y, 0.1), at + Vector3.BACK * 0.27)
	for side: float in [-1.0, 1.0]:
		var leaf := Vector3(side * size.x * 0.4, 0.0, 0.3)
		t.box(mats[2], Vector3(size.x * 0.26, size.y, 0.08), at + leaf)


## A balcony like a mask: a swollen brow with two dark eyes looking out.
static func _mask(t: ToyMesh, at: Vector3, r: float, cache: Dictionary[String, Material]) -> void:
	var ivory := ToyMesh.paint(cache, "pg_ivory", IVORY, 0.6)
	var dark := ToyMesh.paint(cache, "pg_eye", IRON, 0.7)
	var shape := PackedVector2Array(
		[
			Vector2(0.0, -0.42),
			Vector2(0.4, -0.36),
			Vector2(0.72, -0.16),
			Vector2(0.98, 0.12),
			Vector2(1.0, 0.34),
			Vector2(0.86, 0.5),
			Vector2(0.7, 0.44)
		]
	)
	t.lathe(ivory, shape, at, 14, Basis.from_scale(Vector3(r, r, r * 0.72)))
	for side: float in [-1.0, 1.0]:
		var eye := at + Vector3(side * r * 0.42, r * 0.2, r * 0.6)
		var part := Vector3(0.3, 0.17, 0.1)  # coord-ok: a size
		var tilt := Basis(Vector3.UP, side * 0.45) * Basis.from_scale(part * r)
		t.lathe(dark, _egg(), eye, 10, tilt)


static func _egg() -> PackedVector2Array:
	var arc := PackedVector2Array()
	for k in 7:
		var a := PI * k / 6.0 - PI * 0.5
		arc.append(Vector2(cos(a), sin(a)))
	return arc


## The round tower off to one side, its onion of a lid and the fat cross.
static func _tower(t: ToyMesh, at: Vector3, cache: Dictionary[String, Material]) -> void:
	var tiles := BrokenTiles.paint(cache, "batllo")
	var white := BrokenTiles.paint(cache, "white")
	var foot := at + Vector3.UP * (EAVES - 1.0)
	t.cylinder(tiles, 1.0, 0.86, 6.0, foot + Vector3.UP * 3.0, 16)
	var bulb := PackedVector2Array(
		[
			Vector2(0.86, 0.0),
			Vector2(1.32, 0.35),
			Vector2(1.36, 0.75),
			Vector2(1.0, 1.35),
			Vector2(0.5, 2.0),
			Vector2(0.3, 2.9),
			Vector2(0.16, 3.6)
		]
	)
	var top := foot + Vector3.UP * 6.0
	t.lathe(white, bulb, top, 10)
	var heart := top + Vector3.UP * 4.2
	t.ball(white, 0.34, heart, Vector3.ONE, 8)
	for arm: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.UP, Vector3.BACK, Vector3.FORWARD]:
		t.ball(white, 0.27, heart + arm * 0.42, Vector3.ONE + arm.abs() * 0.5, 7)


# --- the chocolate maker's house --------------------------------------------


static func _amatller(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var wall := BrokenTiles.paint(cache, "sgraffito")
	var stone := ToyMesh.paint(cache, "pg_grey", GREY_STONE, 0.92)
	var glass := ToyMesh.paint(cache, "pg_glass", GLASS, 0.18)
	var iron := ToyMesh.paint(cache, "pg_iron", IRON, 0.5, 0.4)
	var shutter := ToyMesh.paint(cache, "pg_shutter", SHUTTER, 0.8)
	var top := 14.6
	var w := half.x
	var z := half.z
	t.box(wall, Vector3(w * 2.0, top, z * 2.0), Vector3.UP * top * 0.5)
	t.box(stone, Vector3(w * 2.0, 4.0, 0.36), Vector3(0.0, 2.0, z + 0.1))
	t.box(stone, Vector3(w * 2.0, 0.3, 0.7), Vector3(0.0, 4.05, z + 0.2))
	_gable(t, half, top, cache)
	# two pointed doors, the shop's six arches on barley-sugar columns, a door
	for k in 9:
		var door := k in [0, 1, 8]
		var x: float = w * [-0.84, -0.54, -0.26, -0.11, 0.04, 0.19, 0.34, 0.49, 0.8][k]
		var size := Vector2(1.5 if door else 0.8, 2.9 if door else 1.9)
		_ogee(t, Vector3(x, 0.3 if door else 1.0, z + 0.28), size, [stone, glass])
		if not door:
			t.cylinder(stone, 0.1, 0.08, 1.7, Vector3(x + w * 0.075, 1.9, z + 0.4), 7)
	# the long balcony, its three doors, and an oriel window at each end
	for k in 5:
		var x: float = w * [-0.76, -0.4, 0.0, 0.4, 0.76][k]
		var side := k in [0, 4]
		var size := Vector2(1.5 if side else 1.1, 2.2 if side else 2.6)
		_ogee(t, Vector3(x, 4.4, z + 0.12), size, [stone, glass if side else shutter])
		_ogee(t, Vector3(x, 8.3, z + 0.12), Vector2(1.1, 1.9), [stone, glass])
		if k in [0, 4]:
			_railing(t, Vector3(x, 8.2, z), 1.0, iron)
	_railing(t, Vector3(0.0, 4.25, z), w * 0.56, iron)
	for k in 6:
		var x := w * lerpf(-0.64, 0.64, k / 5.0)
		_ogee(t, Vector3(x, 11.7, z + 0.08), Vector2(0.86, 1.6), [stone, glass])
	# its other street, round the corner
	t.frame *= Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO)
	t.box(stone, Vector3(z * 2.0, 4.0, 0.3), Vector3(0.0, 2.0, w + 0.08))
	for k in 5:
		var x := z * lerpf(-0.76, 0.76, k / 4.0)
		_ogee(t, Vector3(x, 0.9, w + 0.22), Vector2(1.2, 2.2), [stone, glass])
		for floor_up in 3:
			var y: float = [4.9, 8.3, 11.7][floor_up]
			_ogee(t, Vector3(x, y, w + 0.1), Vector2(1.0, 1.8), [stone, shutter])
		if k % 2 == 1:
			_railing(t, Vector3(x, 4.8, w), 1.0, iron)


## Steps of blue and cream tiles with a red edge, up to one block at the top.
static func _gable(
	t: ToyMesh, half: Vector3, foot: float, cache: Dictionary[String, Material]
) -> void:
	var wall := BrokenTiles.paint(cache, "sgraffito")
	var tiles := BrokenTiles.paint(cache, "amatller")
	var brown := ToyMesh.paint(cache, "pg_brown", BROWN, 0.7)
	var cap := ToyMesh.paint(cache, "pg_grey", GREY_STONE, 0.92)
	var stone := ToyMesh.paint(cache, "pg_grey", GREY_STONE, 0.92)
	var glass := ToyMesh.paint(cache, "pg_glass", GLASS, 0.18)
	var steps := 8
	var rise := 1.0
	var z := half.z - 0.45
	for k in steps:
		var y := foot + (k + 0.5) * rise
		var wide := half.x * lerpf(0.98, 0.13, k / float(steps - 1))
		t.box(tiles, Vector3(wide * 2.0, rise, 0.9), Vector3(0.0, y, z))
		var next := half.x * lerpf(0.98, 0.13, minf(k + 1.0, steps - 1.0) / (steps - 1))
		for side: float in [-1.0, 1.0]:
			var out := (wide + next) * 0.5 * side
			t.box(cap, Vector3(wide - next + 0.3, 0.16, 1.1), Vector3(out, y + rise * 0.5, z))
		if k == steps - 1:
			t.box(cap, Vector3(wide * 2.0 + 0.3, 0.2, 1.1), Vector3(0.0, y + rise * 0.5, z))
			continue
		var inner := maxf(next - half.x * 0.06, 0.0)
		if inner > 0.8:
			t.box(brown, Vector3(inner * 2.0 + 0.3, rise + 0.02, 0.1), Vector3(0.0, y, z + 0.47))
			t.box(wall, Vector3(inner * 2.0, rise + 0.03, 0.1), Vector3(0.0, y, z + 0.5))
			_diamonds(t, Vector3(0.0, y, z + 0.55), inner - 0.35, k % 2 == 0, brown)
	for side: float in [-1.0, 0.0, 1.0]:
		_ogee(t, Vector3(side * 0.95, foot + 1.3, z + 0.62), Vector2(0.72, 1.3), [stone, glass])
	# the roof behind it
	var tall := steps * rise * 0.8
	var ridge := foot + tall
	for side: float in [-1.0, 1.0]:
		var slope := Vector2(half.x * 0.95, tall)
		var rot := Basis(Vector3.BACK, -side * slope.angle())
		var size := Vector3(slope.length(), 0.25, half.z * 2.0 - 1.0)
		var mid := Vector3(side * half.x * 0.47, (foot + ridge) * 0.5 - 0.1, -0.5)
		t.box(BrokenTiles.paint(cache, "roof"), size, mid, rot)


static func _diamonds(
	t: ToyMesh, at: Vector3, reach: float, shifted: bool, paint: Material
) -> void:
	var tilt := Basis(Vector3.BACK, PI * 0.25)
	var x := -reach + (0.4 if shifted else 0.0)
	while x <= reach:
		if absf(x) > 1.7 or at.y > 17.2:
			t.box(paint, Vector3(0.2, 0.2, 0.05), at + Vector3.RIGHT * x, tilt)  # coord-ok: a size
		x += 0.8


## A window or door whose head comes up to a point, in a stone frame.
static func _ogee(t: ToyMesh, foot: Vector3, size: Vector2, mats: Array[Material]) -> void:
	for pane: Vector2 in [Vector2(1.0, 0.82), Vector2(0.68, 0.96), Vector2(0.3, 1.04)]:
		var tall := size.y * pane.y
		t.box(mats[1], Vector3(size.x * pane.x, tall, 0.08), foot + Vector3(0.0, tall * 0.5, 0.02))
	var line := PackedVector3Array()
	var h := size.x * 0.5
	for p: Vector2 in [
		Vector2(-h, 0.0),
		Vector2(-h, size.y * 0.8),
		Vector2(-h * 0.6, size.y * 0.97),
		Vector2(-h * 0.2, size.y * 1.02),
		Vector2(0.0, size.y * 1.16),
		Vector2(h * 0.2, size.y * 1.02),
		Vector2(h * 0.6, size.y * 0.97),
		Vector2(h, size.y * 0.8),
		Vector2(h, 0.0)
	]:
		line.append(foot + Vector3(p.x, p.y, 0.06))
	t.tube(mats[0], line, 0.12, 4)
	var part := Vector3(0.0, -0.05, 0.06)  # coord-ok: a size
	t.box(mats[0], Vector3(size.x + 0.4, 0.16, 0.24), foot + part)
	t.box(mats[0], Vector3(0.07, size.y, 0.08), foot + Vector3(0.0, size.y * 0.5, 0.06))


## Black iron: a floor, a rail and close-set bars, swelling at the foot.
static func _railing(t: ToyMesh, foot: Vector3, reach: float, iron: Material) -> void:
	t.box(iron, Vector3(reach * 2.0, 0.12, 0.9), foot + Vector3(0.0, 0.0, 0.45))  # coord-ok: a size
	t.box(iron, Vector3(reach * 2.0, 0.07, 0.07), foot + Vector3(0.0, 1.0, 0.86))  # coord-ok: a size
	var bars := maxi(5, roundi(reach * 2.0 / 0.28))
	for k in bars:
		var x := lerpf(-reach, reach, k / float(bars - 1)) * 0.99
		t.box(iron, Vector3(0.04, 1.0, 0.04), foot + Vector3(x, 0.5, 0.86))  # coord-ok: a size
	for side: float in [-1.0, 1.0]:
		var part := Vector3(0.05, 0.05, 0.86)  # coord-ok: a size
		t.box(iron, part, foot + Vector3(side * reach, 1.0, 0.45))
