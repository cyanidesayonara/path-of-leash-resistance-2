class_name GullBody
extends Node3D
## La Gavina's body: a gull taller than your human, her feet at the origin,
## her front at -z, and what she can do with it. GullView poses it by the
## sim, a film by its keys.

const ACTS: Array[String] = [
	"stand", "fly", "dive", "wings", "beat", "down", "winded", "one_leg", "low"
]
const WHITE := Color("#f4f3ee")
const MANTLE := Color("#9aa7b4")
const TIPS := Color("#2a2d33")
const BEAK := Color("#f2b233")
const SPOT := Color("#d5402b")
const LEG := Color("#e8a598")
const LEG_Y := 0.95
const HIP := Vector3(0.0, LEG_Y, 0.0)
const FOLD := 4.0  # 1/s, how fast the wings open
const TIP_RATE := 8.0  # rad/s
## Rings [z, y, half width, half height], her front at -z, her feet at 0.
const BODY: Array[Vector4] = [
	Vector4(-0.5, 1.72, 0.05, 0.05),
	Vector4(-0.47, 1.7, 0.2, 0.22),
	Vector4(-0.25, 1.42, 0.36, 0.36),
	Vector4(0.1, 1.24, 0.42, 0.38),
	Vector4(0.5, 1.2, 0.33, 0.27),
	Vector4(0.9, 1.24, 0.17, 0.11),
	Vector4(1.25, 1.27, 0.16, 0.035),
	Vector4(1.27, 1.27, 0.02, 0.02),
]
const HEAD: Array[Vector4] = [
	Vector4(-0.86, 2.0, 0.04, 0.04),
	Vector4(-0.82, 2.02, 0.14, 0.13),
	Vector4(-0.64, 2.06, 0.22, 0.22),
	Vector4(-0.44, 2.0, 0.21, 0.22),
	Vector4(-0.3, 1.84, 0.2, 0.2),
	Vector4(-0.22, 1.6, 0.05, 0.05),
]
const BILL: Array[Vector4] = [
	Vector4(-1.34, 1.9, 0.01, 0.01),
	Vector4(-1.32, 1.93, 0.035, 0.05),
	Vector4(-1.22, 1.99, 0.05, 0.08),
	Vector4(-0.8, 2.01, 0.075, 0.085),
	Vector4(-0.78, 2.01, 0.02, 0.02),
]
## A wing along z from the shoulder: [out, y, half chord, half thickness].
const WING: Array[Vector4] = [
	Vector4(0.0, 0.0, 0.3, 0.07),
	Vector4(0.5, 0.05, 0.36, 0.05),
	Vector4(1.1, 0.08, 0.3, 0.035),
	Vector4(1.7, 0.03, 0.18, 0.02),
	Vector4(2.1, -0.04, 0.03, 0.01),
]

var _wings: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _tilt: Node3D
var _time := 0.0
var _open := 1.0
var _tip := 0.0
var _bend := 0.0
var _tuck := 0.0


func _init() -> void:
	_tilt = Node3D.new()
	add_child(_tilt)
	_build()


## Moves her into `what` (ACTS) over `delta` seconds.
func act(what: String, delta: float) -> void:
	_time += delta
	var open := 1.0 if what in ["fly", "dive", "wings", "beat", "down"] else 0.0
	_open = move_toward(_open, open, delta * FOLD)
	var hard := what == "beat"
	var flap := sin(_time * (17.0 if hard else 6.5)) * (0.75 if hard else 0.4) * _open
	var tip := 0.0
	match what:
		"dive":
			flap = 0.9
			tip = -0.9
		"down":
			flap = -0.35 + sin(_time * 21.0) * 0.08
			tip = 0.55
		"winded", "one_leg":
			tip = sin(_time * 5.0) * 0.05
		"low":
			tip = -1.22
	for s in 2:
		var side := 1.0 if s == 1 else -1.0
		# out to the side when open, back along her flank when folded
		var back := lerpf(-0.12, 0.0, _open)
		_wings[s].rotation = Vector3(-flap, side * lerpf(0.1, PI * 0.5, _open), side * back)
		_wings[s].scale = Vector3(lerpf(0.55, 1.0, _open), 1.0, lerpf(0.55, 1.0, _open))
	# one leg up when she has had enough
	_tuck = move_toward(_tuck, 0.3 * float(what == "one_leg"), delta)
	_tip = move_toward(_tip, tip, delta * TIP_RATE)
	_tilt.rotation = Vector3(_tip, 0.0, sin(_time * 2.3) * 0.04)
	# bending down is from the hip, on legs that stay where they are
	_bend = move_toward(_bend, float(what == "low"), delta * 6.0)
	_tilt.position = (HIP - _tilt.basis * HIP) * _bend
	for leg in _legs:
		var back := Basis(Vector3.RIGHT, -_tip * _bend)
		leg.basis = back
		leg.position = HIP - back * HIP
	_legs[0].position.y += _tuck


## Where a point on her standing still, such as her beak, is now.
func where(point: Vector3) -> Vector3:
	return transform * (_tilt.transform * point)


func _build() -> void:
	var mat := SkinMesh.material(false)
	var back := func(p: Vector3, n: Vector3) -> Color:
		var c := WHITE.lerp(MANTLE, smoothstep(0.1, 0.45, n.y) * smoothstep(-0.35, -0.1, p.z))
		return c.lerp(TIPS, smoothstep(0.95, 1.02, p.z))
	SkinMesh.part(_tilt, SkinMesh.loft(BODY, back), mat)
	SkinMesh.part(_tilt, SkinMesh.loft(HEAD, _plain(WHITE)), mat)
	var bill := func(p: Vector3, _n: Vector3) -> Color:
		var spot := Vector2(p.z + 1.2, p.y - 1.93).length()
		return SPOT.lerp(BEAK, smoothstep(0.05, 0.075, spot))
	SkinMesh.part(_tilt, SkinMesh.loft(BILL, bill), mat)
	var wing := func(p: Vector3, n: Vector3) -> Color:
		var top := WHITE.lerp(MANTLE, smoothstep(-0.1, 0.2, n.y))
		return top.lerp(TIPS, smoothstep(1.35, 1.5, p.z))
	for side: float in [-1.0, 1.0]:
		_ball(0.045, Vector3(side * 0.185, 2.1, -0.68), BEAK)
		_ball(0.026, Vector3(side * 0.217, 2.105, -0.695), TIPS)
		# the brow that makes her look as she does
		var brow := _box(Vector3(0.05, 0.025, 0.17), Vector3(side * 0.2, 2.155, -0.68), MANTLE)
		brow.rotation = Vector3(-0.35, 0.0, side * -0.3)
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.3, 1.45, -0.1)
		_tilt.add_child(arm)
		_wings.append(arm)
		SkinMesh.part(arm, SkinMesh.loft(WING, wing), mat)
		var leg := Node3D.new()
		leg.position.x = 0.0
		_tilt.add_child(leg)
		_legs.append(leg)
		var x := 0.0 if side > 0.0 else -0.24
		_box(Vector3(0.07, LEG_Y, 0.07), Vector3(x, LEG_Y * 0.5, 0.0), LEG, leg)
		_box(Vector3(0.28, 0.03, 0.34), Vector3(x, 0.02, -0.12), LEG, leg)


static func _plain(col: Color) -> Callable:
	return func(_p: Vector3, _n: Vector3) -> Color: return col


func _ball(r: float, at: Vector3, col: Color) -> void:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	SkinMesh.part(_tilt, m, SkinMesh.flat(col, 0.3)).position = at


func _box(size: Vector3, at: Vector3, col: Color, on: Node3D = null) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	var mi := SkinMesh.part(on if on != null else _tilt, m, SkinMesh.flat(col))
	mi.position = at
	return mi
