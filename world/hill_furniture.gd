class_name HillFurniture
extends RefCounted
## Santa Coloma's own things (docs/specs/santa-coloma.md): the walls that hold
## its terraces, the Fondo market's stalls, barber poles, the glazed clock
## tower and the domino tables with four at each. Like CoastFurniture: a
## solid's one mesh stays inside its collider.

const TILE := Vector3(0.1, 0.022, 0.055)  # m, a domino lying down
const KINDS: Array[String] = [
	"retaining_wall", "spice_stall", "barber_pole", "clock_tower", "domino_table"
]
const STONE := Color("#b09a7c")
const COPING := Color("#cbbda2")
const WOOD := Color("#7d5b3c")
const PALE_WOOD := Color("#b58d60")
const STEEL := Color("#5d676b")
const GLASS := Color("#7fa9a8")
const WHITE := Color("#ece6d8")
const INK := Color("#26282c")
const RED := Color("#b8392e")
const BLUE := Color("#2f5f8a")
const SAFFRON := Color("#e0a52e")
const PAPRIKA := Color("#b5482c")
const MINT := Color("#5f8f62")
const CLOTH := Color("#d8cbb0")
const LOAF := Color("#c18a4a")
const SKIN: Array[Color] = [Color("#d9a883"), Color("#b98560"), Color("#e2b896"), Color("#8f6345")]
const SHIRTS: Array[Color] = [
	Color("#5a7a8c"), Color("#c9b68c"), Color("#7c8a5c"), Color("#a86a58")
]
const AWNINGS: Dictionary[String, Color] = {
	"spices": Color("#c98a2c"),
	"bakery": Color("#a8584a"),
	"fruit": Color("#5f8558"),
	"tea": Color("#4a7a86")
}
const COURSE := 0.55  # m of wall between its joints
const TABLE_TOP := 0.74  # m over the ground
const TABLE_HALF := 0.46  # m
const SEAT_OUT := 0.8  # m from the table's middle, a player sits
const SHOULDER := 0.92  # m over the ground, sat down
const HEAD_AT := 1.14  # m


## The one mesh for `s`, in its node's frame; null for another's kind.
static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if not s.kind.id in KINDS:
		return null
	var key := "hill %s %s %.2f %.2f" % [s.kind.id, s.variant, s.half.x, s.half.y]
	if not meshes.has(key):
		var t := ToyMesh.new()
		match s.kind.id:
			"retaining_wall":
				_wall(t, s.half, cache)
			"spice_stall":
				_stall(t, s, cache)
			"barber_pole":
				_barber(t, s.half, cache)
			"clock_tower":
				_clock(t, s.half, cache)
			"domino_table":
				_table(t, s.half, cache)
		meshes[key] = t.mesh()
	return meshes[key]


## A way round a circle in the ground plane.
static func round_at(a: float, r: float, y := 0.0) -> Vector3:
	return Vector3(sin(a) * r, y, cos(a) * r)


## Stone in courses under a coping, its top a parapet for the terrace above.
static func _wall(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var stone := ToyMesh.paint(cache, "_hill_stone", STONE, 0.93)
	var joint := ToyMesh.paint(cache, "_hill_joint", STONE.darkened(0.16), 0.95)
	var coping := ToyMesh.paint(cache, "_hill_coping", COPING, 0.85)
	var tall := half.y * 2.0
	var cap := 0.14
	# a little proud of the terrace's own edge, or its paving shows through
	var body := Vector3(half.x * 2.0, tall - cap, half.z * 2.0 + 0.03)
	t.box(stone, body, Vector3.DOWN * cap * 0.5)
	for k in floori((tall - cap) / COURSE):
		var y := COURSE * (k + 1) - half.y
		t.box(joint, Vector3(body.x, 0.04, body.z + 0.025), Vector3.UP * y)
	t.box(
		coping, Vector3(half.x * 2.0, cap, half.z * 2.0 + 0.11), Vector3.UP * (half.y - cap * 0.5)
	)


## A market stall: a cloth-skirted counter heaped with what it sells, under a
## striped awning on four posts.
static func _stall(t: ToyMesh, s: Solid, cache: Dictionary[String, Material]) -> void:
	var half := s.half
	var sells := s.variant if AWNINGS.has(s.variant) else "spices"
	var wood := ToyMesh.paint(cache, "_hill_wood", WOOD, 0.85)
	var cloth := ToyMesh.paint(cache, "_hill_cloth", CLOTH, 0.95)
	var pale := ToyMesh.paint(cache, "_hill_white", WHITE, 0.9)
	var shade := ToyMesh.paint(cache, "_hill_awning_%s" % sells, AWNINGS[sells], 0.9)
	var top := 0.92 - half.y
	t.box(cloth, Vector3(half.x * 1.9, 0.86, half.z * 1.7), Vector3.UP * (0.43 - half.y))
	t.box(wood, Vector3(half.x * 1.98, 0.07, half.z * 1.86), Vector3.UP * (top - 0.035))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var post := Vector3(x * (half.x - 0.05), -0.12, z * (half.z - 0.05))
			t.box(wood, Vector3(0.07, half.y * 2.0 - 0.24, 0.07), post)
	var gores := 9
	var wide := half.x * 2.0 / gores
	for k in gores:
		var x := (k + 0.5) * wide - half.x
		var mat := shade if k % 2 == 0 else pale
		for z: float in [-1.0, 1.0]:
			var ridge := half.y - 0.03
			var eave := half.y - 0.42
			var slope := Basis(Vector3.RIGHT, z * atan2(ridge - eave, half.z))
			var span := Vector2(ridge - eave, half.z).length() - 0.03
			var at := Vector3(x, (ridge + eave) * 0.5, z * half.z * 0.5)
			t.box(mat, Vector3(wide, 0.03, span), at, slope)
			var drop := Vector3(x, eave - 0.09, z * (half.z - 0.02))
			t.box(mat, Vector3(wide * 0.96, 0.2, 0.025), drop)
	_goods(t, sells, half, top, cache)


static func _goods(
	t: ToyMesh, sells: String, half: Vector3, top: float, cache: Dictionary[String, Material]
) -> void:
	var colors: Array[Color] = [SAFFRON, PAPRIKA, MINT, LOAF]
	var paints: Array[Material] = []
	for k in colors.size():
		paints.append(ToyMesh.paint(cache, "_hill_goods_%d" % k, colors[k], 0.9))
	var sack := ToyMesh.paint(cache, "_hill_sack", CLOTH.darkened(0.18), 0.95)
	var across := 5
	for k in across:
		for row: float in [-0.42, 0.42]:
			var x := ((k + 0.5) / across * 2.0 - 1.0) * (half.x - 0.2)
			var at := Vector3(x, top, row * half.z)
			var mat := paints[(k + (2 if row > 0.0 else 0)) % 3]
			match sells:
				"spices":
					t.cylinder(sack, 0.17, 0.2, 0.16, at + Vector3.UP * 0.08, 9)
					t.cylinder(mat, 0.18, 0.01, 0.22, at + Vector3.UP * 0.27, 9)
				"tea":
					for j in 3:
						var tin := at + Vector3(0.13 * (j - 1), 0.13, 0.05 * (j % 2))
						t.cylinder(paints[(k + j) % 4], 0.06, 0.06, 0.26, tin, 8)
				"bakery":
					for j in 3:
						var loaf := at + Vector3(0.0, 0.14 if j == 2 else 0.05, 0.13 * (j % 2))
						t.ball(paints[3], 0.12, loaf, Vector3(1.5, 0.62, 0.8), 8)  # coord-ok
				_:
					for j in 6:
						var way := round_at(TAU * j / 5.0, 0.13 if j < 5 else 0.0)
						way.y = 0.07 if j < 5 else 0.17
						t.ball(mat, 0.085, at + way, Vector3.ONE, 7)


## A barber's pole on its foot: white glass, red and blue wound round it.
static func _barber(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var steel := ToyMesh.paint(cache, "_hill_steel", STEEL, 0.4, 0.5)
	var white := ToyMesh.paint(cache, "_hill_glass_white", WHITE, 0.25)
	var r := half.x
	var low := 0.75 - half.y
	var high := half.y - 0.2
	t.cylinder(steel, r, r * 0.8, 0.12, Vector3.UP * (0.06 - half.y), 12)
	t.cylinder(steel, r * 0.5, r * 0.5, 0.7, Vector3.UP * (0.4 - half.y), 10)
	t.cylinder(white, r * 0.82, r * 0.82, high - low, Vector3.UP * (low + high) * 0.5, 14)
	for y: float in [low, high]:
		t.cylinder(steel, r, r, 0.08, Vector3.UP * y, 14)
	t.ball(steel, r * 0.8, Vector3.UP * (half.y - r * 0.8), Vector3.ONE, 10)
	var inks: Array[Color] = [RED, BLUE]
	for k in inks.size():
		var ink := ToyMesh.paint(cache, "_hill_pole_%d" % k, inks[k], 0.3)
		var line := PackedVector3Array()
		for j in 37:
			var f := j / 36.0
			line.append(round_at(TAU * (f * 3.0 + k * 0.5), r * 0.84, lerpf(low, high, f)))
		t.tube(ink, line, r * 0.16, 5)


## The square's clock tower: a stone foot, a steel frame glazed on four sides,
## a face each way.
static func _clock(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var stone := ToyMesh.paint(cache, "_hill_coping", COPING, 0.85)
	var steel := ToyMesh.paint(cache, "_hill_steel", STEEL, 0.4, 0.5)
	var glass := ToyMesh.paint(cache, "_hill_glass", GLASS, 0.12, 0.3)
	var white := ToyMesh.paint(cache, "_hill_glass_white", WHITE, 0.25)
	var ink := ToyMesh.paint(cache, "_hill_ink", INK, 0.6)
	var foot := 1.1
	var head := half.x * 2.0
	t.box(stone, Vector3(half.x * 2.0, foot, half.z * 2.0), Vector3.UP * (foot * 0.5 - half.y))
	var tall := half.y * 2.0 - foot - head - 0.3
	var shaft := foot + tall * 0.5 - half.y
	t.box(glass, Vector3(half.x * 1.36, tall, half.z * 1.36), Vector3.UP * shaft)
	for x: float in [-0.7, 0.7]:
		for z: float in [-0.7, 0.7]:
			t.box(steel, Vector3(0.14, tall, 0.14), Vector3(x * half.x, shaft, z * half.z))
	var floors := 4
	for k in floors + 1:
		var y := foot - half.y + tall * k / floors
		t.box(steel, Vector3(half.x * 1.5, 0.1, half.z * 1.5), Vector3.UP * y)
	var top := half.y - 0.3 - head * 0.5
	t.box(stone, Vector3(half.x * 1.9, head, half.z * 1.9), Vector3.UP * top)
	t.box(steel, Vector3(half.x * 2.0, 0.3, half.z * 2.0), Vector3.UP * (half.y - 0.15))
	for k in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * k)
		var out := turn * Vector3.BACK
		var face := Vector3.UP * top + out * (half.z * 0.95 + 0.01)
		t.cylinder(white, half.x * 0.78, half.x * 0.78, 0.05, face, 24, _facing(out))
		for h in 12:
			var way := turn * Basis(Vector3.BACK, TAU * h / 12.0)
			var at := face + way * Vector3.UP * half.x * 0.66 + out * 0.03
			t.box(ink, Vector3(0.05, 0.13, 0.02), at, way)  # coord-ok: a size
		for hand: Vector2 in [Vector2(-1.05, 0.42), Vector2(1.05, 0.6)]:  # ten past ten
			var way := turn * Basis(Vector3.BACK, -hand.x)
			var reach := hand.y * half.x
			var at := face + way * Vector3.UP * reach * 0.5 + out * 0.035
			t.box(ink, Vector3(0.07, reach, 0.02), at, way)


## Turned so a cylinder's round end faces `out`.
static func _facing(out: Vector3) -> Basis:
	var side := Vector3.UP.cross(out)
	return Basis(side, out, side.cross(out))


## A square table of dominoes and the four old hands round it, sat on stools.
## The one at -z holds up the winning tile (view/domino_view.gd).
static func _table(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var wood := ToyMesh.paint(cache, "_hill_pale_wood", PALE_WOOD, 0.8)
	var dark := ToyMesh.paint(cache, "_hill_wood", WOOD, 0.85)
	var ivory := ToyMesh.paint(cache, "_hill_white", WHITE, 0.9)
	var trousers := ToyMesh.paint(cache, "_hill_ink", INK, 0.6)
	var low := -half.y
	var top := Vector3.UP * (low + TABLE_TOP)
	t.box(wood, Vector3(TABLE_HALF * 2.0, 0.06, TABLE_HALF * 2.0), top + Vector3.DOWN * 0.03)
	t.box(dark, Vector3(0.12, TABLE_TOP - 0.06, 0.12), Vector3.UP * (low + TABLE_TOP * 0.46))
	t.box(dark, Vector3(0.6, 0.05, 0.6), Vector3.UP * (low + 0.03))  # coord-ok: a size
	# the chain of tiles, bending once
	for k in 9:
		var at := top + Vector3((mini(k, 5) - 3) * 0.11, 0.012, maxi(k - 5, 0) * 0.11 - 0.1)
		t.box(ivory, TILE, at, Basis(Vector3.UP, 0.0 if k < 6 else PI * 0.5))
	for k in 4:
		var a := PI * 0.5 * k
		var turn := Basis(Vector3.UP, a)  # the player at +z when k is 0
		var skin := ToyMesh.paint(cache, "_hill_skin_%d" % k, SKIN[k], 0.8)
		var shirt := ToyMesh.paint(cache, "_hill_shirt_%d" % k, SHIRTS[k], 0.9)
		var seat := Vector3(0.0, low, SEAT_OUT)
		t.cylinder(dark, 0.17, 0.17, 0.44, turn * (seat + Vector3.UP * 0.22), 10)
		var chest := seat + Vector3.UP * 0.72
		t.ball(shirt, 0.25, turn * chest, Vector3(0.95, 1.15, 0.8), 12)  # coord-ok
		for side: float in [-1.0, 1.0]:
			var hip := seat + Vector3(side * 0.1, 0.5, -0.06)
			var knee := hip + Vector3.FORWARD * 0.26
			var heel := knee + Vector3.DOWN * 0.44
			var leg := PackedVector3Array([turn * hip, turn * knee, turn * heel])
			t.tube(trousers, leg, 0.075, 7)
			if k == 2 and side > 0.0:
				continue  # his other hand is up in the air
			var shoulder := seat + Vector3(side * 0.2, SHOULDER, -0.02)
			var hand := Vector3(side * 0.13, low + TABLE_TOP + 0.05, TABLE_HALF - 0.08)
			var elbow := (shoulder + hand) * 0.5 + Vector3(side * 0.07, -0.07, 0.0)
			var arm := PackedVector3Array([turn * shoulder, turn * elbow, turn * hand])
			t.tube(shirt, arm, 0.055, 7)
			t.ball(skin, 0.06, turn * hand, Vector3.ONE, 7)
		var head := seat + Vector3(0.0, HEAD_AT, -0.05)
		t.ball(skin, 0.145, turn * head, Vector3.ONE, 12)
		if k % 2 == 0:  # a flat cap, or what hair is left
			var cap := head + Vector3(0.0, 0.07, -0.02)  # coord-ok: from the seat
			t.ball(trousers, 0.155, turn * cap, Vector3(1.0, 0.5, 1.1), 11)  # coord-ok
		else:
			t.ball(ivory, 0.15, turn * (head + Vector3(0.0, 0.02, 0.04)), Vector3.ONE, 11)  # coord-ok
