class_name HumanFace
extends Node3D
## The human's head (docs/specs/human-body.md, The face): the sculpted skull,
## hair and headphones, and what acts: eyes that look at things, lids, brows
## and a mouth. Set `want` and `gaze_at`, and call `tick`. 0 is the neck's
## top, facing -z. Drawing only.

const EYE := Vector3(0.06, 0.206, -0.122)
const EYE_R := 0.05
const LID_R := 0.0535
const BROW := Vector3(0.063, 0.279, -0.157)
const LID_OPEN := 0.95  # rad the upper lid tips back from half shut
const LID_SHUT := -0.5
const GAZE_SIDE := 0.55  # rad the eyes turn before the head must
const GAZE_UP := 0.42
const BLEND := 14.0  # 1/s, faster than a body: a face gets there first
const BLINK := 0.13  # s
const HAIR_STIFF := 130.0
const HAIR_DAMP := 11.0
const MODELS: Array[PackedScene] = [
	preload("res://view/models/human_head_0.glb"),
	preload("res://view/models/human_head_1.glb"),
]
const HAIR := preload("res://view/models/human_hair.glb")
## Which head brings which hair; the rest are pieces of HAIR.
const OWN_HAIR: Array[String] = ["mop", "bun"]
const RIM := 0.0056  # m, half as thick as a frame is
const LENS := Vector3(0.0635, 0.206, -0.181)
const FRAME := Color("#2b2430")
const FACE := preload("res://view/shaders/cartoon_face.gdshader")
const EYEBALL := preload("res://view/shaders/cartoon_eye.gdshader")

## What a face can do, each with where it rests: `lid` 0 wide open to 1 shut,
## `cheek` the lower lid's push up, `brow` -1 down to 1 up, `worry` the
## brows' slant (1 pleading, -1 cross), `cock` one brow over the other, then the
## mouth's shape.
const REST: Dictionary[String, float] = {
	"lid": 0.36,
	"cheek": 0.1,
	"brow": 0.0,
	"worry": -0.12,
	"cock": 0.0,
	"smile": 0.4,
	"open": 0.0,
	"wide": 1.0,
	"skew": 0.0,
	"grit": 0.0,
	"pupil": 0.27,
}

## Faces a film may ask for by name.
const EXPRESSIONS: Dictionary[String, Dictionary] = {
	"blank": {"lid": 0.4, "smile": 0.0, "worry": 0.0, "brow": 0.0},
	"smirk": {"lid": 0.4, "cheek": 0.5, "smile": 0.8, "skew": 0.7, "brow": 0.3},
	"grin": {"lid": 0.2, "cheek": 0.8, "smile": 1.0, "open": 0.45, "wide": 1.15, "brow": 0.6},
	"soft": {"lid": 0.22, "cheek": 0.4, "smile": 0.7, "worry": 0.45, "brow": 0.35, "pupil": 0.34},
	"hm": {"lid": 0.2, "smile": -0.1, "skew": -0.8, "brow": 0.5, "wide": 0.8, "worry": -0.1},
	"startled": {"lid": 0.0, "brow": 1.0, "open": 0.35, "wide": 0.6, "smile": 0.0, "pupil": 0.18},
	"panic": {"lid": 0.0, "brow": 1.0, "worry": 0.9, "open": 1.0, "wide": 0.95, "pupil": 0.13},
	"sorry": {"lid": 0.3, "brow": 0.5, "worry": 1.0, "smile": -0.6, "wide": 0.8},
	"asleep": {"lid": 1.0, "smile": 0.35, "open": 0.12, "brow": 0.2, "worry": 0.15},
	"pleased": {"lid": 0.3, "cheek": 0.3, "smile": 0.6, "brow": 0.2, "worry": 0.05},
	"easy": {"lid": 0.38, "smile": 0.3, "worry": 0.0},
	"sour": {"lid": 0.42, "brow": -0.5, "worry": -0.5, "smile": -0.35, "wide": 0.9},
	"fret": {"lid": 0.18, "brow": 0.35, "worry": 0.75, "smile": -0.15, "wide": 0.75},
	"laugh":
	{"lid": 0.86, "cheek": 1.0, "smile": 1.0, "open": 0.8, "wide": 1.2, "brow": 0.7, "worry": 0.25},
	"whistle": {"lid": 0.34, "smile": 0.0, "open": 0.14, "wide": 0.28, "brow": 0.5, "worry": 0.1},
	"yawn":
	{
		"lid": 0.93,
		"cheek": 0.4,
		"open": 1.0,
		"wide": 0.66,
		"smile": -0.1,
		"brow": 0.9,
		"worry": 0.5
	},
	"doubt": {"lid": 0.46, "cock": 1.0, "smile": -0.15, "skew": 0.9, "wide": 0.85},
	"cross": {"lid": 0.36, "cheek": 0.3, "brow": -0.9, "worry": -1.0, "smile": -0.7, "wide": 0.85},
	"sulk": {"lid": 0.55, "brow": -0.35, "worry": 0.35, "smile": -0.9, "wide": 0.72},
	"sigh": {"lid": 0.72, "brow": 0.3, "worry": 0.7, "smile": -0.4, "open": 0.13, "wide": 0.5},
	"disgust":
	{
		"lid": 0.58,
		"cheek": 0.7,
		"brow": -0.4,
		"worry": -0.4,
		"smile": -0.9,
		"skew": 1.0,
		"cock": 0.5
	},
	"wince":
	{
		"lid": 0.88,
		"cheek": 1.0,
		"brow": -0.5,
		"worry": 0.6,
		"open": 0.3,
		"grit": 1.0,
		"wide": 1.1,
		"smile": 0.0
	},
	"relief":
	{"lid": 0.8, "cheek": 0.5, "smile": 0.75, "open": 0.2, "wide": 0.8, "brow": 0.6, "worry": 0.7},
	"smitten":
	{"lid": 0.2, "cheek": 0.6, "smile": 1.0, "brow": 0.6, "worry": 0.75, "pupil": 0.4, "wide": 0.9},
	"awe":
	{"lid": 0.02, "brow": 0.8, "worry": 0.4, "open": 0.3, "wide": 0.7, "smile": 0.4, "pupil": 0.36},
}

## What each mood does to the face (REST for the rest).
const MOODS: Dictionary[HumanBody.Mood, Dictionary] = {
	HumanBody.Mood.STOP: {"lid": 0.38, "brow": 0.25, "smile": 0.05, "worry": 0.3},
	HumanBody.Mood.CALL: {"lid": 0.25, "brow": 0.35, "smile": 0.35},
	HumanBody.Mood.SELFIE:
	{"lid": 0.18, "cheek": 0.75, "brow": 0.7, "smile": 1.0, "open": 0.42, "wide": 1.15},
	HumanBody.Mood.SIGNAL:
	{"lid": 0.1, "brow": 0.6, "worry": 0.9, "smile": -0.5, "open": 0.12, "wide": 0.7},
	HumanBody.Mood.STUMBLE:
	{"lid": 0.0, "brow": 1.0, "worry": 0.6, "smile": -0.4, "open": 0.8, "wide": 0.8, "pupil": 0.17},
	HumanBody.Mood.FALLEN:
	{"lid": 0.15, "brow": 0.5, "worry": 1.0, "smile": -1.0, "open": 0.2, "wide": 0.9},
	HumanBody.Mood.WHIRL:
	{"lid": 0.0, "brow": 1.0, "worry": 0.8, "open": 1.0, "wide": 0.95, "smile": 0.2, "pupil": 0.14},
	HumanBody.Mood.FLUNG:
	{"lid": 0.0, "brow": 1.0, "worry": 1.0, "open": 1.0, "wide": 0.8, "smile": -0.5, "pupil": 0.14},
	HumanBody.Mood.SWIM:
	{"lid": 0.12, "brow": 0.7, "worry": 0.7, "smile": -0.15, "open": 0.1, "wide": 0.8},
	HumanBody.Mood.WARN: {"lid": 0.35, "brow": -0.6, "worry": -0.7, "smile": -0.45, "skew": 0.8},
	HumanBody.Mood.YANK:
	{
		"lid": 0.3,
		"cheek": 0.6,
		"brow": -0.8,
		"worry": -1.0,
		"smile": -0.2,
		"open": 0.35,
		"grit": 1.0,
		"wide": 1.2
	},
}

## Channels to move toward; what is missing rests.
var want: Dictionary[String, float] = {}
## What the eyes are on, in this head's own frame; INF for straight ahead.
var gaze_at := Vector3.INF
var talking := false

var _now: Dictionary[String, float] = REST.duplicate()
var _gaze := Vector2.ZERO
var _time := 0.0
var _blink := 0.0
var _next_blink := 1.7
var _skin: ShaderMaterial
var _balls: Array[ShaderMaterial] = []
var _lids: Array[Node3D] = []
var _low_lids: Array[Node3D] = []
var _brows: Array[Node3D] = []
var _hair: Node3D
var _swing := Vector2.ZERO
var _swing_rate := Vector2.ZERO
var _was := Vector2.ZERO


func build(k: Dictionary) -> void:
	var paints: Dictionary[String, Material] = {
		"hair": HumanWear.worn(HumanBody.color_of(k, "hair"), HumanWear.HAIR),
		"cans": HumanBody.paint(HumanBody.color_of(k, "cans"), 0.35, 0.3),
		"cushion": HumanBody.paint(HumanBody.color_of(k, "cans").darkened(0.3), 0.8, 0.1),
		"accent": HumanBody.paint(HumanBody.color_of(k, "reel"), 0.4, 0.3),
	}
	_skin = ShaderMaterial.new()
	_skin.shader = FACE
	_skin.set_shader_parameter("skin", HumanBody.color_of(k, "skin"))
	paints["skin"] = _skin
	var which: int = k["face"]
	var parts := HumanBody.parts_of(MODELS[which], paints)
	add_child(parts["Face"])
	_hair = Node3D.new()
	add_child(_hair)
	var style: String = k["hair_style"]
	if OWN_HAIR.find(style) == which:
		_hair.add_child(parts["Hair"])
	else:
		parts["Hair"].free()
		_other_hair(style, paints)
	add_child(parts["Cans"])
	var lid_paint := HumanBody.paint(HumanBody.color_of(k, "skin").darkened(0.07), 0.6, 0.2)
	var lash := HumanBody.paint(HumanBody.color_of(k, "hair").darkened(0.45), 0.7, 0.0)
	for side: float in [-1.0, 1.0]:
		var brow: MeshInstance3D = parts["Brow"].duplicate()
		var tilt := Node3D.new()
		brow.scale = Vector3(side, 1.0, 1.0)
		tilt.add_child(brow)
		add_child(tilt)
		_brows.append(tilt)
		_eye(side, k, lid_paint, lash)
	parts["Brow"].free()
	var glasses: int = k["glasses"]
	if glasses > 0:
		_glasses(glasses == 2)
	tick(0.0)


## Hair that is not this head's own: the other head's, one of the styles, or
## none at all.
func _other_hair(style: String, paints: Dictionary[String, Material]) -> void:
	var own := OWN_HAIR.find(style)
	var piece := "Hair" if own >= 0 else style.capitalize()
	var pieces := HumanBody.parts_of(MODELS[own] if own >= 0 else HAIR, paints)
	for label in pieces:
		if label == piece:
			_hair.add_child(pieces[label])
		else:
			pieces[label].free()


func _glasses(square: bool) -> void:
	var paint := HumanBody.paint(FRAME, 0.35, 0.3)
	for side: float in [-1.0, 1.0]:
		var at := LENS * Vector3(side, 1.0, 1.0)
		var rim := TorusMesh.new()
		rim.inner_radius = EYE_R + 0.001
		rim.outer_radius = rim.inner_radius + RIM * 2.0
		rim.rings = 4 if square else 28
		rim.ring_segments = 8
		var ring := _bar(rim, paint, at)
		ring.rotation = Vector3(PI * 0.5, 0.0, side * 0.12)
		if square:  # four corners, turned to stand on a side
			ring.basis = ring.basis * Basis(Vector3.UP, PI * 0.25)
			ring.scale *= 1.24
		_rod(
			paint,
			at + Vector3(side * (EYE_R + RIM), 0.012, 0.0),
			Vector3(side * 0.176, 0.216, -0.02)
		)
	var inner := LENS - Vector3(EYE_R + RIM * 0.4, -0.012, 0.0)
	_rod(paint, inner * Vector3(-1.0, 1.0, 1.0), inner)


func _rod(paint: Material, from: Vector3, to: Vector3) -> void:
	var rod := CylinderMesh.new()
	rod.top_radius = RIM
	rod.bottom_radius = RIM
	rod.height = from.distance_to(to)
	rod.radial_segments = 8
	rod.rings = 1
	var bar := _bar(rod, paint, Vector3.ZERO)
	DogBody.hang(bar, from, to)
	bar.position = (from + to) * 0.5


func _bar(mesh: PrimitiveMesh, paint: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = paint
	mi.position = at
	add_child(mi)
	return mi


func _eye(side: float, k: Dictionary, skin: Material, lash: Material) -> void:
	var socket := Node3D.new()
	socket.position = EYE * Vector3(side, 1.0, 1.0)
	add_child(socket)
	var ball := MeshInstance3D.new()
	ball.mesh = _dome(EYE_R, false)
	var wet := ShaderMaterial.new()
	wet.shader = EYEBALL
	wet.set_shader_parameter("iris", HumanBody.color_of(k, "iris"))
	ball.material_override = wet
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	socket.add_child(ball)
	_balls.append(wet)
	for up: bool in [true, false]:
		var lid := Node3D.new()
		socket.add_child(lid)
		var shell := MeshInstance3D.new()
		shell.mesh = _dome(LID_R if up else LID_R - 0.0008, true)
		shell.material_override = skin
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lid.add_child(shell)
		var rim := TorusMesh.new()
		rim.inner_radius = LID_R - 0.0035
		rim.outer_radius = LID_R + (0.0032 if up else 0.0012)
		rim.rings = 32
		rim.ring_segments = 8
		var edge := MeshInstance3D.new()
		edge.mesh = rim
		edge.material_override = lash if up else skin
		edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lid.add_child(edge)
		if up:
			_lids.append(lid)
		else:
			shell.rotation.x = PI
			_low_lids.append(lid)


static func _dome(r: float, half: bool) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r if half else r * 2.0
	m.is_hemisphere = half
	m.radial_segments = 32
	m.rings = 10 if half else 20
	return m


## How shut the eyes are, 0-1, and how open the mouth: for checks.
func lids() -> float:
	return maxf(_now["lid"], _blink)


func mouth_open() -> float:
	return _now["open"]


func gaze() -> Vector2:
	return _gaze


func tick(dt: float) -> void:
	_time += dt
	var k := 1.0 - exp(-BLEND * dt)
	for c: String in REST:
		var goal: float = want.get(c, REST[c])
		if talking and c == "open":  # syllables, not a metronome
			goal = maxf(0.0, sin(_time * 17.0) * 0.4 + sin(_time * 7.3) * 0.35) * 0.8
		_now[c] = lerpf(_now[c], goal, k)
	_next_blink -= dt
	if _next_blink < -BLINK:
		_next_blink = 2.2 + 1.9 * (sin(_time * 7.7) + 1.0)
	_blink = 1.0 if _next_blink < 0.0 else 0.0
	_look(dt)
	for i in 2:
		_set_side(i, -1.0 if i == 0 else 1.0)
	for c: String in ["smile", "open", "wide", "skew", "grit"]:
		_skin.set_shader_parameter(c, _now[c])
	_sway(dt)


func _look(dt: float) -> void:
	var to := Vector2.ZERO
	if gaze_at.is_finite():
		var d := gaze_at - EYE * Vector3(0.0, 1.0, 1.0)
		to = Vector2(atan2(d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	to = Vector2(clampf(to.x, -GAZE_SIDE, GAZE_SIDE), clampf(to.y, -GAZE_UP, GAZE_UP))
	# eyes jump: they do not glide
	_gaze = _gaze.lerp(to, 1.0 - exp(-32.0 * dt))
	var dart := Vector2(sin(_time * 1.9) * sin(_time * 0.7), sin(_time * 1.3)) * 0.02
	for ball in _balls:
		ball.set_shader_parameter("gaze", _gaze + dart)
		ball.set_shader_parameter("pupil", _now["pupil"])


func _set_side(i: int, side: float) -> void:
	# the upper lid rides on the eye as it looks down
	var follow := _gaze.y * 0.55
	var shut := lerpf(LID_OPEN, LID_SHUT, _now["lid"]) + follow
	if _blink > 0.0:
		shut = LID_SHUT
	var worry := _now["worry"]
	_lids[i].rotation = Vector3(shut, 0.0, side * -0.22 * worry)
	_low_lids[i].rotation = Vector3(lerpf(-0.72, -0.12, _now["cheek"]) + follow * 0.5, 0.0, 0.0)
	var brow := _brows[i]
	var up := _now["brow"]
	up += _now["cock"] * (0.9 if side > 0.0 else -0.5)
	var lift := up * 0.022 - (0.004 if _blink > 0.0 else 0.0)
	brow.position = BROW * Vector3(side, 1.0, 1.0) + Vector3(0.0, lift, lift * 0.35)
	brow.rotation = Vector3(0.0, side * -0.34, side * -0.42 * worry)


## The hair arrives after the head does.
func _sway(dt: float) -> void:
	var now := Vector2(rotation.x, rotation.y)
	var kick := (now - _was) / dt if dt > 0.0 else Vector2.ZERO
	_was = now
	var left := minf(dt, 0.1)
	while left > 0.0:
		var h := minf(left, 0.01)
		_swing_rate += (-_swing * HAIR_STIFF - _swing_rate * HAIR_DAMP - kick * 3.0) * h
		_swing += _swing_rate * h
		left -= h
	_swing = _swing.limit_length(0.07)
	_hair.rotation = Vector3(_swing.x, _swing.y, 0.0)
