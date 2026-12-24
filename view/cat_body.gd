class_name CatBody
extends Node3D
## Tofu, sculpted sitting: a pear of a body, straight front legs, a round
## flat face with wide cheeks, almond eyes and big ears, from Santtu's
## photos. White below, ginger and grey above, ringed tail, pink harness.
## Set `gaze`, `wary` and `wash` and call `tick`. Feet at y 0, nose -z.

const WHITE := Color("#f8f3ea")
const SHADE := Color("#e6dccd")
const GINGER := Color("#d3a06f")
const GREY := Color("#7b6f68")
const PINK := Color("#ea3a94")
const BLACK := Color("#1d1a1e")
const NOSE := Color("#e39a94")
const EAR_PINK := Color("#e8b5a4")
const IRIS := Color("#b9ba52")

## Rings, seat to neck: [z, y, half width, half depth].
const TORSO: Array[Vector4] = [
	Vector4(0.045, 0.002, 0.05, 0.07),
	Vector4(0.045, 0.02, 0.1, 0.12),
	Vector4(0.04, 0.08, 0.108, 0.12),
	Vector4(0.016, 0.155, 0.087, 0.094),
	Vector4(-0.01, 0.22, 0.067, 0.072),
	Vector4(-0.026, 0.275, 0.056, 0.058),
	Vector4(-0.032, 0.315, 0.03, 0.03),
]
## Nape to face: wider than deep, and flat in front.
const HEAD: Array[Vector4] = [
	Vector4(0.074, 0.002, 0.004, 0.004),
	Vector4(0.06, 0.002, 0.048, 0.044),
	Vector4(0.02, 0.004, 0.084, 0.07),
	Vector4(-0.022, 0.0, 0.092, 0.072),
	Vector4(-0.052, -0.006, 0.076, 0.056),
	Vector4(-0.07, -0.012, 0.046, 0.034),
	Vector4(-0.077, -0.014, 0.004, 0.004),
]
const HAUNCH: Array[Vector4] = [
	Vector4(0.1, 0.065, 0.004, 0.004),
	Vector4(0.085, 0.066, 0.03, 0.045),
	Vector4(0.03, 0.07, 0.042, 0.068),
	Vector4(-0.03, 0.05, 0.034, 0.05),
	Vector4(-0.075, 0.022, 0.024, 0.02),
	Vector4(-0.1, 0.016, 0.004, 0.004),
]
const EAR: Array[Vector4] = [
	Vector4(0.0, -0.02, 0.04, 0.02),
	Vector4(0.0, 0.005, 0.038, 0.016),
	Vector4(0.0, 0.04, 0.021, 0.01),
	Vector4(0.0, 0.066, 0.007, 0.005),
	Vector4(0.0, 0.074, 0.002, 0.002),
]
const EAR_IN: Array[Vector4] = [
	Vector4(-0.012, 0.0, 0.024, 0.008),
	Vector4(-0.011, 0.02, 0.022, 0.007),
	Vector4(-0.008, 0.042, 0.012, 0.005),
	Vector4(-0.005, 0.058, 0.002, 0.002),
]
const FORELEG: Array[Vector4] = [
	Vector4(-0.05, 0.19, 0.01, 0.01),
	Vector4(-0.056, 0.165, 0.032, 0.036),
	Vector4(-0.072, 0.09, 0.024, 0.026),
	Vector4(-0.08, 0.03, 0.021, 0.022),
	Vector4(-0.084, 0.004, 0.018, 0.02),
]
const PAW: Array[Vector4] = [
	Vector4(-0.055, 0.014, 0.004, 0.004),
	Vector4(-0.065, 0.015, 0.022, 0.015),
	Vector4(-0.098, 0.015, 0.027, 0.016),
	Vector4(-0.116, 0.012, 0.018, 0.011),
	Vector4(-0.121, 0.012, 0.003, 0.003),
]
const SHOULDER := Vector3(0.0, 0.17, -0.056)
const HEAD_AT := Vector3(0.0, 0.352, -0.05)
const EAR_AT := Vector3(0.054, 0.052, 0.006)
const EYE_AT := Vector3(0.036, 0.007, -0.0715)
const TAIL_AT := Vector3(0.02, 0.021, 0.14)
const TAIL_LINKS := 7
const TAIL_LINK := 0.062
const TAIL_WRAP := 0.42  # rad a link: round her side to her toes

## Where she looks, rad from her nose: x left, y up.
var reach := 0.0  # 0-1, a paw put out at something breakable
var gaze := Vector2.ZERO
var wary := 0.0  # 0-1: ears flat, leaning away, tail lashing
var wash := 0.0  # 0-1: licking her shoulder

var head: Node3D
var ears: Array[Node3D] = []
var eyes: Array[Node3D] = []
var tail: Array[Node3D] = []
var _torso: Node3D
var _time := 0.0
var _paw: Node3D
var _skin := SkinMesh.fur_material(false)


func _init() -> void:
	_torso = _joint(self, Vector3.ZERO)
	_part(_torso, SkinMesh.loft(TORSO, _coat, 0.0, _ruff))
	for side: float in [-1.0, 1.0]:
		var out := Vector3(side, 1.0, 1.0)
		var white := func(_p: Vector3, n: Vector3) -> Color:
			return WHITE.lerp(SHADE, smoothstep(0.2, -0.8, n.y))
		_part(self, SkinMesh.loft(HAUNCH, _haunch, 0.0, _short), Vector3(0.078, 0.0, 0.0) * out)
		var leg := Node3D.new()
		leg.position = Vector3(0.034, 0.0, 0.0) * out + SHOULDER
		add_child(leg)
		_part(leg, SkinMesh.loft(FORELEG, white), -SHOULDER)
		_part(leg, SkinMesh.loft(PAW, white), -SHOULDER)
		_paw = leg
	head = _joint(self, HEAD_AT)
	_part(head, SkinMesh.loft(HEAD, _face, 0.0, _cheek))
	_features()
	_make_tail()
	tick(0.0)


static func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	return n


func _part(parent: Node3D, mesh: Mesh, at := Vector3.ZERO, mat: Material = null) -> MeshInstance3D:
	var mi := SkinMesh.part(parent, mesh, mat if mat != null else _skin)
	mi.position = at
	return mi


## A ball squashed to `size` (half extents).
func _bead(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 28
	ball.rings = 14
	var mi := _part(parent, ball, at, mat)
	mi.scale = size
	return mi


## Ginger with grey in it.
static func _patch(a: float, b: float) -> Color:
	var blot := sin(a * 31.0 + 0.6) + sin(b * 37.0 + a * 13.0 + 1.0)
	return GINGER.lerp(GREY, smoothstep(0.25, 0.6, blot))


static func _coat(p: Vector3, n: Vector3) -> Color:
	var col := WHITE.lerp(SHADE, smoothstep(0.2, -0.8, n.y))
	var ragged := 0.12 * sin(p.y * 47.0) + 0.1 * sin(p.x * 60.0)
	col = col.lerp(_patch(p.y, p.x), smoothstep(-0.05, 0.2, n.z + ragged))
	# the harness: a strap round her, a bib down her chest, black piping
	var bib := lerpf(0.13, 0.17, smoothstep(0.0, 0.05, absf(p.x))) if n.z < 0.0 else 0.175
	var inside := minf(p.y - bib, 0.255 - p.y)
	col = col.lerp(BLACK, smoothstep(0.0, 0.004, inside))
	return col.lerp(PINK, smoothstep(0.008, 0.013, inside))


static func _haunch(p: Vector3, n: Vector3) -> Color:
	var col := WHITE.lerp(SHADE, smoothstep(0.2, -0.8, n.y))
	return col.lerp(_patch(p.z, 0.05), smoothstep(0.088, 0.108, p.y + p.z * 0.35))


## Grey on the crown, ginger at the temples and round the outside of the
## eyes, and a white blaze that widens into the cheeks and chin.
static func _face(p: Vector3, n: Vector3) -> Color:
	var col := WHITE.lerp(SHADE, smoothstep(0.0, -0.9, n.y))
	var side := absf(p.x)
	var blaze := lerpf(0.03, 0.003, smoothstep(-0.02, 0.05, p.y + maxf(0.0, p.z + 0.04)))
	var cap := smoothstep(blaze, blaze + 0.01, side)
	cap *= smoothstep(-0.012, 0.008, p.y + side * 0.12 - 0.004)
	var crown := smoothstep(0.05, 0.036, side) * smoothstep(0.02, 0.04, p.y)
	return col.lerp(GINGER.lerp(GREY, crown), cap)


static func _ruff(p: Vector3, n: Vector3) -> float:
	var bare := smoothstep(0.1, 0.11, p.y) * smoothstep(0.285, 0.275, p.y)
	return (0.007 + 0.009 * smoothstep(0.2, 0.28, p.y) * smoothstep(0.2, -0.5, n.z)) * (1.0 - bare)


static func _cheek(p: Vector3, _n: Vector3) -> float:
	var side := Vector3(absf(p.x), p.y, p.z)
	var bare := smoothstep(0.022, 0.04, side.distance_to(EYE_AT))
	bare *= smoothstep(-0.066, -0.05, p.z)
	return (0.005 + 0.012 * smoothstep(0.055, 0.08, side.x) * smoothstep(0.03, -0.01, p.y)) * bare


static func _short(_p: Vector3, _n: Vector3) -> float:
	return 0.007


func _features() -> void:
	var white := SkinMesh.flat(WHITE, 0.8)
	var ink := SkinMesh.flat(BLACK, 0.25)
	for side: float in [-1.0, 1.0]:
		var out := Vector3(side, 1.0, 1.0)
		_bead(head, Vector3(0.021, 0.016, 0.018), Vector3(0.0155, -0.029, -0.07) * out, white)
		var eye := _joint(head, EYE_AT * out)
		# set into the face, turned out with it, the outer corners raised
		eye.rotation = Vector3(0.12, -side * 0.42, side * 0.26)
		_bead(eye, Vector3(0.0205, 0.0145, 0.007), Vector3.ZERO, ink)
		var iris := SkinMesh.flat(IRIS, 0.15)
		_bead(eye, Vector3(0.0172, 0.0118, 0.007), Vector3(0.0, 0.0, -0.0018), iris)
		_bead(eye, Vector3(0.0055, 0.0105, 0.004), Vector3(0.0, 0.0, -0.0062), ink)
		_bead(eye, Vector3.ONE * 0.0026, Vector3(-0.005, 0.005, -0.0088), white)
		eyes.append(eye)
		var ear := _joint(head, EAR_AT * out)
		var color := func(_p: Vector3, _n: Vector3) -> Color: return GINGER.lerp(GREY, 0.45)
		_part(ear, SkinMesh.loft(EAR, color))
		_part(ear, SkinMesh.loft(EAR_IN, _pink))
		ears.append(ear)
		for k in 3:
			var hair := CylinderMesh.new()
			hair.top_radius = 0.0004
			hair.bottom_radius = 0.0011
			hair.height = 0.085
			hair.radial_segments = 4
			var whisker := _part(head, hair, Vector3.ZERO, white)
			var tilt := -side * (PI * 0.5 + 0.16 - k * 0.17)
			whisker.rotation = Vector3(0.0, -side * 0.25, tilt)
			var root := Vector3(0.022 * side, -0.026 - k * 0.005, -0.077)
			whisker.position = root + whisker.basis.y * 0.0425
	_bead(head, Vector3(0.017, 0.012, 0.014), Vector3(0.0, -0.045, -0.06), white)
	var nose := SkinMesh.flat(NOSE, 0.4)
	_bead(head, Vector3(0.0088, 0.0062, 0.006), Vector3(0.0, -0.0165, -0.085), nose)


static func _pink(_p: Vector3, _n: Vector3) -> Color:
	return EAR_PINK


func _make_tail() -> void:
	var parent := _joint(self, TAIL_AT)
	for i in TAIL_LINKS:
		var at := Vector3.ZERO if i == 0 else Vector3(0.0, 0.0, TAIL_LINK)
		var link := _joint(parent, at)
		var r := lerpf(0.027, 0.02, float(i) / TAIL_LINKS)
		var rings: Array[Vector4] = [
			Vector4(-0.014, 0.0, 0.004, 0.004),
			Vector4(-0.005, 0.0, r * 0.9, r * 0.9),
			Vector4(TAIL_LINK * 0.5, 0.0, r, r),
			Vector4(TAIL_LINK, 0.0, r * 0.93, r * 0.93),
			Vector4(TAIL_LINK + 0.018, 0.0, 0.004, 0.004),
		]
		var ringed := func(p: Vector3, _n: Vector3) -> Color:
			return GINGER.lerp(GREY, smoothstep(0.3, 0.7, sin(p.z / TAIL_LINK * PI)))
		_part(link, SkinMesh.loft(rings, ringed, 0.0, _short))
		tail.append(link)
		parent = link


func tick(dt: float) -> void:
	_paw.rotation.x = 1.15 * reach
	_time += dt
	var breath := 1.0 + sin(_time * 1.9) * 0.008
	_torso.scale = Vector3(breath, 1.0, breath)
	var lick := sin(_time * 8.0) * 0.13
	var turn := Vector2(clampf(gaze.x, -1.3, 1.3), clampf(gaze.y, -0.5, 0.5))
	turn = turn.lerp(Vector2(1.45, -0.55 + lick), wash)
	head.rotation = Vector3(turn.y, turn.x, -0.25 * wash)
	head.position = HEAD_AT + Vector3(-0.03 * wash, -0.02 * wash - 0.02 * wary, 0.03 * wary)
	# a slow blink now and then; eyes shut while she washes
	var beat := fposmod(_time * 0.17, 1.0)
	var lids := 1.0 - 0.9 * smoothstep(0.05, 0.02, absf(beat - 0.5))
	for eye in eyes:
		eye.scale.y = lerpf(lids, 0.12, wash) * (1.0 - 0.25 * wary)
	for i in ears.size():
		var side := -1.0 if i == 0 else 1.0
		var twitch := maxf(0.0, sin(_time * 1.3 + i * 2.2) - 0.96) * 6.0
		var flat := wary * 0.75
		ears[i].rotation = Vector3(-0.08, -side * (0.3 + flat), -side * (0.26 + flat + twitch))
	for i in tail.size():
		var lash := sin(_time * lerpf(1.6, 7.0, wary) - i * 0.6)
		var most := lerpf(0.05, 0.16, wary) * i / TAIL_LINKS
		tail[i].rotation.y = TAIL_WRAP * (1.35 if i < 4 else 0.85) + lash * most
	var tip := tail[tail.size() - 1]
	tip.rotation.x = -0.25 - 0.3 * maxf(0.0, sin(_time * 1.1))
