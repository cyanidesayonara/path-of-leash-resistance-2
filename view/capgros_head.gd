class_name CapgrosHead
extends Node3D
## A big-head's head (docs/specs/festa-de-gracia.md): varnished papier-mache,
## as wide as the shoulders under it. Three of them: an old man in a barretina,
## a lady with a bun and glasses, and a jester. The neck is at the origin,
## the face at -z.

enum Who { AVI, SENYORA, BUFO }

const PAPIER := preload("res://view/shaders/papier.gdshader")
const RED := Color("#c0322b")
const GOLD := Color("#e5b13c")
const DARK := Color("#1b1614")
const WHITE := Color("#f6f1e6")
const GREEN := Color("#2f8f5b")
const PURPLE := Color("#6b3f98")
const LIPS := Color("#b9372f")
const SKINS: Array[Color] = [Color("#eeb78e"), Color("#f3c9a8"), Color("#d99a6c")]
const BLUSH := Color("#e0705a")
const EYES: Array[Color] = [Color("#3c6fa8"), Color("#5d3a1e"), Color("#3f7d46")]
const HAIRS: Array[Color] = [Color("#efebe2"), Color("#a9a4a6"), Color("#2b1d18")]
## Rings: [z, y, half width, half depth].
const SKULL: Array[Vector4] = [
	Vector4(0.0, -0.1, 0.002, 0.002),
	Vector4(0.0, -0.095, 0.17, 0.16),
	Vector4(-0.02, -0.02, 0.29, 0.28),
	Vector4(-0.02, 0.14, 0.375, 0.35),
	Vector4(-0.005, 0.34, 0.37, 0.355),
	Vector4(0.0, 0.52, 0.32, 0.315),
	Vector4(0.0, 0.65, 0.18, 0.18),
	Vector4(0.0, 0.69, 0.002, 0.002),
]
const EYE := Vector2(0.135, 0.33)  # from the middle, up
const NOSE := Vector2(0.0, 0.2)
const MOUTH := 0.055  # m up, in its middle
const SMILE := 0.15  # m from the middle to a corner

var who: Who
var _papier := ShaderMaterial.new()


func _init(p_who: Who) -> void:
	who = p_who
	_papier.shader = PAPIER
	_face()
	_mouth()
	for side: float in [-1.0, 1.0]:
		_eye(side)
		Carved.ball(self, Vector3(0.045, 0.08, 0.06), Vector3(side * 0.375, 0.24, 0.02), _skin())
	match who:
		Who.AVI:
			_barretina()
		Who.SENYORA:
			_bun()
		Who.BUFO:
			_cap_and_bells()
	Carved.weld(self)


## The front of the head at `x` and `y`, `out` m before it.
static func on(x: float, y: float, out := 0.0) -> Vector3:
	for i in range(1, SKULL.size()):
		if SKULL[i].y >= y:
			var k := inverse_lerp(SKULL[i - 1].y, SKULL[i].y, y)
			var ring := SKULL[i - 1].lerp(SKULL[i], smoothstep(0.0, 1.0, k))
			var in_it := sqrt(maxf(0.0, 1.0 - x * x / (ring.z * ring.z)))
			return Vector3(x, y, ring.x - ring.w * in_it - out)
	return Vector3(x, y, -out)


func _skin() -> StandardMaterial3D:
	return SkinMesh.flat(SKINS[who], 0.42)


func _face() -> void:
	var nose := on(NOSE.x, NOSE.y)
	var cheek := on(0.2, 0.17)
	var socket := on(EYE.x, EYE.y)
	var chin := on(0.0, -0.05)
	var big := 1.25 if who == Who.AVI else (0.8 if who == Who.SENYORA else 1.0)
	var carve := func(p: Vector3, _n: Vector3) -> Vector3:
		var s := Vector3(absf(p.x), p.y, p.z)
		var push := 0.0
		push += 0.12 * big * Carved.dab(s, nose, Vector3(0.062, 0.07, 0.16))
		push += (
			0.05 * Carved.dab(s, nose + Vector3(0.055, -0.025, 0.0), Vector3(0.035, 0.035, 0.16))
		)
		push += 0.055 * Carved.dab(s, cheek, Vector3(0.09, 0.075, 0.16))
		push -= 0.03 * Carved.dab(s, socket, Vector3(0.085, 0.07, 0.16))
		push += 0.03 * Carved.dab(s, socket + Vector3.UP * 0.1, Vector3(0.11, 0.035, 0.16))
		push += 0.06 * Carved.dab(s, chin, Vector3(0.09, 0.05, 0.16))
		return p + Vector3(p.x, 0.0, p.z).normalized() * push + Vector3(0.0, 0.0, -0.4 * push)
	var tone := SKINS[who]
	var paint := func(p: Vector3, _n: Vector3) -> Color:
		var s := Vector3(absf(p.x), p.y, 0.0)
		var front := smoothstep(0.0, -0.15, p.z)
		var c := tone
		var red := Carved.dab(s, Vector3(0.21, 0.16, 0.0), Vector3(0.08, 0.065, 1.0))
		red += (
			(0.9 if who == Who.AVI else 0.4)
			* Carved.dab(s, Vector3(0.0, 0.19, 0.0), Vector3(0.07, 0.05, 1.0))
		)
		c = c.lerp(BLUSH, clampf(0.75 * red, 0.0, 0.85) * front)
		return c.darkened(
			0.14 * front * Carved.dab(s, Vector3(EYE.x, EYE.y, 0.0), Vector3(0.09, 0.06, 1.0))
		)
	var face := MeshInstance3D.new()
	face.mesh = Carved.skin(SKULL, 72, 7, carve, paint)
	face.material_override = _papier
	add_child(face)


## A grin that never changes: dark, two rows of teeth, and lips round it.
func _mouth() -> void:
	var dark := SkinMesh.flat(Color("#5a1613"), 0.6)
	var teeth := SkinMesh.flat(WHITE, 0.3)
	var lips := SkinMesh.flat(LIPS, 0.35)
	var last_low := Vector3.ZERO
	var last_high := Vector3.ZERO
	for i in 9:
		var k := i / 4.0 - 1.0
		var x := k * SMILE
		var y := MOUTH + 0.055 * k * k
		var tall := 0.042 * sqrt(maxf(0.0, 1.0 - k * k))
		var low := on(x, y - 0.8 * tall, 0.02)
		var high := on(x, y + tall * 0.7, 0.02)
		if i > 0:
			Carved.limb(self, last_low, low, 0.015, 0.015, lips)
			Carved.limb(self, last_high, high, 0.012, 0.012, lips)
		if i > 0 and i < 8:
			Carved.ball(self, Vector3(0.036, 0.8 * tall, 0.01), on(x, y, 0.0), dark)
			if who != Who.AVI or i != 5:  # the old man has lost one
				Carved.ball(
					self, Vector3(0.017, 0.4 * tall, 0.012), on(x, y + tall * 0.35, 0.012), teeth
				)
		last_low = low
		last_high = high


func _eye(side: float) -> void:
	var eye := Node3D.new()
	eye.position = on(side * EYE.x, EYE.y, -0.022)
	eye.basis = Basis.looking_at(Vector3(side * 0.25, 0.0, -1.0))
	add_child(eye)
	Carved.ball(
		eye, Vector3(0.078, 0.07, 0.04), Vector3.ZERO, SkinMesh.flat(Color("#fbf7ee"), 0.14)
	)
	var iris := Vector3(-side * 0.014, -0.004, -0.032)
	Carved.ball(eye, Vector3(0.036, 0.038, 0.013), iris, SkinMesh.flat(EYES[who], 0.14))
	Carved.ball(
		eye, Vector3(0.019, 0.021, 0.008), iris + Vector3(0, 0, -0.01), SkinMesh.flat(DARK, 0.1)
	)
	Carved.ball(
		eye, Vector3.ONE * 0.007, iris + Vector3(0.012, 0.014, -0.014), SkinMesh.flat(Color.WHITE)
	)
	var lid := SkinMesh.flat(SKINS[who].darkened(0.12), 0.42)
	Carved.ball(eye, Vector3(0.086, 0.03, 0.046), Vector3(0.0, 0.05, 0.0), lid)
	Carved.weld(eye)
	var hair := SkinMesh.flat(HAIRS[who], 0.6)
	var up := 0.135 if who == Who.BUFO else 0.12
	var thick := 0.032 if who == Who.AVI else 0.02
	var inner := on(side * 0.06, EYE.y + up + (-0.02 if who == Who.BUFO else 0.02), 0.03)
	var middle := on(side * 0.14, EYE.y + up + 0.015, 0.03)
	var outer := on(side * 0.21, EYE.y + up - 0.02, 0.02)
	Carved.limb(self, inner, middle, thick, thick, hair)
	Carved.limb(self, middle, outer, thick, thick * 0.5, hair)
	if who == Who.SENYORA:
		_glass(side)
		Carved.ball(self, Vector3.ONE * 0.035, Vector3(side * 0.4, 0.12, 0.0), _gold())
	else:
		_whisker(side, hair)


## A moustache: the old man's hangs, the jester's curls up.
func _whisker(side: float, hair: Material) -> void:
	var y := 0.125
	var droop := -0.035 if who == Who.AVI else 0.045
	var thick := 0.042 if who == Who.AVI else 0.02
	var a := on(side * 0.02, y, 0.045)
	var b := on(side * 0.11, y - 0.005, 0.05)
	var c := on(side * 0.2, y + droop, 0.035)
	Carved.limb(self, a, b, thick * 0.8, thick, hair)
	Carved.limb(self, b, c, thick, thick * 0.45, hair)
	if who == Who.BUFO:
		Carved.limb(self, c, c + Vector3(-side * 0.012, 0.045, 0.0), thick * 0.45, 0.008, hair)


func _glass(side: float) -> void:
	var rim := TorusMesh.new()
	rim.inner_radius = 0.088
	rim.outer_radius = 0.108
	rim.rings = 20
	rim.ring_segments = 8
	var one := SkinMesh.part(self, rim, SkinMesh.flat(RED, 0.3))
	one.transform = Transform3D(
		Basis.looking_at(Vector3(side * 0.18, 0.0, -1.0)) * Basis(Vector3.RIGHT, PI * 0.5),
		on(side * EYE.x, EYE.y - 0.005, 0.055)
	)
	if side > 0.0:
		var bridge := on(0.0, EYE.y, 0.06)
		Carved.limb(
			self,
			bridge + Vector3(-0.045, 0.0, 0.0),
			bridge + Vector3(0.045, 0.0, 0.0),
			0.01,
			0.01,
			SkinMesh.flat(RED, 0.3)
		)


static func _gold() -> StandardMaterial3D:
	var gold := SkinMesh.flat(GOLD, 0.3)
	gold.metallic = 0.5
	return gold


## The red cap of the country, its end fallen over one ear, and what hair he
## has left under it.
func _barretina() -> void:
	var hair := SkinMesh.flat(HAIRS[who], 0.7)
	for side: float in [-1.0, 1.0]:
		for i in 4:
			var at := Vector3(side * (0.35 - 0.02 * i), 0.34 - 0.05 * i, 0.05 + 0.06 * i)
			Carved.ball(self, Vector3(0.06, 0.06, 0.07), at, hair)
	var red := SkinMesh.flat(RED, 0.9)
	var band: Array[Vector4] = [
		Vector4(0.02, 0.45, 0.3, 0.3),
		Vector4(0.02, 0.455, 0.365, 0.36),
		Vector4(0.02, 0.52, 0.37, 0.365),
		Vector4(0.02, 0.545, 0.33, 0.33),
	]
	GegantFigure._skin(self, band, 32, SkinMesh.flat(DARK.lightened(0.1), 0.9), 3)
	var cap: Array[Vector4] = [
		Vector4(0.02, 0.53, 0.35, 0.345),
		Vector4(0.03, 0.64, 0.33, 0.325),
		Vector4(0.05, 0.76, 0.235, 0.23),
		Vector4(0.05, 0.82, 0.1, 0.1),
		Vector4(0.05, 0.84, 0.002, 0.002),
	]
	GegantFigure._skin(self, cap, 32, red, 5)
	var top := Vector3(0.06, 0.75, 0.05)
	var over := Vector3(0.33, 0.71, 0.05)
	var end := Vector3(0.45, 0.47, 0.02)
	Carved.limb(self, top, over, 0.13, 0.1, red)
	Carved.limb(self, over, end, 0.1, 0.055, red)


func _bun() -> void:
	var paint := func(p: Vector3, _n: Vector3) -> Color:
		var lock := sin(atan2(p.x, p.z) * 26.0)
		return HAIRS[who].darkened(0.14 * smoothstep(0.2, 1.0, lock))
	var hair: Array[Vector4] = [
		Vector4(0.16, 0.06, 0.02, 0.02),
		Vector4(0.13, 0.08, 0.31, 0.24),
		Vector4(0.1, 0.24, 0.38, 0.28),
		Vector4(0.06, 0.42, 0.385, 0.33),
		Vector4(0.02, 0.56, 0.345, 0.345),
		Vector4(0.02, 0.69, 0.2, 0.2),
		Vector4(0.02, 0.73, 0.002, 0.002),
	]
	var mi := MeshInstance3D.new()
	mi.mesh = Carved.skin(hair, 56, 6, Callable(), paint)
	mi.material_override = _papier
	add_child(mi)
	var plain := SkinMesh.flat(HAIRS[who], 0.6)
	Carved.ball(self, Vector3(0.17, 0.14, 0.17), Vector3(0.0, 0.8, 0.06), plain)
	Carved.ball(self, Vector3(0.12, 0.09, 0.12), Vector3(0.0, 0.9, 0.06), plain)
	# a carnation behind the ear
	for i in 6:
		var a := TAU * i / 6.0
		var at := Vector3(-0.36 + 0.03 * cos(a), 0.44 + 0.05 * sin(a), -0.09 + 0.03 * cos(a))
		Carved.ball(self, Vector3(0.036, 0.036, 0.03), at, SkinMesh.flat(RED, 0.8))


## Two horns of cloth, a bell on each, and points round the brow.
func _cap_and_bells() -> void:
	var cloths: Array[StandardMaterial3D] = [
		SkinMesh.flat(GREEN, 0.85), SkinMesh.flat(PURPLE, 0.85)
	]
	for k in 2:
		var side := -1.0 if k == 0 else 1.0
		var root := Vector3(side * 0.13, 0.6, 0.03)
		var bend := Vector3(side * 0.36, 0.86, 0.03)
		var tip := Vector3(side * 0.6, 0.68, 0.0)
		Carved.ball(self, Vector3(0.23, 0.26, 0.35), Vector3(side * 0.155, 0.5, 0.05), cloths[k])
		Carved.limb(self, root, bend, 0.2, 0.12, cloths[k])
		Carved.limb(self, bend, tip, 0.12, 0.05, cloths[k])
		Carved.ball(self, Vector3.ONE * 0.06, tip + Vector3(side * 0.03, -0.06, 0.0), _gold())
	Carved.ball(self, Vector3(0.2, 0.22, 0.33), Vector3(0.0, 0.52, 0.03), cloths[0])
	for i in 7:
		var a := (i - 3) * 0.42
		var at := Vector3(sin(a) * 0.345, 0.5, 0.0 - cos(a) * 0.345)
		var drop := Vector3(sin(a) * 0.39, 0.43, -cos(a) * 0.385)
		Carved.limb(self, at, drop, 0.07, 0.03, cloths[(i + 1) % 2])
