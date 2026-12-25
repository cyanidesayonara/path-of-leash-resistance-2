class_name GullBody
extends Node3D
## La Gavina's body: a gull taller than your human, her feet at the origin,
## her front at -z, and what she can do with it. GullView poses it by the
## sim, a film by its keys. Her feathers are GullPlumage's.

const ACTS: Array[String] = [
	"stand", "fly", "dive", "wings", "beat", "down", "winded", "one_leg", "low"
]
const WHITE := Color("#f4f3ee")
const DARK := Color("#23262c")
const BEAK := Color("#f0b02c")
const SPOT := Color("#d5402b")
const LEG := Color("#e2978c")
const LEG_Y := 0.95
const HIP := Vector3(0.0, LEG_Y, 0.0)
const STANCE := 0.13  # m, each foot from the middle
const SEAT := 0.52  # m, how far down she sits
const LEGS_OUT := 1.22  # rad
const NECK := Vector3(0.0, 1.62, -0.32)
const JAW := Vector3(0.0, 1.985, -0.8)
const EYE := Vector3(0.172, 2.098, -0.7)
const FOLD := 4.0  # 1/s, how fast the wings open
const TIP_RATE := 8.0  # rad/s
const BLINK_EVERY := 3.4  # s
## Rings [z, y, half width, half height], her front at -z, her feet at 0.
const BODY: Array[Vector4] = [
	Vector4(-0.55, 1.46, 0.001, 0.001),
	Vector4(-0.54, 1.46, 0.08, 0.08),
	Vector4(-0.5, 1.45, 0.17, 0.18),
	Vector4(-0.42, 1.41, 0.26, 0.27),
	Vector4(-0.27, 1.33, 0.345, 0.345),
	Vector4(0.0, 1.27, 0.4, 0.38),
	Vector4(0.35, 1.23, 0.36, 0.32),
	Vector4(0.7, 1.24, 0.23, 0.18),
	Vector4(0.95, 1.27, 0.11, 0.07),
	Vector4(1.04, 1.28, 0.01, 0.01),
]
const HEAD: Array[Vector4] = [
	Vector4(0.0, 1.28, 0.02, 0.02),
	Vector4(-0.05, 1.34, 0.3, 0.29),
	Vector4(-0.2, 1.47, 0.31, 0.3),
	Vector4(-0.32, 1.63, 0.255, 0.245),
	Vector4(-0.42, 1.8, 0.2, 0.195),
	Vector4(-0.5, 1.96, 0.195, 0.19),
	Vector4(-0.62, 2.05, 0.205, 0.19),
	Vector4(-0.75, 2.05, 0.165, 0.15),
	Vector4(-0.85, 2.02, 0.095, 0.085),
	Vector4(-0.89, 2.01, 0.01, 0.01),
]
const UPPER: Array[Vector4] = [
	Vector4(-0.76, 2.03, 0.02, 0.02),
	Vector4(-0.79, 2.03, 0.078, 0.066),
	Vector4(-0.95, 2.03, 0.062, 0.055),
	Vector4(-1.12, 2.02, 0.048, 0.05),
	Vector4(-1.25, 1.995, 0.037, 0.048),
	Vector4(-1.325, 1.945, 0.022, 0.03),
	Vector4(-1.345, 1.895, 0.004, 0.004),
]
## The lower half, from the jaw.
const LOWER: Array[Vector4] = [
	Vector4(0.03, -0.01, 0.01, 0.01),
	Vector4(0.0, -0.01, 0.066, 0.036),
	Vector4(-0.2, -0.02, 0.05, 0.034),
	Vector4(-0.35, -0.032, 0.041, 0.043),
	Vector4(-0.44, -0.02, 0.026, 0.024),
	Vector4(-0.5, -0.004, 0.004, 0.004),
]

var _plumage: GullPlumage
var _head: Node3D
var _jaw: Node3D
var _lids: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _tilt: Node3D
var _time := 0.0
var _open := 0.0
var _tip := 0.0
var _bend := 0.0
var _tuck := 0.0
var _sat := 0.0
var _gape := 0.0
var _look := 0.0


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
	var pace := 17.0 if hard else 6.5
	var reach := 0.75 if hard else 0.4
	var flap := sin(_time * pace) * reach + 0.08
	# the hands follow the arms
	var late := sin(_time * pace - 1.1) * reach * 0.8 - 0.1
	var tip := 0.0
	var gape := 0.0
	var look := 0.0
	match what:
		"dive":
			flap = 0.8
			late = -0.35
			tip = -0.9
			gape = 0.4
		"wings":
			gape = 0.45
		"beat":
			gape = 0.3
		"down":
			flap = -0.3 + sin(_time * 21.0) * 0.08
			late = 0.25
			tip = 0.4
			gape = 0.5
		"winded", "one_leg":
			tip = sin(_time * 5.0) * 0.05
			gape = 0.2 + 0.12 * sin(_time * 5.0)
		"low":
			tip = -1.22
		"stand":
			# a gull looks with one eye, then the other
			look = 0.34 * signf(sin(_time * 1.1)) * float(absf(sin(_time * 1.1)) > 0.55)
	_plumage.pose(_open, flap, late)
	_tip = move_toward(_tip, tip, delta * TIP_RATE)
	_tilt.rotation = Vector3(_tip, 0.0, sin(_time * 2.3) * 0.025)
	_bend = move_toward(_bend, float(what == "low"), delta * 6.0)
	_sat = move_toward(_sat, float(what == "down"), delta * 5.0)
	_tuck = move_toward(_tuck, float(what == "one_leg"), delta * 3.0)
	_legs_under()
	_look = move_toward(_look, look, delta * 5.0)
	_head.basis = Basis(Vector3.UP, _look)
	_head.position = NECK - _head.basis * NECK
	_gape = move_toward(_gape, gape, delta * 4.0)
	_jaw.rotation.x = -_gape
	var shut := 1.0 if fmod(_time, BLINK_EVERY) < 0.13 else (0.6 if what == "down" else 0.0)
	for lid in _lids:
		lid.position.y = lerpf(0.032, 0.002, shut)


## Bending down is from the hip, on legs that stay where they are; knocked
## down, she sits with them out in front; on one
## leg, that leg is under the middle of her, where the leash goes round it.
func _legs_under() -> void:
	_tilt.position = (HIP - _tilt.basis * HIP) * maxf(_bend, _sat) + Vector3.DOWN * SEAT * _sat
	_tilt.position.x -= STANCE * _tuck
	for i in 2:
		var side := 1.0 if i == 1 else -1.0
		var back := Basis(Vector3.RIGHT, -_tip * maxf(_bend, _sat) + LEGS_OUT * _sat)
		_legs[i].basis = back
		_legs[i].position = HIP - back * HIP + Vector3(side * STANCE, 0.0, 0.0)
	_legs[0].position.y += 0.36 * _tuck
	_feet[0].rotation.x = -1.1 * _tuck


## Where a point on her head standing still, such as her beak, is now.
func where(point: Vector3) -> Vector3:
	return transform * (_tilt.transform * (_head.transform * point))


func _build() -> void:
	_plumage = GullPlumage.new()
	_tilt.add_child(_plumage)
	_head = Node3D.new()
	_tilt.add_child(_head)
	var down := SkinMesh.fur_material(false, 0.02)
	down.set_shader_parameter("strand", 0.006)
	down.set_shader_parameter("clump", 0.045)
	var white := func(p: Vector3, n: Vector3) -> Color:
		var shade := smoothstep(0.2, -0.9, n.y) * 0.1
		return WHITE.darkened(shade + 0.03 * sin(p.z * 9.0) * sin(p.y * 7.0))
	var soft := func(p: Vector3, _n: Vector3) -> float: return 0.022 if p.z < 0.75 else 0.0
	SkinMesh.part(_tilt, SkinMesh.loft(BODY, white, 0.0, soft), down)
	var short := func(p: Vector3, _n: Vector3) -> float:
		return lerpf(0.022, 0.007, smoothstep(-0.35, -0.7, p.z))
	SkinMesh.part(_head, SkinMesh.loft(HEAD, white, 0.0, short, Vector3(0.0, -0.8, 0.5)), down)
	_bill()
	for side: float in [-1.0, 1.0]:
		_eye(side)
		_leg(side)


func _bill() -> void:
	var horn := SkinMesh.material(false)
	horn.roughness = 0.34
	var upper := func(p: Vector3, _n: Vector3) -> Color:
		var nostril := Vector2((p.z + 0.97) * 0.45, p.y - 2.045).length()
		var c := DARK.lerp(BEAK, smoothstep(0.008, 0.016, nostril))
		return c.lerp(BEAK.lightened(0.35), smoothstep(-1.29, -1.34, p.z))
	var bridge := func(p: Vector3, n: Vector3) -> Vector3:
		return p + n * 0.012 * exp(-pow(p.x / 0.02, 2.0)) * smoothstep(0.2, 0.9, n.y)
	SkinMesh.part(_head, Carved.skin(UPPER, 28, 8, bridge, upper), horn)
	_jaw = Node3D.new()
	_jaw.position = JAW
	_head.add_child(_jaw)
	var lower := func(p: Vector3, _n: Vector3) -> Color:
		var spot := Vector2(p.z + 0.36, (p.y + 0.045) * 1.1).length()
		return SPOT.lerp(BEAK, smoothstep(0.045, 0.06, spot))
	SkinMesh.part(_jaw, Carved.skin(LOWER, 28, 8, Callable(), lower), horn)
	# what a gape shows
	var tongue := SkinMesh.flat(SPOT.darkened(0.15), 0.5)
	Carved.ball(_jaw, Vector3(0.036, 0.012, 0.19), Vector3(0.0, 0.012, -0.2), tongue)


func _eye(side: float) -> void:
	var on := Node3D.new()
	on.position = Vector3(side * EYE.x, EYE.y, EYE.z)
	# out to the side and a little ahead: a gull glares at you
	on.basis = Basis.looking_at(Vector3(side * 0.86, 0.02, -0.5))
	_head.add_child(on)
	var wet := func(c: Color) -> StandardMaterial3D: return SkinMesh.flat(c, 0.12)
	var ring := SkinMesh.flat(SPOT, 0.5)
	Carved.ball(on, Vector3(0.054, 0.054, 0.022), Vector3(0.0, 0.0, 0.002), ring)
	var iris: StandardMaterial3D = wet.call(Color("#f1d768"))
	Carved.ball(on, Vector3(0.044, 0.044, 0.03), Vector3.ZERO, iris)
	var pupil: StandardMaterial3D = wet.call(Color("#101114"))
	Carved.ball(on, Vector3(0.021, 0.021, 0.012), Vector3(0.0, 0.0, -0.022), pupil)
	var glint := SkinMesh.flat(Color.WHITE)
	glint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	Carved.ball(on, Vector3.ONE * 0.006, Vector3(0.012, 0.014, -0.033), glint)
	Carved.weld(on)
	# the lid that makes her look as she does
	var lid := Node3D.new()
	lid.rotation.z = side * 0.32
	on.add_child(lid)
	var skin := SkinMesh.flat(Color("#c9ccca"), 0.8)
	var cap := Carved.ball(lid, Vector3(0.062, 0.036, 0.04), Vector3(0.0, 0.032, -0.004), skin)
	_lids.append(cap)


func _leg(side: float) -> void:
	var leg := Node3D.new()
	_tilt.add_child(leg)
	_legs.append(leg)
	var pink := SkinMesh.flat(LEG, 0.55)
	var knee := Vector3(0.0, 0.56, 0.07)
	var ankle := Vector3(0.0, 0.06, 0.02)
	var trousers := SkinMesh.flat(WHITE, 0.85)
	Carved.limb(leg, Vector3(0.0, 1.05, -0.02), Vector3(0.0, 0.76, 0.04), 0.13, 0.055, trousers)
	Carved.limb(leg, Vector3(0.0, 0.82, 0.03), knee, 0.036, 0.03, pink)
	Carved.ball(leg, Vector3(0.043, 0.05, 0.045), knee, pink)
	Carved.limb(leg, knee, ankle, 0.029, 0.027, pink)
	var foot := Node3D.new()
	foot.position = ankle
	leg.add_child(foot)
	_feet.append(foot)
	var claw := SkinMesh.flat(DARK, 0.4)
	var tips: Array[Vector3] = [Vector3.ZERO]
	for i in 3:
		var a := (i - 1) * 0.5 + side * 0.08
		var span := 0.36 if i == 1 else 0.32
		var tip := Vector3(sin(a) * span, -0.043, -cos(a) * span)
		tips.append(tip)
		Carved.limb(foot, Vector3(0.0, -0.02, 0.0), tip, 0.027, 0.014, pink)
		Carved.limb(foot, tip, tip + tip.normalized() * 0.035, 0.012, 0.003, claw)
	Carved.limb(foot, Vector3(0, 0.0, 0.0), Vector3(0.0, -0.035, 0.09), 0.02, 0.01, pink)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in [1, 2]:
		var a: Vector3 = tips[i]
		var b: Vector3 = tips[i + 1]
		var mid := (a + b) * 0.43  # the web is cut in between the toes
		for tri: Array in [
			[Vector3(0, -0.018, 0), a * 0.96, mid], [Vector3(0, -0.018, 0), mid, b * 0.96]
		]:
			for p: Vector3 in tri:
				st.set_normal(Vector3.UP)
				st.add_vertex(p)
	var web := MeshInstance3D.new()
	web.mesh = st.commit()
	var thin := SkinMesh.flat(LEG.lightened(0.12), 0.6)
	thin.cull_mode = BaseMaterial3D.CULL_DISABLED
	web.material_override = thin
	foot.add_child(web)
	Carved.weld(foot)
	Carved.weld(leg)
