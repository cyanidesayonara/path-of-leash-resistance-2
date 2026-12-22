class_name HumanBody
extends Node3D
## The payload: an adult in a hoodie and headphones, a phone in one hand and
## the leash reel in the other (docs/specs/character-brief.md). Posed by code
## as DogBody is: set what they are doing and call `tick`. The feet are
## placed on the ground, the arms reach for the phone and the leash.
## Drawing only. Feet at y 0, facing -z.

enum Mood { WALK, STOP, CALL, SELFIE, SIGNAL, STUMBLE, FALLEN, WHIRL, FLUNG, WARN, YANK }

const HIP_Y := 0.85
const HIP_X := 0.088
const THIGH := 0.4
const SHANK := 0.385
const ANKLE_Y := 0.085
const SHOULDER := Vector3(0.158, 0.418, 0.004)  # from the hips
const UPPER := 0.255
const FOREARM := 0.235
const NECK := Vector3(0.0, 0.53, -0.012)
const REST_HAND := Vector3(0.3, 0.86, -0.05)  # the leash hand with no leash
const STRIDE := 1.4  # m a full cycle
const LIFT := 0.1
const BLEND := 9.0  # 1/s
const MOVING := 0.12  # m/s
const STRETCH := 1.3  # how far past its length an arm may reach (a toy's)

## The two players' humans: neither has looked up in years.
const LOOKS: Array[Dictionary] = [
	{
		"skin": Color("#e6b48e"),
		"hair": Color("#6b4026"),
		"pants": Color("#40455c"),
		"shoes": Color("#f2ede0"),
		"sole": Color("#d9583f"),
		"cans": Color("#2c2f38"),
		"reel": Color("#ffb020"),
		"bun": false,
	},
	{
		"skin": Color("#9c6644"),
		"hair": Color("#1f1719"),
		"pants": Color("#5a5148"),
		"shoes": Color("#e8c15a"),
		"sole": Color("#f1ece2"),
		"cans": Color("#ece6da"),
		"reel": Color("#1fc9b7"),
		"bun": true,
	},
]

## Rings: [z, y, half width, half depth], from the hips up.
const HOODIE: Array[Vector4] = [
	Vector4(0.0, -0.085, 0.02, 0.02),
	Vector4(0.0, -0.08, 0.146, 0.116),
	Vector4(0.0, -0.05, 0.164, 0.13),
	Vector4(-0.004, 0.06, 0.166, 0.134),
	Vector4(0.0, 0.2, 0.168, 0.128),
	Vector4(0.004, 0.34, 0.182, 0.124),
	Vector4(0.006, 0.43, 0.166, 0.11),
	Vector4(0.004, 0.495, 0.092, 0.084),
	Vector4(0.0, 0.52, 0.02, 0.02),
]
const HOOD: Array[Vector4] = [
	Vector4(0.03, 0.4, 0.02, 0.02),
	Vector4(0.05, 0.42, 0.09, 0.07),
	Vector4(0.045, 0.485, 0.118, 0.1),
	Vector4(0.02, 0.525, 0.1, 0.096),
	Vector4(0.01, 0.53, 0.07, 0.07),
]
const SKULL: Array[Vector4] = [
	Vector4(0.01, -0.04, 0.045, 0.045),
	Vector4(0.005, 0.02, 0.052, 0.056),
	Vector4(-0.012, 0.045, 0.078, 0.082),
	Vector4(-0.01, 0.09, 0.114, 0.118),
	Vector4(-0.004, 0.16, 0.13, 0.136),
	Vector4(0.002, 0.23, 0.122, 0.13),
	Vector4(0.006, 0.285, 0.078, 0.084),
	Vector4(0.006, 0.302, 0.01, 0.01),
]
const HAIR: Array[Vector4] = [
	Vector4(0.085, 0.07, 0.02, 0.02),
	Vector4(0.07, 0.1, 0.1, 0.07),
	Vector4(0.045, 0.16, 0.139, 0.106),
	Vector4(0.026, 0.215, 0.143, 0.128),
	Vector4(0.0, 0.26, 0.127, 0.134),
	Vector4(-0.004, 0.305, 0.082, 0.09),
	Vector4(-0.004, 0.325, 0.01, 0.01),
]
const SHOE: Array[Vector4] = [
	Vector4(0.085, -0.028, 0.01, 0.01),
	Vector4(0.074, -0.026, 0.04, 0.042),
	Vector4(0.02, -0.018, 0.05, 0.056),
	Vector4(-0.06, -0.034, 0.054, 0.042),
	Vector4(-0.13, -0.046, 0.05, 0.03),
	Vector4(-0.16, -0.05, 0.02, 0.014),
	Vector4(-0.164, -0.05, 0.004, 0.004),
]
const PHONE_SIZE := Vector3(0.076, 0.15, 0.012)
const SCREEN_SIZE := Vector3(0.066, 0.134, 0.004)

const CHANNELS: Array[String] = [
	"lean", "roll", "drop", "nod", "phone_x", "phone_y", "phone_z", "tip", "sit", "wild", "brow"
]

var mood := Mood.WALK
var speed := 0.0
var leash_hand := REST_HAND  # where the rope ends, in the body's own frame
var look := 0.0  # rad to whatever tugged at them, left positive
var strain := 0.0  # 0-1, how hard the leash pulls
var alert := false  # about to do something: the phone comes up
var eyes_up := false  # off the phone, for once
var seated := false  # on a sofa, in a film

var jacket: StandardMaterial3D
var screen: StandardMaterial3D
var torso: Node3D
var head: Node3D
var phone: Node3D
var reel: Node3D
var legs: Array[Array] = []  # left, right: thigh, shank, shoe
var arms: Array[Array] = []  # phone arm, leash arm: upper, fore, hand
var phase := 0.0

var _brows: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _pose: Dictionary[String, float] = {}
var _look := 0.0
var _time := 0.0


func build(color: Color, who := 0) -> void:
	var k := LOOKS[who % LOOKS.size()]
	jacket = SkinMesh.flat(color, 0.82)
	torso = _joint(self, Vector3.UP * HIP_Y)
	_part(torso, SkinMesh.loft(HOODIE, _plain), jacket)
	_part(torso, SkinMesh.loft(HOOD, _plain), jacket)
	var cream := SkinMesh.flat(Color("#efe8da"), 0.8)
	for side: float in [-1.0, 1.0]:
		var cord := _rod(torso, 0.0045, 0.13, cream)
		cord.position = Vector3(side * 0.035, 0.38, -0.122)
		cord.rotation = Vector3(0.1, 0.0, side * 0.08)
	var pocket := _bead(torso, Vector3(0.11, 0.06, 0.03), Vector3(0.0, 0.06, -0.118), jacket)
	pocket.name = "Pocket"
	_head(k)
	var pants := SkinMesh.flat(_color(k, "pants"), 0.85)
	_bead(torso, Vector3(0.15, 0.1, 0.115), Vector3(0.0, -0.075, 0.0), pants)
	for i in 2:
		legs.append(_leg(k, pants))
		arms.append(_arm(k))
	_things(k)
	var start := _want()
	for c in CHANNELS:
		_pose[c] = start.get(c, 0.0)
	tick(0.0)


static func _color(k: Dictionary, what: String) -> Color:
	var c: Color = k[what]
	return c


static func _plain(_p: Vector3, _n: Vector3) -> Color:
	return Color.WHITE


static func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	return n


static func _part(parent: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	return SkinMesh.part(parent, mesh, mat)


## A ball squashed to `size` (half extents).
static func _bead(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 28
	ball.rings = 14
	var mi := _part(parent, ball, mat)
	mi.position = at
	mi.scale = size
	return mi


static func _rod(parent: Node3D, r: float, span: float, mat: Material) -> MeshInstance3D:
	var rod := CylinderMesh.new()
	rod.top_radius = r
	rod.bottom_radius = r
	rod.height = span
	rod.radial_segments = 8
	rod.rings = 1
	return _part(parent, rod, mat)


static func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var kit := ToyMesh.new()
	kit.box(mat, size, Vector3.ZERO)
	var mi := _part(parent, kit.mesh(), null)
	mi.position = at
	return mi


func _head(k: Dictionary) -> void:
	head = _joint(torso, NECK)
	var skin := SkinMesh.flat(_color(k, "skin"), 0.65)
	var hair := SkinMesh.flat(_color(k, "hair"), 0.85)
	var ink := SkinMesh.flat(Color("#231c1e"), 0.3)
	var white := SkinMesh.flat(Color("#fbf7ee"), 0.4)
	_part(head, SkinMesh.loft(SKULL, _plain), skin)
	var brown := _color(k, "hair")
	var dye := func(_p: Vector3, _n: Vector3) -> Color: return brown
	var messy := func(_p: Vector3, n: Vector3) -> float: return 0.02 * smoothstep(-0.6, 0.0, n.y)
	var mop := SkinMesh.loft(HAIR, dye, 0.004, messy, Vector3(0.1, 0.2, 0.5))
	_part(head, mop, SkinMesh.fur_material(false))
	if k["bun"]:
		_bead(head, Vector3(0.062, 0.056, 0.058), Vector3(0.0, 0.33, 0.075), hair)
	_bead(head, Vector3(0.019, 0.022, 0.026), Vector3(0.0, 0.118, -0.138), skin)
	var mouth := _bead(head, Vector3(0.026, 0.005, 0.008), Vector3(0.0, 0.071, -0.112), ink)
	mouth.name = "Mouth"
	for side: float in [-1.0, 1.0]:
		var eye := _joint(head, Vector3(side * 0.048, 0.158, -0.114))
		eye.rotation.y = -side * 0.3
		_bead(eye, Vector3(0.026, 0.024, 0.017), Vector3.ZERO, white)
		_bead(eye, Vector3(0.0115, 0.0125, 0.006), Vector3(side * -0.003, -0.006, -0.0145), ink)
		# half shut, as eyes are that live on a phone
		var lid := _joint(eye, Vector3.ZERO)
		_bead(lid, Vector3(0.0285, 0.0165, 0.0195), Vector3(0.0, 0.0135, 0.0), skin)
		_lids.append(lid)
		var brow := _bead(head, Vector3(0.028, 0.0065, 0.008), Vector3.ZERO, hair)
		brow.position = Vector3(side * 0.05, 0.202, -0.126)
		_brows.append(brow)
	_headphones(SkinMesh.flat(_color(k, "cans"), 0.4), SkinMesh.flat(_color(k, "reel"), 0.5))


func _headphones(cans: Material, accent: Material) -> void:
	var kit := ToyMesh.new()
	var arc := PackedVector3Array()
	for i in 13:
		var a := PI * i / 12.0
		arc.append(Vector3(cos(a) * 0.153, 0.165 + sin(a) * 0.172, 0.012))
	kit.tube(cans, arc, 0.0125, 8)
	_part(head, kit.mesh(), null)
	for side: float in [-1.0, 1.0]:
		_bead(head, Vector3(0.027, 0.05, 0.044), Vector3(side * 0.142, 0.152, 0.008), cans)
		_bead(head, Vector3(0.012, 0.026, 0.023), Vector3(side * 0.163, 0.152, 0.008), accent)


static func _bone(span: float, top: float, mid: float, foot: float) -> ArrayMesh:
	var rings: Array[Vector4] = [
		Vector4(0.0, top * 0.85, 0.004, 0.004),
		Vector4(0.0, top * 0.5, top * 0.82, top * 0.82),
		Vector4(0.0, 0.0, top, top),
		Vector4(0.0, -span * 0.55, mid, mid),
		Vector4(0.0, -span, foot, foot),
		Vector4(0.0, -span - foot * 0.6, foot * 0.75, foot * 0.75),
		Vector4(0.0, -span - foot * 0.9, 0.004, 0.004),
	]
	return SkinMesh.loft(rings, _plain)


func _leg(k: Dictionary, pants: Material) -> Array[Node3D]:
	var out: Array[Node3D] = []
	out.append(_part(self, _bone(THIGH, 0.086, 0.076, 0.064), pants))
	out.append(_part(self, _bone(SHANK, 0.064, 0.062, 0.053), pants))
	var shoe := _joint(self, Vector3.ZERO)
	_part(shoe, SkinMesh.loft(SHOE, _plain), SkinMesh.flat(_color(k, "shoes"), 0.6))
	var sole := SkinMesh.flat(_color(k, "sole"), 0.7)
	_bead(shoe, Vector3(0.056, 0.014, 0.123), Vector3(0.0, -0.07, -0.038), sole)
	out.append(shoe)
	return out


func _arm(k: Dictionary) -> Array[Node3D]:
	var out: Array[Node3D] = []
	out.append(_part(self, _bone(UPPER, 0.066, 0.057, 0.052), jacket))
	out.append(_part(self, _bone(FOREARM, 0.052, 0.051, 0.043), jacket))
	var hand := _joint(self, Vector3.ZERO)
	var skin := SkinMesh.flat(_color(k, "skin"), 0.65)
	_bead(hand, Vector3(0.036, 0.044, 0.04), Vector3.ZERO, skin)
	_bead(hand, Vector3(0.012, 0.026, 0.013), Vector3(0.025, 0.02, -0.02), skin)
	out.append(hand)
	return out


func _things(k: Dictionary) -> void:
	phone = _joint(self, Vector3.ZERO)
	_box(phone, PHONE_SIZE, Vector3.ZERO, SkinMesh.flat(Color("#22242b"), 0.35))
	screen = SkinMesh.flat(Color("#e8eef2"), 0.2)
	screen.emission_enabled = true
	screen.emission = Color("#b8dcff")
	screen.emission_energy_multiplier = 0.65
	_box(phone, SCREEN_SIZE, Vector3(0.0, 0.0, 0.0065), screen)
	reel = _joint(self, Vector3.ZERO)
	_bead(reel, Vector3(0.029, 0.052, 0.064), Vector3(0.0, -0.045, -0.02), _dark())
	var disc := SkinMesh.flat(_color(k, "reel"), 0.5)
	_bead(reel, Vector3(0.034, 0.03, 0.036), Vector3(0.0, -0.045, -0.02), disc)


static func _dark() -> StandardMaterial3D:
	return SkinMesh.flat(Color("#2b2f38"), 0.45)


func tick(dt: float, went := -1.0) -> void:
	_time += dt
	var gone := went if went >= 0.0 else speed * dt
	if speed > MOVING:
		phase = fposmod(phase + gone / (STRIDE * clampf(speed / 1.3, 0.55, 1.5)), 1.0)
	var want := _want()
	var k := 1.0 - exp(-BLEND * dt)
	for c in CHANNELS:
		var goal: float = want.get(c, 0.0)
		_pose[c] = lerpf(_pose[c], goal, k)
	var bothered := mood == Mood.WARN or mood == Mood.YANK or eyes_up
	_look = lerpf(_look, clampf(look, -1.2, 1.2) if bothered else 0.0, k)
	_set_torso()
	_set_legs()
	_set_arms()
	_set_face()


## Where each part of the pose is heading: phone_* is the phone hand's place,
## `nod` the head's pitch (down is negative), `tip` the phone's.
func _want() -> Dictionary[String, float]:
	var w: Dictionary[String, float] = {"lean": -0.04, "nod": -0.42, "tip": -0.62}
	var at := Vector3(-0.055, 1.17, -0.33)
	match mood:
		Mood.STOP:
			w.merge({"lean": -0.16, "nod": -0.6}, true)
			at = Vector3(-0.04, 1.15, -0.31)
		Mood.CALL:
			w.merge({"lean": 0.02, "nod": 0.0, "tip": 0.0}, true)
			at = Vector3(-0.185, 1.5, -0.03)
		Mood.SELFIE:
			w.merge({"lean": 0.1, "nod": 0.2, "tip": 0.35, "brow": 0.8}, true)
			at = Vector3(-0.2, 1.68, -0.42)
		Mood.SIGNAL:
			w.merge({"lean": 0.08, "nod": 0.5, "tip": 0.9, "brow": 0.6}, true)
			at = Vector3(-0.2, 1.86, -0.1)
		Mood.STUMBLE:
			w.merge({"lean": 0.42, "nod": 0.25, "wild": 0.55, "drop": 0.07, "brow": 1.0}, true)
			at = Vector3(-0.42, 1.45, -0.25)
		Mood.FALLEN:
			w.merge({"sit": 1.0, "lean": 0.12, "nod": -0.5, "brow": 1.0}, true)
			at = Vector3(-0.03, 0.56, -0.34)
		Mood.WHIRL, Mood.FLUNG:
			w.merge({"wild": 1.0, "nod": 0.25, "brow": 1.0, "lean": 0.1}, true)
			at = Vector3(-0.5, 1.5, -0.05)
		Mood.WARN:
			w.merge({"nod": -0.05, "lean": 0.05, "brow": -0.7}, true)
		Mood.YANK:
			w.merge({"nod": 0.0, "lean": 0.16, "drop": 0.05, "brow": -1.0}, true)
			at = Vector3(-0.16, 1.2, -0.27)
	if alert and mood == Mood.WALK:
		w["brow"] = 1.0
		w["nod"] = -0.2
		at.y += 0.12
	if eyes_up and mood == Mood.WALK:
		w.merge({"brow": 0.9, "nod": 0.06, "lean": 0.02, "tip": -1.0}, true)
		at.y -= 0.16
	if seated:
		w["lean"] = 0.1
	w["phone_x"] = at.x
	w["phone_y"] = at.y
	w["phone_z"] = at.z
	return w


func _set_torso() -> void:
	var go := clampf(speed / 1.4, 0.0, 1.3)
	var bob := cos(phase * TAU * 2.0) * 0.016 * go
	var breath := sin(_time * 1.8) * 0.003
	var y := lerpf(HIP_Y - _pose["drop"] + bob + breath, 0.135, _pose["sit"])
	# the leash pulls the shoulder round and over
	var away := Vector3(leash_hand.x, 0.0, leash_hand.z).normalized()
	var twist := atan2(-away.x, -away.z)
	twist = clampf(angle_difference(-1.4, twist) * 0.3, -0.55, 0.55)
	var sway := sin(phase * TAU) * 0.07 * go
	var pitch := _pose["lean"] - away.z * strain * -0.2
	torso.position = Vector3(sin(phase * TAU) * 0.012 * go, y, 0.0)
	torso.rotation = Vector3(pitch, twist + sway, -away.x * strain * 0.22)
	var calm := 1.0 - _pose["wild"]
	var idle := sin(_time * 0.6) * 0.05
	head.rotation = Vector3(
		_pose["nod"] - pitch * 0.4, _look - (twist + sway) * 0.8 * calm + idle, 0.0
	)


func _set_legs() -> void:
	var wild := _pose["wild"]
	var sit := _pose["sit"]
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var hip := torso.position + Vector3(side * HIP_X, -0.02, 0.0)
		var ankle := Vector3(side * (HIP_X + 0.012), ANKLE_Y, 0.02)
		var pitch := 0.0
		if speed > MOVING and wild < 0.5:
			var p := fposmod(phase + 0.5 * i, 1.0)
			var reach := 0.2 * clampf(speed / 1.2, 0.45, 1.5)
			if p < 0.6:
				ankle.z += lerpf(-reach, reach, p / 0.6)
				pitch = lerpf(0.28, -0.3, p / 0.6)
			else:
				var u := (p - 0.6) / 0.4
				ankle.z += lerpf(reach, -reach, smoothstep(0.0, 1.0, u))
				ankle.y += sin(u * PI) * LIFT * clampf(speed, 0.5, 1.4)
				pitch = lerpf(-0.5, 0.28, u)
		if seated:
			ankle = Vector3(side * 0.12, ANKLE_Y + 0.36, -0.42)
		ankle = ankle.lerp(Vector3(side * 0.17, ANKLE_Y + 0.02, -0.66), sit)
		pitch = lerpf(pitch, 0.7, sit)
		if wild > 0.05:  # legs all over the place
			var kick := sin(_time * 13.0 + i * PI)
			var fly := Vector3(side * 0.2, 0.2 + 0.1 * kick, 0.3 * kick)
			ankle = ankle.lerp(fly, wild * 0.8)
		var knee := DogBody.bend(hip, ankle, THIGH, SHANK, Vector3(side * 0.15, 0.15, -1.0))
		ankle = DogBody.reach_of(hip, ankle, THIGH + SHANK)
		var leg := legs[i]
		var thigh: Node3D = leg[0]
		var shank: Node3D = leg[1]
		var shoe: Node3D = leg[2]
		DogBody.hang(thigh, hip, knee)
		DogBody.hang(shank, knee, ankle)
		shoe.position = ankle
		shoe.rotation = Vector3(pitch, -side * 0.1, 0.0)


func _set_arms() -> void:
	var wild := _pose["wild"]
	var at := Vector3(_pose["phone_x"], _pose["phone_y"], _pose["phone_z"])
	if wild > 0.05:  # windmills
		var a := _time * 11.0
		at += Vector3(-0.05, sin(a) * 0.24, cos(a) * 0.24) * wild
	elif mood == Mood.STOP or mood == Mood.WALK:
		at.y += sin(_time * 5.0) * 0.004  # thumbs
	_reach(0, at)
	phone.position = at + Vector3(0.0, 0.055, -0.012)
	var ear := 1.0 if mood == Mood.CALL else 0.0
	phone.rotation = Vector3(_pose["tip"], -PI * 0.5 * ear, 0.25 * ear)
	_reach(1, leash_hand)
	reel.position = leash_hand
	var out := Vector3(leash_hand.x, 0.0, leash_hand.z)
	if out.length_squared() > 1e-6:
		reel.rotation.y = atan2(-out.x, -out.z)


## Bends arm `i` so its hand is at `at`, stretching it a little if it must.
func _reach(i: int, at: Vector3) -> void:
	var side := -1.0 if i == 0 else 1.0
	var from := torso.transform * (SHOULDER * Vector3(side, 1.0, 1.0))
	var far := from.distance_to(at) / (UPPER + FOREARM)
	var s := clampf(far * 1.01, 1.0, STRETCH)
	var pole := Vector3(side * 0.7, -0.8, 0.5)
	var elbow := DogBody.bend(from, at, UPPER * s, FOREARM * s, pole)
	var arm := arms[i]
	var upper: Node3D = arm[0]
	var fore: Node3D = arm[1]
	var hand: Node3D = arm[2]
	DogBody.hang(upper, from, elbow)
	DogBody.hang(fore, elbow, at)
	upper.scale.y = s
	fore.scale.y = s
	hand.position = at


func _set_face() -> void:
	var up := _pose["brow"]
	var beat := fposmod(_time * 0.23, 1.0) < 0.03
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_brows[i].position.y = 0.202 + up * 0.014
		_brows[i].rotation.z = side * (0.45 * minf(up, 0.0) * -1.0 + 0.12 * maxf(up, 0.0) * -1.0)
		var open := 0.012 * absf(up)
		_lids[i].position.y = -0.013 if beat else open
