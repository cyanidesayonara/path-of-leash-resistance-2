class_name CatBody
extends Node3D
## Tofu, from Santtu's photos: white below, ginger and charcoal above, a
## ringed tail, a pink harness. Sculpted sitting, and curled up asleep, by
## tools/sculpt/cat.py. Set `gaze`, `wary`, `wash`, `reach` and `asleep` and
## call `tick`. Feet at y 0, nose -z.

const PEPPER := 0.08  # how unlike each other the hairs are
const SCULPT := preload("res://view/models/tofu.glb")
const EYEBALL := preload("res://view/shaders/cartoon_eye.gdshader")
const GINGER := Color("#d99b5f")
const GREY := Color("#6d625d")
const TIP := Color("#3a3432")
const LID := Color("#9c6a3c")
const LASH := Color("#2b211f")
const HAIR := Color("#fbf6ee")
const IRIS := Color("#8f9440")

const SHOULDER := Vector3(0.036, 0.172, -0.05)
const HEAD_AT := Vector3(0.0, 0.345, -0.052)
const EAR_AT := Vector3(0.051, 0.056, 0.004)
const EYE_AT := Vector3(0.0375, 0.006, -0.0595)
const EYE_R := 0.0235
const EYE_OUT := 0.3  # rad, how far the sockets turn out
const PUPIL_IN := 0.06  # rad, how far the pupils turn back in
const LID_OPEN := 0.95  # rad
const LID_SHUT := -0.46
const TAIL_AT := Vector3(0.02, 0.026, 0.13)
const TAIL_LINKS := 7
const TAIL_LINK := 0.062
const TAIL_WRAP := 0.42  # rad a link: round her side to her toes
## Asleep, her head is on her paws, turned to whoever is looking.
const YAWN := 1.5  # s
const SLEEP_AT := Vector3(-0.018, 0.066, -0.118)
const SLEEP_TURN := Vector3(-0.12, -0.75, -0.3)

static var _pieces: Dictionary[String, Mesh] = {}

## Where she looks, rad from her nose: x left, y up.
var reach := 0.0  # 0-1, a paw put out at something breakable
var gaze := Vector2.ZERO
var wary := 0.0  # 0-1: ears flat, leaning away, tail lashing
var wash := 0.0  # 0-1: licking her shoulder
var asleep := 0.0  # 0-1: curled up
var hiss := 0.0  # 0-1: her mouth wide open at somebody

var head: Node3D
var ears: Array[Node3D] = []
var eyes: Array[Node3D] = []
var tail: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _wet: Array[ShaderMaterial] = []
var _rim: MeshInstance3D
var _skull: MeshInstance3D
var _gape: MeshInstance3D
var _yawn := 0.0  # s left of one
var _slept := 0.0
var _sat: Node3D
var _curl: Node3D
var _torso: Node3D
var _time := 0.0
var _paw: Node3D
var _skin := SkinMesh.fur_material(false, PEPPER)


func _init() -> void:
	_sat = _joint(self, Vector3.ZERO)
	_torso = _joint(_sat, Vector3.ZERO)
	_part(_torso, piece("Body"), Vector3.ZERO, _skin)
	_part(_torso, piece("Vest"))
	for side: float in [-1.0, 1.0]:
		var leg := _joint(_sat, SHOULDER * Vector3(side, 1.0, 1.0))
		_part(leg, piece("Foreleg"), Vector3.ZERO, _skin)
		_paw = leg
	_curl = _joint(self, Vector3.ZERO)
	_part(_curl, piece("Curl"), Vector3.ZERO, _skin)
	_part(_curl, piece("CurlVest"))
	head = _joint(self, HEAD_AT)
	_skull = _part(head, piece("Head"), Vector3.ZERO, _skin)
	_gape = _part(head, piece("Gape"))
	_part(head, piece("Features"))
	_part(head, piece("RimLow"))
	_rim = _part(head, piece("RimTop"))
	_features()
	_make_tail()
	tick(0.0)


## A piece of the sculpt, its fur grown the first time it is wanted.
static func piece(what: String) -> Mesh:
	if _pieces.is_empty():
		var whole := SCULPT.instantiate()
		for mi: MeshInstance3D in whole.find_children("*", "MeshInstance3D", true, false):
			var plain := mi.mesh
			var furry := plain.surface_get_material(0).resource_name == "fur"
			_pieces[String(mi.name)] = SkinMesh.fleece(plain) if furry else _painted(plain)
		whole.free()
	return _pieces[what]


## Cloth, piping, nose and lips: their colors are the sculpt's own.
static func _painted(mesh: Mesh) -> Mesh:
	var gloss: Dictionary[String, float] = {
		"nose": 0.35, "gold": 0.3, "ink": 0.5, "lips": 0.6, "teeth": 0.3, "tongue": 0.35
	}
	for i in mesh.get_surface_count():
		var mat := SkinMesh.material(false)
		mat.roughness = gloss.get(mesh.surface_get_material(i).resource_name, 0.8)
		mesh.surface_set_material(i, mat)
	return mesh


static func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	return n


func _part(parent: Node3D, mesh: Mesh, at := Vector3.ZERO, mat: Material = null) -> MeshInstance3D:
	if mesh.has_meta("points"):
		mat = SkinMesh.coat(mesh, false, PEPPER)
	var mi := SkinMesh.part(parent, mesh, mat)
	mi.position = at
	return mi


func _features() -> void:
	for side: float in [-1.0, 1.0]:
		var out := Vector3(side, 1.0, 1.0)
		var eye := _joint(head, EYE_AT * out)
		# sunk into the face and turned out with it, the outer corners raised
		eye.basis = (
			Basis(Vector3.UP, -side * EYE_OUT)
			* Basis(Vector3.RIGHT, 0.1)
			* Basis(Vector3.BACK, side * 0.2)
		)
		var wet := ShaderMaterial.new()
		wet.shader = EYEBALL
		wet.set_shader_parameter("iris", IRIS)
		wet.set_shader_parameter("iris_size", 1.15)
		wet.set_shader_parameter("slit", 2.1)
		wet.set_shader_parameter("glint", Vector2(-0.24, 0.3))
		_part(eye, _ball(EYE_R, false), Vector3.ZERO, wet)
		_wet.append(wet)
		var lid := _joint(eye, Vector3.ZERO)
		_part(lid, _ball(EYE_R + 0.0008, true), Vector3.ZERO, SkinMesh.flat(LID, 0.8))
		var lash := TorusMesh.new()
		lash.inner_radius = EYE_R - 0.0025
		lash.outer_radius = EYE_R + 0.0028
		lash.rings = 32
		lash.ring_segments = 8
		_part(lid, lash, Vector3.ZERO, SkinMesh.flat(LASH, 0.6))
		_lids.append(lid)
		eyes.append(eye)
		var ear := _joint(head, EAR_AT * out)
		_part(ear, piece("Ear"), Vector3.ZERO, _skin)
		ears.append(ear)
		_whiskers(side)


static func _ball(r: float, half: bool) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r if half else r * 2.0
	m.is_hemisphere = half
	m.radial_segments = 32
	m.rings = 10 if half else 20
	return m


func _whiskers(side: float) -> void:
	var white := SkinMesh.flat(HAIR, 0.8)
	for k in 4:
		var hair := CylinderMesh.new()
		hair.top_radius = 0.0002
		hair.bottom_radius = 0.0007
		hair.height = 0.075 - 0.008 * absf(k - 1.5)
		hair.radial_segments = 4
		var whisker := _part(head, hair, Vector3.ZERO, white)
		var tilt := -side * (PI * 0.5 - 0.14 + k * 0.13)
		whisker.rotation = Vector3(0.0, -side * 0.3, tilt)
		var root := Vector3(0.024 * side, -0.022 - k * 0.0042, -0.086 + 0.002 * k)
		whisker.position = root + whisker.basis.y * hair.height * 0.5


static func _bushy(_p: Vector3, _n: Vector3) -> float:
	return 0.013


func _make_tail() -> void:
	var parent := _joint(_sat, TAIL_AT)
	for i in TAIL_LINKS:
		var at := Vector3.ZERO if i == 0 else Vector3(0.0, 0.0, TAIL_LINK)
		var link := _joint(parent, at)
		var r := lerpf(0.023, 0.016, float(i) / TAIL_LINKS)
		var rings: Array[Vector4] = [
			Vector4(-0.014, 0.0, 0.004, 0.004),
			Vector4(-0.005, 0.0, r * 0.9, r * 0.9),
			Vector4(TAIL_LINK * 0.5, 0.0, r, r),
			Vector4(TAIL_LINK, 0.0, r * 0.93, r * 0.93),
			Vector4(TAIL_LINK + 0.018, 0.0, 0.004, 0.004),
		]
		var ringed := func(p: Vector3, _n: Vector3) -> Color:
			var u := (i + p.z / TAIL_LINK) / TAIL_LINKS  # from her seat to the tip
			var ring := smoothstep(-0.2, 0.5, sin(u * 34.0 + sin(p.x * 160.0) * 0.5))
			return GINGER.lerp(GREY, ring * 0.9).lerp(TIP, smoothstep(0.84, 0.93, u))
		_part(link, SkinMesh.loft(rings, ringed, 0.0, _bushy), Vector3.ZERO, _skin)
		tail.append(link)
		parent = link


func tick(dt: float) -> void:
	_time += dt
	_paw.rotation.x = 1.15 * reach
	var down := smoothstep(0.0, 1.0, asleep)
	var breath := 1.0 + sin(_time * 1.9) * 0.008
	_torso.scale = Vector3(breath, 1.0, breath)
	# one body for the other halfway, where both are low
	_sat.visible = asleep < 0.5
	_curl.visible = not _sat.visible
	_sat.scale.y = 1.0 - 0.5 * smoothstep(0.0, 0.5, asleep)
	var sigh := sin(_time * 1.15)
	_curl.scale = Vector3.ONE * (1.0 + sigh * 0.008) + Vector3.UP * sigh * 0.018
	_curl.scale.y *= 1.0 + 0.3 * smoothstep(1.0, 0.5, asleep)
	_open_mouth(dt)
	_turn_head(down, sigh)
	_look()
	for i in ears.size():
		var side := -1.0 if i == 0 else 1.0
		var twitch := maxf(0.0, sin(_time * 1.3 + i * 2.2) - 0.96) * 6.0
		var flat := wary * 0.75 + down * 0.16
		ears[i].rotation = Vector3(-0.12, -side * (0.3 + flat), -side * (0.3 + flat + twitch))
	for i in tail.size():
		var lash := sin(_time * lerpf(1.6, 7.0, wary) - i * 0.6)
		var most := lerpf(0.05, 0.16, wary) * i / TAIL_LINKS
		tail[i].rotation.y = TAIL_WRAP * (1.35 if i < 4 else 0.85) + lash * most
	var tip := tail[tail.size() - 1]
	tip.rotation.x = -0.25 - 0.3 * maxf(0.0, sin(_time * 1.1))


## She hisses at whoever asks for it, and yawns when she wakes.
func _open_mouth(dt: float) -> void:
	if _slept > 0.6 and asleep < 0.3:
		_yawn = YAWN
		_slept = 0.0
	_slept = maxf(_slept, asleep)
	_yawn = maxf(_yawn - dt, 0.0)
	var wide := maxf(hiss * (0.92 + 0.08 * sin(_time * 31.0)), sin(PI * _yawn / YAWN))
	_skull.set_blend_shape_value(0, wide)
	_gape.visible = wide > 0.02


func _turn_head(down: float, sigh: float) -> void:
	var lick := sin(_time * 8.0) * 0.13
	var turn := Vector2(clampf(gaze.x, -1.3, 1.3), clampf(gaze.y, -0.5, 0.5))
	turn = turn.lerp(Vector2(1.45, -0.55 + lick), wash)
	var up := Vector3(turn.y, turn.x, -0.25 * wash)
	head.rotation = up.lerp(SLEEP_TURN + Vector3(sigh * 0.012, 0.0, 0.0), down)
	var at := HEAD_AT + Vector3(-0.03 * wash, -0.02 * wash - 0.02 * wary, 0.03 * wary)
	head.position = at.lerp(SLEEP_AT + Vector3.UP * sigh * 0.0015, down)


## Eyes first: what her head has not turned to yet, they have. A slow blink
## now and then; shut while she washes or sleeps, wide when she is wary.
func _look() -> void:
	var beat := fposmod(_time * 0.17, 1.0)
	var shut := 0.95 * smoothstep(0.05, 0.02, absf(beat - 0.5))
	shut = maxf(maxf(shut, wash), maxf(asleep, sin(PI * _yawn / YAWN)))
	shut = maxf(shut, 0.2 * (1.0 - wary) + 0.16 * hiss)  # not much is worth the whole eye
	_rim.visible = shut < 0.75
	for i in _lids.size():
		var side := -1.0 if i == 0 else 1.0
		var slant := side * (0.1 + 0.3 * hiss)
		_lids[i].rotation = Vector3(lerpf(LID_OPEN, LID_SHUT, shut), 0.0, slant * (1.0 - shut))
		var to := Vector2(-gaze.x - head.rotation.y * -1.0, gaze.y - head.rotation.x)
		to = to.clamp(Vector2(-0.3, -0.2), Vector2(0.3, 0.2)) * (1.0 - wash)
		_wet[i].set_shader_parameter("gaze", to - Vector2(side * PUPIL_IN, 0.0))
		_wet[i].set_shader_parameter("pupil", lerpf(0.5, 0.75, wary))
