class_name GullPlumage
extends Node3D
## La Gavina's feathers: two wings on real bones, a tail and a mantle. Every
## feather is one instance, laid where the bones are, so a wing fans as it
## opens and stacks along her flank as it folds. In her body's space: front
## at -z, feet at 0.

const FEATHER := preload("res://view/shaders/feather.gdshader")
const GREY := Color("#8f9dab")
const PALE := Color("#eef0ee")
const BLACK := Color("#23262c")
const BONES: Array[float] = [0.5, 0.62, 0.42]  # m, arm, forearm, hand
## Each bone's angle from straight out toward straight back, open and shut.
const OPEN: Array[float] = [0.3, -0.3, 0.32]
const SHUT: Array[float] = [1.62, -1.45, 1.6]
const SHOULDER := Vector3(0.3, 1.5, -0.16)
const FLANK := Vector3(0.16, 1.36, -0.2)  # the shoulder, wing shut: inside her
const HANG := -1.42  # rad, a shut wing's plane
const AHEAD := 0.1  # m, which way a shut feather lies is asked this far on
const PRIMARIES := 10
const SECONDARIES := 13
const TERTIALS := 6
const COVERTS := 17
const TAIL := 12
const STILL := 0.0005

## Per side, the feathers of each kind.
var _sets: Array[Dictionary] = []
var _arms: Array[Array] = []
var _tail: MultiMesh
var _last := Vector3(9.0, 9.0, 9.0)
var _mat: ShaderMaterial


func _init() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = FEATHER
	var black := _blade(
		func(t: float, x: float) -> Color:
			var c := GREY.lerp(BLACK, smoothstep(0.42, 0.56, t + absf(x) * 0.05))
			var mirror := Vector2((t - 0.84) * 9.0, x * 1.1).length()
			c = PALE.lerp(c, smoothstep(0.55, 0.75, mirror))
			return c.lerp(PALE, smoothstep(0.955, 0.98, t))
	)
	var grey := _blade(
		func(t: float, _x: float) -> Color: return GREY.lerp(PALE, smoothstep(0.8, 0.88, t))
	)
	var small := _blade(
		func(t: float, _x: float) -> Color: return GREY.lerp(PALE, 0.42 * smoothstep(0.86, 1.0, t))
	)
	var white := _blade(func(_t: float, _x: float) -> Color: return PALE)
	var bone_mat := SkinMesh.flat(PALE, 0.7)
	for side in 2:
		(
			_sets
			. append(
				{
					"primary": _many(black, PRIMARIES),
					"secondary": _many(grey, SECONDARIES + TERTIALS),
					"covert": _many(small, COVERTS * 3),
				}
			)
		)
		var arm: Array[MeshInstance3D] = []
		for i in 3:
			var r := 0.062 - 0.014 * i
			arm.append(
				Carved.limb(self, Vector3.ZERO, Vector3(0, 0, BONES[i]), r, r * 0.8, bone_mat)
			)
		_arms.append(arm)
	_tail = _many(white, TAIL)
	_mantle(small)
	pose(0.0, 0.0, 0.0)


## Lays every feather: `open` 0 to 1, `flap` how high the arms are (rad) and
## `tip` how much higher the hands (rad).
func pose(open: float, flap: float, tip: float) -> void:
	var now := Vector3(open, flap, tip)
	if (now - _last).length() < STILL:
		return
	_last = now
	for s in 2:
		_wing(s, open, flap, tip)
	for i in TAIL:
		var k := (i + 0.5) / TAIL * 2.0 - 1.0
		var fan := k * lerpf(0.2, 0.62, open)
		var dir := Vector3(sin(fan), -0.04 - 0.05 * absf(k), cos(fan))
		var at := Vector3(k * 0.075, 1.285 - absf(k) * 0.012, 0.86)
		_tail.set_instance_transform(i, _lay(at, dir, Vector3.UP, 0.13, 0.5 - 0.05 * absf(k)))


func _wing(s: int, open: float, flap: float, tip: float) -> void:
	var side := 1.0 if s == 1 else -1.0
	var ease_open := smoothstep(0.0, 1.0, open)
	var root := FLANK.lerp(SHOULDER, ease_open) * Vector3(side, 1.0, 1.0)
	var roll := lerpf(HANG, flap, ease_open)
	var out := Vector3(side * cos(roll), sin(roll), 0.0)
	var up := Vector3(-side * sin(roll), cos(roll), 0.0)
	var back := Vector3.BACK
	var bent := roll + tip * ease_open
	var out2 := Vector3(side * cos(bent), sin(bent), 0.0)
	var up2 := Vector3(-side * sin(bent), cos(bent), 0.0)
	# the bones: root, elbow, wrist, tip
	var joints: Array[Vector3] = [root]
	for i in 3:
		var a := lerpf(SHUT[i], OPEN[i], ease_open)
		var o := out2 if i == 2 else out
		joints.append(joints[i] + (o * cos(a) + back * sin(a)) * BONES[i])
		var bone := _arm(s, i)
		var way := (joints[i + 1] - joints[i]).normalized()
		bone.transform = Transform3D(Basis.looking_at(-way, up), joints[i] - up * 0.03)
	var primary: MultiMesh = _sets[s]["primary"]
	for i in PRIMARIES:
		var k := float(i) / (PRIMARIES - 1)
		var a := lerpf(1.32, 0.42, pow(k, 0.85))
		var at := joints[2].lerp(joints[3], k) + up2 * (0.004 * i - 0.035)
		var span := lerpf(0.7, 1.0, sin(minf(k * 1.25, 1.0) * PI * 0.5))
		var spread := _lay(at, out2 * cos(a) + back * sin(a), up2, 0.135, span)
		var shut := _shut(side, 1.2 - 0.3 * k, 0.3 + 0.12 * k, 0.03 + 0.004 * i, 0.12, 0.85)
		primary.set_instance_transform(i, _between(shut, spread, ease_open))
	var second: MultiMesh = _sets[s]["secondary"]
	for i in SECONDARIES + TERTIALS:
		var inner := i >= SECONDARIES
		var k := float(i) / (SECONDARIES - 1)
		var j := float(i - SECONDARIES) / (TERTIALS - 1)
		var at := joints[1].lerp(joints[0], j) if inner else joints[2].lerp(joints[1], k)
		var a := lerpf(1.36, 1.6, minf(k, 1.0))
		at += up * (0.0035 * i - 0.02)
		var spread := _lay(at, out * cos(a) + back * sin(a), up, 0.15, 0.58 if inner else 0.5)
		var all := float(i) / (SECONDARIES + TERTIALS - 1)
		var from := 0.02 + 0.26 * sin(all * PI * 0.8)
		var shut := _shut(side, lerpf(1.72, 0.42, all), from, 0.045 + 0.0025 * i, 0.16, 0.5)
		second.set_instance_transform(i, _between(shut, spread, ease_open))
	_coverts(s, joints, [out, back, up, up2], ease_open)


## Three rows of small feathers over the roots of the long ones.
func _coverts(s: int, joints: Array[Vector3], axes: Array[Vector3], open: float) -> void:
	var covert: MultiMesh = _sets[s]["covert"]
	var side := 1.0 if s == 1 else -1.0
	for row in 3:
		for i in COVERTS:
			var k := (i + 0.5 * (row % 2)) / COVERTS
			var along := k * (BONES[0] + BONES[1] + BONES[2] * 0.95)
			var at := joints[0]
			var up := axes[2]
			if along < BONES[0]:
				at = joints[0].lerp(joints[1], along / BONES[0])
			elif along < BONES[0] + BONES[1]:
				at = joints[1].lerp(joints[2], (along - BONES[0]) / BONES[1])
			else:
				at = joints[2].lerp(joints[3], (along - BONES[0] - BONES[1]) / BONES[2])
				up = axes[3]
			# ahead of the bone for the small ones: they are the leading edge
			at += axes[1] * (0.06 - 0.075 * row) + up * (0.022 + 0.014 * row)
			var a := lerpf(1.62, 1.18, k * k)
			var span := (0.36 - 0.07 * row) * lerpf(1.0, 0.9, k)
			var spread := _lay(
				at, axes[0] * cos(a) + axes[1] * sin(a), up, 0.145 - 0.015 * row, span
			)
			# shut, they are scales down her shoulder, a round front to them
			var from := 0.16 - 0.14 * row - 0.2 * sin(k * PI)
			var lift := 0.085 + 0.016 * row + 0.003 * (i % 2)
			var shut := _shut(side, lerpf(0.4, 1.8, k), from, lift, 0.15, 0.34 - 0.03 * row)
			covert.set_instance_transform(row * COVERTS + i, _between(shut, spread, open))


## A feather of a shut wing: on her flank, `round_her` from the top (rad),
## `lift` off her skin and lying the way she narrows.
static func _shut(
	side: float, round_her: float, z: float, lift: float, wide: float, span: float
) -> Transform3D:
	var ring := _ring(z)
	var on := _ring(z + AHEAD)
	var s := sin(round_her)
	var c := cos(round_her)
	var n := Vector3(side * s / ring.z, c / ring.w, 0.0).normalized()
	var at := Vector3(side * s * ring.z, ring.y + c * ring.w, z)
	var next := Vector3(side * s * on.z, on.y + c * on.w, z + AHEAD)
	# off her a little less than she narrows: a wing is stiffer than she is
	var dir := (next - at).normalized().lerp(Vector3.BACK, 0.45)
	return _lay(at + n * lift, dir, n, wide, span)


static func _between(shut: Transform3D, spread: Transform3D, open: float) -> Transform3D:
	if open <= 0.0:
		return shut
	return spread if open >= 1.0 else shut.interpolate_with(spread, open)


func _arm(s: int, i: int) -> MeshInstance3D:
	return _arms[s][i]


## The grey of her back: scales over the body from her neck to her rump.
func _mantle(mesh: ArrayMesh) -> void:
	var rows := 10
	var each := 9
	var out := _many(mesh, rows * each)
	for r in rows:
		var z := 0.62 - r * 0.095
		var ring := _ring(z)
		for i in each:
			var k := (i + 0.5 * (r % 2)) / (each - 0.5) * 2.0 - 1.0
			var a := k * 1.12
			var n := Vector3(sin(a) / ring.z, cos(a) / ring.w, 0.12).normalized()
			var at := Vector3(sin(a) * ring.z, ring.y + cos(a) * ring.w, z)
			var dir := Vector3(-k * 0.16, -0.05, 1.0)
			out.set_instance_transform(r * each + i, _lay(at + n * 0.012, dir, n, 0.18, 0.27))


## Her body's ring at `z`.
static func _ring(z: float) -> Vector4:
	var body := GullBody.BODY
	for i in range(1, body.size()):
		if body[i].x >= z:
			return body[i - 1].lerp(body[i], inverse_lerp(body[i - 1].x, body[i].x, z))
	return body[body.size() - 1]


## A feather from `at` along `dir`, its top toward `up`.
static func _lay(at: Vector3, dir: Vector3, up: Vector3, wide: float, span: float) -> Transform3D:
	var z := dir.normalized()
	var x := up.cross(z).normalized()
	return Transform3D(Basis(x * wide, z.cross(x), z * span), at)


func _many(mesh: ArrayMesh, count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		mm.set_instance_color(i, Color.WHITE.darkened(0.09 * absf(sin(i * 12.9898))))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _mat
	add_child(mi)
	return mm


## One feather, 1 long along +z and 1 wide, bowed across and along.
## `paint` takes how far along (0 to 1) and across (-1 to 1).
static func _blade(paint: Callable) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	var index := PackedInt32Array()
	var along := 14
	var across := 4
	for i in along + 1:
		var t := float(i) / along
		var wide := 0.5 * smoothstep(-0.12, 0.22, t) * sqrt(maxf(0.0, 1.0 - pow(t, 7.0)))
		for k in across + 1:
			var x := float(k) / across * 2.0 - 1.0
			points.append(Vector3(x * wide, -0.02 * x * x - 0.03 * t * t, t))
			normals.append(Vector3(x * 0.3, 1.0, 0.05).normalized())
			var c: Color = paint.call(t, x)
			colors.append(c)
			uv.append(Vector2(x, t))
			if i < along and k < across:
				var a := i * (across + 1) + k
				var b := a + across + 1
				index.append_array([a, a + 1, b, b, a + 1, b + 1])
	return Carved.mesh(points, normals, index, colors, uv)
