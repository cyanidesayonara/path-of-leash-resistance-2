class_name GegantFigure
extends Node3D
## El Gegant himself: a festival king of varnished papier-mache over a robe
## with room for a carrier in it, feet at the origin, front at -z. GegantView
## walks him in the Festa, GegantBossView in the fight and GegantBody in a
## film. He bends at the belt and at the neck, and nowhere else.

const PAPIER := preload("res://view/shaders/papier.gdshader")
const BROCADE := preload("res://view/shaders/brocade.gdshader")
const BLUE := Color("#27497d")
const RED := Color("#a92c2a")
const SKIN := Color("#ecc4a0")
const BLUSH := Color("#dd8468")
const LIPS := Color("#b9483f")
const HAIR := Color("#4b2a1a")
const WINE := Color("#8d2f63")
const LEAF := Color("#2f7a56")
const CHESTNUT := Color("#7a3a1c")
const GOLD := Color("#e5b13c")
const ERMINE := Color("#f6f1e6")
const DARK := Color("#1b1614")
const WAIST := 2.1  # m, his belt
const NECK := 3.05  # m
const NOSE := Vector3(0.0, 3.45, -0.42)
## A bow puts his nose where a dog's is: down on his robe, bent double, and
## his head up to see who it is.
const BOW_BEND := 1.9  # rad
const BOW_NOD := -1.45  # rad
const BOW_SINK := 0.6  # of the robe's height
const FOLDS := 13.0  # in the robe
const ROUND := 156  # sides of the robe
const TALL := 26
## Rings: [z, y, half width, half depth].
const ROBE: Array[Vector2] = [
	Vector2(0.06, 0.98),
	Vector2(0.5, 0.92),
	Vector2(1.0, 0.8),
	Vector2(1.6, 0.6),
	Vector2(2.13, 0.46)
]
const CHEST: Array[Vector4] = [
	Vector4(0.0, 1.98, 0.002, 0.002),
	Vector4(0.0, 1.985, 0.2, 0.13),
	Vector4(0.0, 2.0, 0.3, 0.2),
	Vector4(0.0, 2.05, 0.47, 0.35),
	Vector4(-0.01, 2.2, 0.48, 0.36),
	Vector4(-0.03, 2.45, 0.53, 0.39),
	Vector4(-0.01, 2.8, 0.58, 0.35),
	Vector4(0.02, 3.0, 0.42, 0.27),
	Vector4(0.02, 3.12, 0.16, 0.15),
]
const STOLE: Array[Vector4] = [
	Vector4(0.02, 2.72, 0.6, 0.38),
	Vector4(0.02, 2.7, 0.68, 0.45),
	Vector4(0.02, 2.78, 0.69, 0.45),
	Vector4(0.02, 2.95, 0.55, 0.36),
	Vector4(0.02, 3.08, 0.33, 0.27),
	Vector4(0.02, 3.14, 0.2, 0.2),
]
const FACE: Array[Vector4] = [
	Vector4(0.02, 3.0, 0.14, 0.14),
	Vector4(0.02, 3.12, 0.16, 0.17),
	Vector4(-0.03, 3.19, 0.21, 0.23),
	Vector4(-0.03, 3.33, 0.285, 0.29),
	Vector4(-0.01, 3.5, 0.325, 0.325),
	Vector4(0.0, 3.66, 0.32, 0.32),
	Vector4(0.0, 3.8, 0.22, 0.23),
	Vector4(0.0, 3.84, 0.01, 0.01),
]
const LOCKS: Array[Vector4] = [
	Vector4(0.2, 2.98, 0.02, 0.02),
	Vector4(0.2, 3.0, 0.34, 0.15),
	Vector4(0.16, 3.08, 0.41, 0.23),
	Vector4(0.13, 3.25, 0.385, 0.25),
	Vector4(0.1, 3.5, 0.375, 0.285),
	Vector4(0.05, 3.7, 0.35, 0.315),
	Vector4(0.0, 3.85, 0.24, 0.24),
	Vector4(0.0, 3.89, 0.01, 0.01),
]
const BEARD: Array[Vector4] = [
	Vector4(-0.25, 2.9, 0.01, 0.01),
	Vector4(-0.24, 2.94, 0.075, 0.06),
	Vector4(-0.21, 3.05, 0.155, 0.115),
	Vector4(-0.17, 3.17, 0.22, 0.16),
	Vector4(-0.13, 3.27, 0.262, 0.185),
	Vector4(-0.09, 3.36, 0.283, 0.17),
	Vector4(-0.06, 3.42, 0.27, 0.12),
	Vector4(-0.05, 3.44, 0.2, 0.06),
]
const SLEEVE: Array[Vector4] = [
	Vector4(0.0, 2.95, 0.03, 0.03),
	Vector4(0.0, 2.9, 0.16, 0.17),
	Vector4(-0.01, 2.76, 0.2, 0.21),
	Vector4(-0.05, 2.58, 0.155, 0.165),
	Vector4(-0.14, 2.42, 0.125, 0.125),
	Vector4(-0.28, 2.33, 0.125, 0.125),
	Vector4(-0.42, 2.3, 0.155, 0.155),
	Vector4(-0.45, 2.3, 0.1, 0.1),
]
const WHISKER: Array[Vector4] = [
	Vector4(0.0, 0.0, 0.002, 0.002),
	Vector4(0.01, 0.0, 0.03, 0.026),
	Vector4(0.07, -0.022, 0.036, 0.032),
	Vector4(0.14, -0.035, 0.03, 0.026),
	Vector4(0.195, -0.015, 0.02, 0.018),
	Vector4(0.215, 0.025, 0.011, 0.011),
	Vector4(0.2, 0.05, 0.002, 0.002),
]
const BROW: Array[Vector4] = [
	Vector4(-0.082, -0.012, 0.002, 0.002),
	Vector4(-0.075, -0.01, 0.016, 0.016),
	Vector4(-0.03, 0.006, 0.02, 0.019),
	Vector4(0.03, 0.02, 0.018, 0.017),
	Vector4(0.085, 0.008, 0.012, 0.011),
	Vector4(0.115, -0.014, 0.002, 0.002),
]

## Hers, La Geganta's: long hair, no beard, and flowers for a sceptre.
var queen := false
var _hair_color := HAIR
var _skirt: MeshInstance3D
var _waist := Node3D.new()
var _head := Node3D.new()
var _robe_mat: ShaderMaterial
var _papier := ShaderMaterial.new()
var _gold: StandardMaterial3D
var _velvet: ShaderMaterial


func _init(p_queen := false) -> void:
	queen = p_queen
	_hair_color = CHESTNUT if queen else HAIR
	_papier.shader = PAPIER
	_gold = SkinMesh.flat(GOLD, 0.3)
	_gold.metallic = 0.55
	_robe_mat = _cloth(LEAF if queen else BLUE)
	_robe_mat.set_shader_parameter("hem", 0.3)
	_robe_mat.set_shader_parameter("window", true)
	_velvet = _cloth(WINE if queen else RED)
	_velvet.set_shader_parameter("across", 10.0)
	_velvet.set_shader_parameter("rows", 5.0)
	_velvet.set_shader_parameter("trim", 0.05)
	add_child(_waist)
	_waist.add_child(_head)
	_robe()
	# built standing, then hung from the belt
	_trunk()
	for side: float in [-1.0, 1.0]:
		_arm(side)
	if queen:
		_bouquet()
	else:
		_sceptre()
	_face()
	_crown()
	for part in _waist.get_children():
		var worn: Node3D = part
		if worn != _head:
			worn.position.y -= WAIST
	Carved.weld(_waist)
	Carved.weld(_head)
	fold(0.0, 0.0)


## Bends him: `down` 0 to 1, how far his robe has sunk under him, `bend` at
## the belt and `nod` at the neck (rad, forward).
func fold(down: float, bend: float, nod := 0.0) -> void:
	var wide := 1.0 + 0.14 * down
	_skirt.scale = Vector3(wide, 1.0 - BOW_SINK * down, wide)
	_waist.position.y = WAIST * (1.0 - BOW_SINK * down)
	_waist.rotation.x = -bend
	var neck := Vector3(0.0, NECK, 0.0)
	_head.basis = Basis(Vector3.RIGHT, -nod)
	_head.position = neck - Vector3(0.0, WAIST, 0.0) - _head.basis * neck


## His robe takes the color of a warning.
func warn(on: bool) -> void:
	_robe_mat.set_shader_parameter("warn", 1.0 if on else 0.0)


## A point on his head, standing, such as his nose: where it is now.
func where(point: Vector3) -> Vector3:
	return transform * (_waist.transform * (_head.transform * point))


## Which way his face looks, in his parent's space.
func looks() -> Vector3:
	return -(basis * _waist.basis * _head.basis).z


static func _cloth(ground: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = BROCADE
	m.set_shader_parameter("ground", ground)
	m.set_shader_parameter("thread", GOLD)
	return m


func _robe() -> void:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	for i in TALL + 1:
		var y := lerpf(ROBE[0].x, ROBE[ROBE.size() - 1].x, float(i) / TALL)
		var r := _robe_at(y)
		var deep := smoothstep(2.1, 0.2, y)
		for k in ROUND:
			var a := TAU * k / ROUND
			# folds that wander, wider and deeper toward the hem
			var turn := a * FOLDS + 0.8 * sin(a * 3.0) + 0.5 * sin(y * 1.7 + a * 2.0)
			var out := r * (1.0 + (0.012 + 0.052 * deep) * sin(turn))
			points.append(Vector3(sin(a) * out, y, cos(a) * out * 0.92))
			colors.append(Color.WHITE)
			if i < TALL:
				var b := i * ROUND + k
				var c := i * ROUND + (k + 1) % ROUND
				index.append_array([b, b + ROUND, c, c, b + ROUND, c + ROUND])
	var normals := SkinMesh._normals(points, TALL + 1, ROUND)
	_skirt = MeshInstance3D.new()
	_skirt.mesh = Carved.mesh(points, normals, index, colors)
	_skirt.material_override = _robe_mat
	add_child(_skirt)


static func _robe_at(y: float) -> float:
	for i in range(1, ROBE.size()):
		if ROBE[i].x >= y:
			var k := inverse_lerp(ROBE[i - 1].x, ROBE[i].x, y)
			return lerpf(ROBE[i - 1].y, ROBE[i].y, k)
	return ROBE[ROBE.size() - 1].y


func _trunk() -> void:
	_skin(_waist, CHEST, 40, _velvet)
	# a belt, its buckle, and buttons down his front
	var belt: Array[Vector4] = [
		Vector4(0.0, 2.08, 0.47, 0.35),
		Vector4(0.0, 2.085, 0.505, 0.385),
		Vector4(0.0, 2.17, 0.51, 0.39),
		Vector4(0.0, 2.175, 0.47, 0.35),
	]
	_skin(_waist, belt, 40, SkinMesh.flat(Color("#4a2a1c"), 0.5), 3)
	var buckle := BoxMesh.new()
	buckle.size = Vector3(0.17, 0.13, 0.03)
	SkinMesh.part(_waist, buckle, _gold).position = Vector3(0.0, 2.13, -0.395)
	var ruby := SkinMesh.flat(Color("#c22b3a"), 0.1)
	Carved.ball(_waist, Vector3(0.04, 0.034, 0.02), Vector3(0.0, 2.13, -0.412), ruby)
	for i in 3:
		Carved.ball(
			_waist, Vector3.ONE * 0.022, Vector3(0.0, 2.27 + i * 0.1, -0.395 - 0.012 * i), _gold
		)
	_ermine()
	# a chain, and on it what this giant is patron of
	for i in 23:
		var k := i / 22.0 * 2.0 - 1.0
		var at := Vector3(k * 0.36, 2.55 + 0.3 * k * k, -0.43 + 0.12 * k * k)
		Carved.ball(_waist, Vector3(0.022, 0.022, 0.014), at, _gold)
	var medal := Vector3(0.0, 2.47, -0.435)
	Carved.ball(_waist, Vector3(0.085, 0.085, 0.016), medal, _gold)
	var ink := SkinMesh.flat(RED.darkened(0.3), 0.5)
	Carved.ball(_waist, Vector3(0.032, 0.026, 0.008), medal + Vector3(0.0, -0.018, -0.014), ink)
	for i in 4:
		var a := (i - 1.5) * 0.55
		var toe := medal + Vector3(sin(a) * 0.047, cos(a) * 0.047 - 0.014, -0.013)
		Carved.ball(_waist, Vector3(0.012, 0.015, 0.007), toe, ink)


## The stole round his shoulders: fur, with the tails that make it ermine.
func _ermine() -> void:
	var fur := SkinMesh.fur_material(false, 0.06)
	fur.set_shader_parameter("strand", 0.005)
	fur.set_shader_parameter("clump", 0.03)
	var white := func(p: Vector3, n: Vector3) -> Color:
		return ERMINE.darkened(0.12 * smoothstep(0.1, -0.8, n.y) + 0.02 * sin(p.x * 21.0))
	var long := func(_p: Vector3, _n: Vector3) -> float: return 0.03
	var mesh := SkinMesh.loft(STOLE, white, 0.0, long, Vector3(0.0, -1.0, 0.0))
	SkinMesh.part(_waist, mesh, fur)
	var tail := SkinMesh.flat(DARK, 0.8)
	for row in 2:
		var y := 2.79 + 0.12 * row
		var ring := Vector2(0.69, 0.455) if row == 0 else Vector2(0.6, 0.4)
		for i in 15:
			var a := TAU * (i + 0.5 * row) / 15.0
			var at := Vector3(sin(a) * ring.x, y, 0.02 + cos(a) * ring.y)
			var tuft := Carved.ball(_waist, Vector3(0.016, 0.034, 0.014), at, tail)
			tuft.rotation = Vector3(0.0, a, 0.0)


func _arm(side: float) -> void:
	var sleeve := _skin(_waist, SLEEVE, 28, _velvet)
	sleeve.position.x = side * 0.6
	for ring: Vector4 in [Vector4(-0.41, 2.3, 0.165, 0.0), Vector4(-0.05, 2.6, 0.168, 1.0)]:
		var band := TorusMesh.new()
		band.inner_radius = ring.z - 0.03
		band.outer_radius = ring.z + 0.012
		var on := SkinMesh.part(_waist, band, _gold)
		on.position = Vector3(side * 0.6, ring.y, ring.x)
		on.rotation.x = PI * 0.5 if ring.w == 0.0 else 0.25
	# lace, then a hand
	var lace := SkinMesh.flat(ERMINE, 0.9)
	for i in 14:
		var a := TAU * i / 14.0
		var at := Vector3(side * 0.6 + cos(a) * 0.1, 2.3 + sin(a) * 0.1, -0.47)
		Carved.ball(_waist, Vector3(0.032, 0.032, 0.035), at, lace)
	var hand := Node3D.new()
	hand.position = Vector3(side * 0.6, 2.3, -0.56)
	_waist.add_child(hand)
	var flesh := func(a: Vector3, b: Vector3, ra: float, rb: float) -> void:
		Carved.limb(hand, a, b, ra, rb, SkinMesh.flat(SKIN, 0.42))
	flesh.call(Vector3(0.0, 0.0, 0.1), Vector3(0.0, 0.0, 0.0), 0.06, 0.075)
	if side > 0.0:
		# round the sceptre: four fingers across it and a thumb behind
		for i in 4:
			var y := 0.065 - 0.043 * i
			flesh.call(Vector3(0.05, y, -0.015), Vector3(0.045, y, -0.1), 0.026, 0.024)
			flesh.call(Vector3(0.045, y, -0.1), Vector3(-0.035, y, -0.105), 0.024, 0.02)
		flesh.call(Vector3(-0.05, 0.05, 0.0), Vector3(-0.045, 0.085, -0.08), 0.027, 0.021)
	else:
		# open, palm in, as if he were about to ask somebody to dance
		for i in 4:
			var y := 0.06 - 0.04 * i
			var reach := 0.115 - 0.018 * absf(i - 1.2)
			flesh.call(Vector3(0.0, y, -0.04), Vector3(0.01, y * 1.25, -0.04 - reach), 0.026, 0.022)
			var tip := Vector3(0.045, y * 1.3, -0.05 - reach * 1.6)
			flesh.call(Vector3(0.01, y * 1.25, -0.04 - reach), tip, 0.022, 0.018)
		flesh.call(Vector3(0.01, 0.06, 0.02), Vector3(0.05, 0.12, -0.05), 0.027, 0.021)
		Carved.ball(hand, Vector3(0.016, 0.02, 0.02), Vector3(-0.03, 0.022, -0.09), _gold)
	Carved.weld(hand)


func _sceptre() -> void:
	var x := 0.6
	var z := -0.625
	Carved.limb(_waist, Vector3(x, 1.72, z), Vector3(x, 3.12, z), 0.024, 0.024, _gold)
	for y: float in [1.72, 2.12, 2.52, 3.1]:
		Carved.ball(_waist, Vector3(0.043, 0.026, 0.043), Vector3(x, y, z), _gold)
	Carved.ball(_waist, Vector3(0.075, 0.075, 0.075), Vector3(x, 3.22, z), SkinMesh.flat(RED, 0.15))
	for i in 4:
		var a := TAU * i / 4.0
		var mid := Vector3(x + cos(a) * 0.082, 3.22, z + sin(a) * 0.082)
		Carved.limb(_waist, Vector3(x, 3.14, z), mid, 0.012, 0.012, _gold)
		Carved.limb(_waist, mid, Vector3(x, 3.31, z), 0.012, 0.012, _gold)
	Carved.ball(_waist, Vector3.ONE * 0.03, Vector3(x, 3.33, z), _gold)


## Festival flowers, held where he holds his sceptre.
func _bouquet() -> void:
	var at := Vector3(0.6, 2.42, -0.64)
	var stem := SkinMesh.flat(LEAF.darkened(0.2), 0.9)
	Carved.limb(_waist, at + Vector3.DOWN * 0.4, at + Vector3.UP * 0.05, 0.022, 0.04, stem)
	var petals: Array[Color] = [Color("#f26a8d"), Color("#f7c948"), Color("#f4efe6"), RED]
	for i in 13:
		# a sunflower's turn, so that no two sit in a row
		var a := i * 2.4
		var out := 0.052 * sqrt(float(i))
		var spot := at + Vector3(cos(a) * out, 0.17 - out * 0.45, sin(a) * out)
		var paint := SkinMesh.flat(petals[i % petals.size()], 0.8)
		Carved.ball(_waist, Vector3(0.056, 0.045, 0.056), spot, paint)
		Carved.ball(_waist, Vector3.ONE * 0.02, spot + Vector3.UP * 0.036, _gold)
	for i in 6:
		var a := TAU * i / 6.0
		var leaf := at + Vector3(cos(a) * 0.17, 0.03, sin(a) * 0.17)
		Carved.ball(_waist, Vector3(0.06, 0.02, 0.06), leaf, stem)


func _earring(side: float) -> void:
	var at := Vector3(side * 0.335, 3.36, -0.1)
	Carved.ball(_head, Vector3.ONE * 0.026, at, _gold)
	Carved.ball(_head, Vector3(0.022, 0.05, 0.022), at + Vector3.DOWN * 0.07, _gold)


## Two plaits over her shoulders, a ribbon at the end of each.
func _plaits() -> void:
	var hair := SkinMesh.flat(CHESTNUT, 0.5)
	var ribbon := SkinMesh.flat(Color("#f2c14e"), 0.7)
	for side: float in [-1.0, 1.0]:
		for i in 9:
			var k := i / 8.0
			var spot := Vector3(
				side * (0.34 + 0.1 * sin(k * PI) + 0.02 * (1.0 if i % 2 == 0 else -1.0)),
				3.3 - 0.86 * k,
				0.02 - 0.44 * smoothstep(0.0, 0.7, k)
			)
			Carved.ball(_head, Vector3(0.085, 0.075, 0.075) * (1.0 - 0.3 * k), spot, hair)
		Carved.ball(_head, Vector3(0.075, 0.03, 0.06), Vector3(side * 0.33, 2.4, -0.43), ribbon)


func _face() -> void:
	var carve := func(p: Vector3, _n: Vector3) -> Vector3:
		var s := Vector3(absf(p.x), p.y, p.z)
		var push := 0.0
		push += 0.03 * Carved.dab(s, Vector3(0.115, 3.62, -0.31), Vector3(0.085, 0.032, 0.12))
		push -= 0.036 * Carved.dab(s, Vector3(0.118, 3.535, -0.31), Vector3(0.06, 0.04, 0.12))
		push += 0.045 * Carved.dab(s, Vector3(0.0, 3.55, -0.33), Vector3(0.03, 0.075, 0.12))
		push += 0.085 * Carved.dab(s, Vector3(0.0, 3.455, -0.33), Vector3(0.042, 0.05, 0.12))
		push += 0.035 * Carved.dab(s, Vector3(0.05, 3.438, -0.32), Vector3(0.026, 0.024, 0.12))
		push += 0.028 * Carved.dab(s, Vector3(0.19, 3.455, -0.26), Vector3(0.075, 0.06, 0.12))
		push += 0.02 * Carved.dab(s, Vector3(0.0, 3.318, -0.3), Vector3(0.06, 0.018, 0.12))
		push -= 0.014 * Carved.dab(s, Vector3(0.0, 3.342, -0.3), Vector3(0.075, 0.008, 0.12))
		var out := Vector3(p.x, 0.0, p.z).normalized()
		return p + out * push + Vector3(0.0, 0.0, -0.35 * push)
	var paint := func(p: Vector3, _n: Vector3) -> Color:
		var s := Vector3(absf(p.x), p.y, p.z)
		var wide := Vector3(1.0, 1.0, 3.0)
		var c := SKIN
		c = c.lerp(
			BLUSH,
			0.75 * Carved.dab(s, Vector3(0.2, 3.44, -0.28), Vector3(0.065, 0.05, 0.12) * wide)
		)
		c = c.lerp(
			BLUSH,
			0.45 * Carved.dab(s, Vector3(0.0, 3.45, -0.42), Vector3(0.045, 0.035, 0.05) * wide)
		)
		c = c.darkened(
			0.16 * Carved.dab(s, Vector3(0.11, 3.55, -0.3), Vector3(0.07, 0.04, 0.1) * wide)
		)
		return c.lerp(
			LIPS,
			smoothstep(0.3, 0.6, Carved.dab(s, Vector3(0, 3.322, -0.3), Vector3(0.07, 0.024, 0.2)))
		)
	var face := MeshInstance3D.new()
	face.mesh = Carved.skin(FACE, 104, 9, carve, paint)
	face.material_override = _papier
	_head.add_child(face)
	for side: float in [-1.0, 1.0]:
		_eye(side)
		_brow_and_whisker(side)
	_hair()


func _eye(side: float) -> void:
	var on := Node3D.new()
	on.position = Vector3(side * 0.118, 3.538, -0.292)
	on.basis = Basis.looking_at(Vector3(side * 0.2, 0.0, -1.0))
	_head.add_child(on)
	Carved.ball(on, Vector3(0.058, 0.04, 0.03), Vector3.ZERO, SkinMesh.flat(Color("#fbf7ee"), 0.14))
	var iris := SkinMesh.flat(Color("#5d3a1e"), 0.14)
	Carved.ball(on, Vector3(0.028, 0.03, 0.012), Vector3(-side * 0.004, 0.001, -0.022), iris)
	var pupil := SkinMesh.flat(DARK, 0.1)
	Carved.ball(on, Vector3(0.015, 0.016, 0.008), Vector3(-side * 0.004, 0.001, -0.03), pupil)
	var glint := SkinMesh.flat(Color.WHITE)
	glint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	Carved.ball(on, Vector3.ONE * 0.006, Vector3(0.008, 0.013, -0.036), glint)
	# lids that have seen a great many parades
	var lid := SkinMesh.flat(SKIN.darkened(0.1), 0.42)
	Carved.ball(on, Vector3(0.067, 0.026, 0.036), Vector3(0.0, 0.033, 0.0), lid)
	Carved.ball(on, Vector3(0.063, 0.014, 0.03), Vector3(0.0, -0.037, 0.0), lid)
	Carved.ball(on, Vector3(0.063, 0.006, 0.0345), Vector3(0.0, 0.0125, 0.0), pupil)
	Carved.weld(on)


func _brow_and_whisker(side: float) -> void:
	var tuft := func(p: Vector3, n: Vector3) -> Vector3:
		return p + n * 0.0025 * sin(p.z * 190.0 + p.y * 120.0)
	var hair := _papier
	var brow := MeshInstance3D.new()
	brow.mesh = Carved.skin(BROW, 18, 7, tuft, Carved.one(_hair_color))
	brow.material_override = hair
	# their rings run along z: turned to run out to the side
	brow.transform = Transform3D(
		Basis(Vector3.UP, side * PI * 0.5 + side * 0.32), Vector3(side * 0.118, 3.632, -0.318)
	)
	_head.add_child(brow)
	if queen:
		brow.scale = Vector3(0.6, 0.6, 1.0)
		_earring(side)
		return
	var whisker := MeshInstance3D.new()
	whisker.mesh = Carved.skin(WHISKER, 20, 9, tuft, Carved.one(HAIR.lightened(0.04)))
	whisker.material_override = hair
	whisker.transform = Transform3D(
		Basis(Vector3.UP, side * PI * 0.5 - side * 0.42), Vector3(side * 0.006, 3.385, -0.345)
	)
	_head.add_child(whisker)


## Hair and beard: carved in locks, as a sign painter would have them.
func _hair() -> void:
	var paint := func(p: Vector3, _n: Vector3) -> Color:
		var lock := sin(atan2(p.x, p.z - 0.05) * 22.0 + 2.2 * sin(p.y * 11.0))
		return _hair_color.lerp(_hair_color.lightened(0.16), smoothstep(0.1, 0.9, lock)).lerp(
			DARK, smoothstep(-0.5, -1.0, lock) * 0.35
		)
	var locks := func(p: Vector3, n: Vector3) -> Vector3:
		var lock := sin(atan2(p.x, p.z - 0.05) * 22.0 + 2.2 * sin(p.y * 11.0))
		return p + n * 0.011 * lock
	var hair := MeshInstance3D.new()
	hair.mesh = Carved.skin(LOCKS, 132, 6, locks, paint)
	hair.material_override = _papier
	_head.add_child(hair)
	if queen:
		_plaits()
		return
	var beard_lock := func(p: Vector3) -> float:
		return sin(atan2(p.x, -p.z - 0.05) * 15.0 + 2.6 * sin(p.y * 24.0))
	var curls := func(p: Vector3, n: Vector3) -> Vector3:
		var lock: float = beard_lock.call(p)
		# a mouth to say nothing with
		var gap := Carved.dab(p, Vector3(0.0, 3.35, -0.3), Vector3(0.085, 0.05, 0.12))
		return p + n * 0.012 * lock + Vector3(0.0, 0.0, 0.13) * gap
	var beard_paint := func(p: Vector3, _n: Vector3) -> Color:
		var lock: float = beard_lock.call(p)
		return HAIR.lerp(HAIR.lightened(0.16), smoothstep(0.1, 0.9, lock)).lerp(
			DARK, smoothstep(-0.5, -1.0, lock) * 0.35
		)
	var beard := MeshInstance3D.new()
	beard.mesh = Carved.skin(BEARD, 104, 7, curls, beard_paint)
	beard.material_override = _papier
	_head.add_child(beard)


func _crown() -> void:
	var band: Array[Vector4] = [
		Vector4(0.0, 3.72, 0.335, 0.33),
		Vector4(0.0, 3.73, 0.362, 0.355),
		Vector4(0.0, 3.79, 0.35, 0.345),
		Vector4(0.0, 3.86, 0.362, 0.357),
		Vector4(0.0, 3.87, 0.335, 0.33),
	]
	_skin(_head, band, 48, _gold, 4)
	var cap := SkinMesh.flat(RED, 0.9)
	Carved.ball(_head, Vector3(0.325, 0.2, 0.32), Vector3(0.0, 3.86, 0.0), cap)
	var gems: Array[Color] = [Color("#c22b3a"), Color("#2c62b8"), Color("#2f9a62")]
	for i in 8:
		var a := TAU * i / 8.0
		var way := Vector3(sin(a), 0.0, -cos(a))
		var at := way * 0.355 + Vector3.UP * 3.86
		var gem := SkinMesh.flat(gems[i % 3], 0.08)
		var stone := Carved.ball(
			_head, Vector3(0.032, 0.032, 0.016), way * 0.362 + Vector3.UP * 3.795, gem
		)
		stone.rotation.y = -a
		# a fleuron: a tall leaf, one curled down each side, a pearl on top
		var leaf := Carved.ball(
			_head, Vector3(0.045, 0.115, 0.016), at + Vector3.UP * 0.09 + way * 0.012, _gold
		)
		leaf.rotation.y = -a
		for side: float in [-1.0, 1.0]:
			var out := Vector3(cos(a), 0.0, sin(a)) * side
			Carved.limb(
				_head,
				at + Vector3.UP * 0.02,
				at + out * 0.075 + Vector3.UP * 0.075,
				0.018,
				0.014,
				_gold
			)
			Carved.ball(_head, Vector3.ONE * 0.021, at + out * 0.08 + Vector3.UP * 0.066, _gold)
		var pearl := SkinMesh.flat(ERMINE, 0.16)
		Carved.ball(_head, Vector3.ONE * 0.031, at + Vector3.UP * 0.22 + way * 0.02, pearl)


static func _skin(
	on: Node3D, rings: Array[Vector4], sides: int, mat: Material, smooth := 6
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Carved.skin(rings, sides, smooth, Callable(), Carved.one(Color.WHITE))
	mi.material_override = mat
	on.add_child(mi)
	return mi
