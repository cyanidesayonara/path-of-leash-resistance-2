class_name HumanBody
extends Node3D
## The payload: an adult in a hoodie and headphones, a phone in one hand and
## the leash reel in the other (docs/specs/character-brief.md), sculpted by
## tools/sculpt/human.py. Posed by code as DogBody is: set what they are
## doing and call `tick`. The feet are placed on the ground, the arms reach
## for the phone and the leash, and the clothes bend on ten bones after them.
## Drawing only. Feet at y 0, facing -z.

enum Mood {
	WALK,
	STOP,
	CALL,
	SELFIE,
	SIGNAL,
	STUMBLE,
	FALLEN,
	WHIRL,
	FLUNG,
	WARN,
	YANK,
	SLIDE,
	SWIM,
	SCOLD,
	GOOD_DOG,
	HERO_SAVE
}

# The sculpt's own measures (tools/sculpt/human.py).
const HIP_Y := 0.68
const CHEST_UP := 0.2
const HIP_X := 0.078
const HIP_DROP := 0.02
const THIGH := 0.3
const SHANK := 0.29
const ANKLE_Y := 0.085
const SHOULDER := Vector3(0.15, 0.235, 0.005)  # from the chest
const UPPER := 0.22
const FOREARM := 0.21
const NECK := Vector3(0.0, 0.325, -0.006)  # from the chest
const REST_HAND := Vector3(0.3, 0.86, -0.05)  # the leash hand with no leash
## The wrist in each hand's own frame, and the thumb's root on the phone.
const PHONE_WRIST := Vector3(0.0, -0.125, -0.048)
const REEL_WRIST := Vector3(0.006, 0.055, 0.011)
const THUMB := Vector3(-0.042, -0.078, -0.022)
const SIT_DROP := 0.13  # m the hips come down onto a sofa

const STRIDE := 1.2  # m a full cycle
const REACH := 0.17
const LIFT := 0.1
const BLEND := 9.0  # 1/s
const MOVING := 0.12  # m/s
const SETTLE := 14.0  # 1/s, how fast a stride starts and stops
const STRETCH := 1.35  # how far past its length an arm may reach (a toy's)

const BODY := preload("res://view/models/human_body.glb")
const BITS := preload("res://view/models/human_bits.glb")

const CHANNELS: Array[String] = [
	"lean",
	"curl",
	"drop",
	"nod",
	"phone_x",
	"phone_y",
	"phone_z",
	"tip",
	"sit",
	"wild",
	"ski",
	"swim"
]

## What each mood does to the face (HumanFace.REST for the rest).
const FACES: Dictionary[Mood, Dictionary] = {
	Mood.STOP: {"lid": 0.38, "brow": 0.25, "smile": 0.05, "worry": 0.3},
	Mood.CALL: {"lid": 0.25, "brow": 0.35, "smile": 0.35},
	Mood.SELFIE:
	{"lid": 0.18, "cheek": 0.75, "brow": 0.7, "smile": 1.0, "open": 0.42, "wide": 1.15},
	Mood.SIGNAL: {"lid": 0.1, "brow": 0.6, "worry": 0.9, "smile": -0.5, "open": 0.12, "wide": 0.7},
	Mood.STUMBLE:
	{"lid": 0.0, "brow": 1.0, "worry": 0.6, "smile": -0.4, "open": 0.8, "wide": 0.8, "pupil": 0.17},
	Mood.FALLEN: {"lid": 0.15, "brow": 0.5, "worry": 1.0, "smile": -1.0, "open": 0.2, "wide": 0.9},
	Mood.WHIRL:
	{"lid": 0.0, "brow": 1.0, "worry": 0.8, "open": 1.0, "wide": 0.95, "smile": 0.2, "pupil": 0.14},
	Mood.FLUNG:
	{"lid": 0.0, "brow": 1.0, "worry": 1.0, "open": 1.0, "wide": 0.8, "smile": -0.5, "pupil": 0.14},
	Mood.SWIM: {"lid": 0.12, "brow": 0.7, "worry": 0.7, "smile": -0.15, "open": 0.1, "wide": 0.8},
	Mood.WARN: {"lid": 0.35, "brow": -0.6, "worry": -0.7, "smile": -0.45, "skew": 0.8},
	Mood.YANK:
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
	"awe":
	{"lid": 0.02, "brow": 0.8, "worry": 0.4, "open": 0.3, "wide": 0.7, "smile": 0.4, "pupil": 0.36},
}

var mood := Mood.WALK
var speed := 0.0
var leash_hand := REST_HAND  # where the rope ends, in the body's own frame
var look := 0.0  # rad to whatever tugged at them, left positive
var strain := 0.0  # 0-1, how hard the leash pulls
var water := 0.0  # how deep in the sea they are (SwimSea), 1 afloat
var alert := false  # about to do something: the phone comes up
var eyes_up := false  # off the phone, for once
var seated := false  # on a sofa, in a film
var sat := 0.0  # 0-1, how far down onto it they are
## A film's face over the mood's own (EXPRESSIONS), and what it has them look
## at, in this body's frame; INF leaves the eyes to the mood.
var expression := ""
## Where the hand that has no leash is, instead of on the phone, in this body's
## frame: a pipe, a drumstick (view/festa_band.gd). INF is the phone.
var other_hand := Vector3.INF
var look_at_point := Vector3.INF

var jacket: StandardMaterial3D
var screen: StandardMaterial3D
var torso: Node3D  # turns at the hips
var chest: Node3D
var face: HumanFace
var phone: Node3D
var legs: Array[Array] = []  # left, right: thigh, shank, shoe
var arms: Array[Array] = []  # phone arm, leash arm: upper, fore, hand
var phase := 0.0
var slide := SlidePose.new()  # what Mood.SLIDE does
var look_up := LookUpPose.new()  # look-up beats, phone juggle, and bond posture

var _bones: Skeleton3D
var _on_bones: Dictionary[int, Node3D] = {}
var _thumb: Node3D
var _pose: Dictionary[String, float] = {}
var _look := 0.0
var _head_to := Vector2.ZERO  # pitch and yaw a film turns the head to
var _told := 0.0  # 0-1, how far it has
var _pace := 0.0  # m/s, `speed` without its jumps
var _gait := 0.0  # 0-1, how much of a stride the legs take
var _ear := 0.0  # 0-1, how far the phone is up at an ear
var _time := 0.0


## Makes them player `who`'s human, wearing `outfit` (HumanLook). Again for a
## new look: the pose and the place stay.
func build(outfit: Dictionary, who := 0) -> void:
	for old in get_children():
		remove_child(old)
		old.free()
	legs.clear()
	arms.clear()
	_on_bones.clear()
	var k := HumanLook.paints(outfit, who)
	jacket = paint(color_of(k, "jacket"), 0.85, 0.12)
	var paints: Dictionary[String, Material] = {
		"jacket": jacket,
		"knit": jacket,
		"cord": paint(Color("#efe8da"), 0.8, 0.0),
		"pants": paint(color_of(k, "pants"), 0.85, 0.12),
		"skin": paint(color_of(k, "skin"), 0.62, 0.25),
		"shoe": paint(color_of(k, "shoes"), 0.55, 0.2),
		"sole": paint(color_of(k, "sole"), 0.7, 0.1),
		"lace": paint(Color("#fffaf0"), 0.8, 0.0),
		"sock": paint(color_of(k, "sock"), 0.9, 0.2),
		"reel": paint(Color("#2b2f38"), 0.4, 0.3),
		"accent": paint(color_of(k, "reel"), 0.4, 0.3),
		"phone": paint(Color("#22242b"), 0.3, 0.3),
	}
	var model: Node3D = BODY.instantiate()
	add_child(model)
	_bones = model.find_children("*", "Skeleton3D", true, false)[0]
	for skin: MeshInstance3D in _bones.find_children("*", "MeshInstance3D", true, false):
		dress(skin, paints)
		skin.extra_cull_margin = 1.0  # the bones carry it past its resting box
	torso = _joint(self, Vector3.UP * HIP_Y)
	chest = _joint(torso, Vector3.UP * CHEST_UP)
	face = HumanFace.new()
	face.position = NECK
	chest.add_child(face)
	face.build(k)
	var bits := parts_of(BITS, paints)
	_things(bits)
	_on_bones[_bones.find_bone("hips")] = torso
	_on_bones[_bones.find_bone("chest")] = chest
	for i in 2:
		var tag := "l" if i == 0 else "r"
		var leg: Array[Node3D] = [_joint(self), _joint(self), _joint(self)]
		leg[2].add_child(bits["Shoe"].duplicate())
		legs.append(leg)
		arms.append([_joint(self), _joint(self), phone if i == 0 else _grip(bits)])
		for part in 2:
			var leg_bone := ("thigh_" if part == 0 else "shank_") + tag
			var arm_bone := ("upper_" if part == 0 else "fore_") + tag
			_on_bones[_bones.find_bone(leg_bone)] = leg[part]
			_on_bones[_bones.find_bone(arm_bone)] = arms[i][part]
	for spare: String in bits:
		if bits[spare].get_parent() == null:
			bits[spare].free()
	if _pose.is_empty():
		var start := _want()
		for c in CHANNELS:
			_pose[c] = start.get(c, 0.0)
	tick(0.0)


## No phone, no reel, no headphones: only the hands (leash_hand, other_hand).
func empty_hands() -> void:
	for part in phone.get_children():
		var mi := part as MeshInstance3D
		if mi != null and mi.name != "PhoneHand":
			mi.visible = false
	phone.remove_from_group("phones")
	for from: Node in [arms[1][2], face]:
		for part in from.get_children():
			if part.name in ["Reel", "Cans"]:
				(part as Node3D).visible = false


## A place on them a film may name, in this body's frame.
func point(what: String) -> Vector3:
	match what:
		"phone":
			return phone.position
		"head":
			return torso.transform * chest.transform * face.transform * Vector3(0.0, 0.2, -0.12)
	return leash_hand


static func color_of(k: Dictionary, what: String) -> Color:
	var c: Color = k[what]
	return c


## A painted, slightly soft surface: light wraps round it, and the hollows
## are darkened by the sculpt's own colors.
static func paint(col: Color, rough: float, rim: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.vertex_color_use_as_albedo = true
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.roughness = rough
	m.metallic_specular = 0.35
	m.rim_enabled = rim > 0.0
	m.rim = rim
	m.rim_tint = 0.75
	return m


## Puts `paints` on a sculpt's surfaces, each by its material's name.
static func dress(mi: MeshInstance3D, paints: Dictionary[String, Material]) -> void:
	for i in mi.mesh.get_surface_count():
		var label := mi.mesh.surface_get_material(i).resource_name
		mi.set_surface_override_material(i, paints[label])


## A sculpt's pieces by name, dressed and loose.
static func parts_of(
	model: PackedScene, paints: Dictionary[String, Material]
) -> Dictionary[String, MeshInstance3D]:
	var out: Dictionary[String, MeshInstance3D] = {}
	var whole := model.instantiate()
	for mi: MeshInstance3D in whole.find_children("*", "MeshInstance3D", true, false):
		out[String(mi.name)] = mi
		mi.get_parent().remove_child(mi)
		mi.owner = null
		dress(mi, paints)
	whole.free()
	return out


static func _joint(parent: Node3D, at := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	return n


## The phone, its hand and the thumb that never stops.
func _things(bits: Dictionary[String, MeshInstance3D]) -> void:
	phone = _joint(self)
	phone.add_to_group("phones")  # NightGlow lights the face over it
	phone.add_child(bits["Phone"])
	phone.add_child(bits["PhoneHand"])
	_thumb = _joint(phone, THUMB)
	_thumb.add_child(bits["Thumb"])
	screen = SkinMesh.flat(Color("#e8eef2"), 0.2)
	screen.emission_enabled = true
	screen.emission = Color("#b8dcff")
	screen.emission_energy_multiplier = 0.65
	var glass := MeshInstance3D.new()
	var pane := QuadMesh.new()
	pane.size = Vector2(0.086, 0.182)
	glass.mesh = pane
	glass.position.z = 0.0084
	glass.material_override = screen
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	phone.add_child(glass)


func _grip(bits: Dictionary[String, MeshInstance3D]) -> Node3D:
	var hand := _joint(self)
	hand.add_child(bits["Fist"])
	hand.add_child(bits["Reel"])
	return hand


func tick(dt: float, went := -1.0) -> void:
	_time += dt
	var gone := went if went >= 0.0 else speed * dt
	if speed > MOVING:
		phase = fposmod(phase + gone / (STRIDE * clampf(speed / 1.3, 0.55, 1.6)), 1.0)
	var soon := 1.0 - exp(-SETTLE * dt)
	_pace = lerpf(_pace, speed, soon)
	_gait = lerpf(_gait, 1.0 if speed > MOVING and _pose.get("wild", 0.0) < 0.5 else 0.0, soon)
	var want := _want()
	var k := 1.0 - exp(-BLEND * dt)
	sat = lerpf(sat, 1.0 if seated else 0.0, k)
	_ear = lerpf(_ear, 1.0 if mood == Mood.CALL else 0.0, k)
	for c in CHANNELS:
		var goal: float = want.get(c, 0.0)
		_pose[c] = lerpf(_pose[c], goal, k)
	if look_at_point.is_finite():
		var way := look_at_point - Vector3(0.0, HIP_Y + CHEST_UP + NECK.y + HumanFace.EYE.y, 0.0)
		var flat := Vector2(way.x, way.z).length()
		_head_to = _head_to.lerp(
			Vector2(
				clampf(atan2(way.y, flat) * 0.7, -0.6, 0.5),
				clampf(atan2(-way.x, -way.z) * 0.7, -1.1, 1.1)
			),
			k
		)
	_told = lerpf(_told, 1.0 if look_at_point.is_finite() else 0.0, k)
	var bothered := (
		mood == Mood.WARN
		or mood == Mood.YANK
		or mood == Mood.SCOLD
		or mood == Mood.HERO_SAVE
		or eyes_up
	)
	_look = lerpf(_look, clampf(look, -1.2, 1.2) if bothered else 0.0, k)
	_set_torso()
	_set_legs()
	_set_arms()
	_set_face(dt)
	for b in _on_bones:
		var on := _on_bones[b]
		_bones.set_bone_global_pose(
			b, torso.transform * on.transform if on == chest else on.transform
		)


## Where each part of the pose is heading: phone_* is the phone hand's place,
## `nod` the head's pitch (down is negative), `tip` the phone's, `curl` the
## spine's.
func _want() -> Dictionary[String, float]:
	var w: Dictionary[String, float] = {"lean": -0.02, "curl": -0.1, "nod": -0.3, "tip": -0.75}
	var at := Vector3(-0.05, 1.09, -0.34)
	match mood:
		Mood.STOP:
			w.merge({"lean": -0.06, "curl": -0.22, "nod": -0.38}, true)
			at = Vector3(-0.04, 1.07, -0.34)
		Mood.CALL:
			w.merge({"lean": 0.02, "curl": 0.02, "nod": 0.02, "tip": 0.0}, true)
			at = Vector3(-0.235, 1.35, -0.045)
		Mood.SELFIE:
			w.merge({"lean": 0.04, "curl": 0.12, "nod": 0.12, "tip": 0.12}, true)
			at = Vector3(-0.33, 1.46, -0.4)
		Mood.SIGNAL:
			w.merge({"lean": 0.04, "curl": 0.1, "nod": 0.4, "tip": 0.7}, true)
			at = Vector3(-0.23, 1.58, -0.15)
		Mood.STUMBLE:
			w.merge({"lean": 0.36, "curl": 0.16, "nod": 0.2, "wild": 0.55, "drop": 0.05}, true)
			at = Vector3(-0.4, 1.3, -0.25)
		Mood.FALLEN:
			w.merge({"sit": 1.0, "lean": 0.14, "curl": -0.3, "nod": -0.35}, true)
			at = Vector3(-0.03, 0.58, -0.36)
		Mood.WHIRL, Mood.FLUNG:
			w.merge({"wild": 1.0, "nod": 0.25, "lean": 0.08, "curl": 0.14}, true)
			at = Vector3(-0.46, 1.32, -0.05)
		Mood.SLIDE:  # all of it in SlidePose
			w.merge({"lean": slide.lean, "drop": slide.drop, "ski": 1.0}, true)
			w["curl"] = -0.22 + 0.1 * slide.fright
			w["nod"] = lerpf(-0.34, 0.1, slide.fright)
			at = slide.phone
		Mood.SWIM:  # on their front, the phone held up out of it
			w.merge({"lean": -0.8, "curl": 0.12, "nod": 0.3, "tip": -0.35, "drop": -0.2}, true)
			w["swim"] = 1.0
			at = Vector3(-0.17, 1.6 + 0.03 * sin(_time * 2.3), -0.5)
		Mood.WARN:
			w.merge({"nod": -0.02, "lean": 0.03, "curl": 0.0}, true)
		Mood.YANK:
			w.merge({"nod": 0.0, "lean": 0.16, "curl": 0.08, "drop": 0.05}, true)
			at = Vector3(-0.16, 1.1, -0.3)
	at = look_up.apply_want(mood, w, at, _time)
	if alert and mood == Mood.WALK:
		w["nod"] = -0.12
		at.y += 0.12
	if eyes_up and mood == Mood.WALK:
		w.merge({"nod": 0.06, "lean": 0.02, "curl": 0.0, "tip": -1.0}, true)
		at.y -= 0.14
	if mood == Mood.WALK:
		at.y += 0.36 * smoothstep(0.3, 0.9, water)
	if seated:
		w["lean"] = 0.12
		at.y -= 0.02
	w["phone_x"] = at.x
	w["phone_y"] = at.y
	w["phone_z"] = at.z
	return w


func _set_torso() -> void:
	var go := clampf(_pace / 1.4, 0.0, 1.3)
	var bob := cos(phase * TAU * 2.0) * 0.016 * go
	var breath := sin(_time * 1.8) * 0.003
	var y := lerpf(HIP_Y - _pose["drop"] - 0.012 + bob + breath, 0.125, _pose["sit"])
	# the leash pulls the shoulder round and over
	var away := Vector3(leash_hand.x, 0.0, leash_hand.z).normalized()
	var twist := atan2(-away.x, -away.z)
	twist = clampf(angle_difference(-1.4, twist) * 0.3, -0.55, 0.55)
	var step := sin(phase * TAU)
	var sway := step * 0.09 * go
	var pitch := _pose["lean"] - away.z * strain * -0.2
	var tilt := -away.x * strain * 0.22
	torso.position = Vector3(step * 0.018 * go, y, 0.0)
	# hips and shoulders turn against each other, and the hips drop each step
	torso.rotation = Vector3(pitch, twist * 0.5 - sway * 0.6, tilt * 0.6 + step * 0.05 * go)
	chest.rotation = Vector3(
		_pose["curl"] - bob * 1.6, twist * 0.5 + sway * 1.5, tilt * 0.6 - step * 0.085 * go
	)
	if _pose["ski"] > 0.01:  # hips one way, shoulders the other
		torso.rotation.z += slide.roll * _pose["ski"]
		chest.rotation.z -= slide.roll * 1.5 * _pose["ski"]
	var puff := 1.0 + bob * 1.1 + breath * 1.5
	chest.scale = Vector3(1.0 / sqrt(puff), puff, 1.0 / sqrt(puff))
	var calm := 1.0 - _pose["wild"]
	var idle := sin(_time * 0.6) * 0.05
	var nod := _pose["nod"] - (pitch + _pose["curl"]) * 0.45
	face.rotation = Vector3(
		lerpf(nod, _head_to.x - pitch - _pose["curl"], _told) + bob * 2.2,
		lerpf(_look, _head_to.y, _told) - (twist + sway) * 0.8 * calm + idle,
		sin(_time * 0.43) * 0.05 + step * 0.03 * go
	)


func _set_legs() -> void:
	var wild := _pose["wild"]
	var sit := _pose["sit"]
	var ski := _pose["ski"]
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var hip := torso.position + torso.basis * Vector3(side * HIP_X, -HIP_DROP, 0.0)
		var ankle := Vector3(side * (HIP_X + 0.012), ANKLE_Y, 0.02)
		var pitch := 0.0
		if _gait > 0.001:
			var p := fposmod(phase + 0.5 * i, 1.0)
			var reach := REACH * clampf(_pace / 1.2, 0.45, 1.5) * _gait
			if p < 0.6:
				ankle.z += lerpf(-reach, reach, p / 0.6)
				pitch = lerpf(0.28, -0.3, p / 0.6)
			else:
				var u := (p - 0.6) / 0.4
				ankle.z += lerpf(reach, -reach, smoothstep(0.0, 1.0, u))
				ankle.y += sin(u * PI) * LIFT * clampf(_pace, 0.5, 1.4) * _gait
				pitch = lerpf(-0.3, 0.28, u) - 0.2 * sin(u * PI)
			pitch *= _gait
		ankle = ankle.lerp(Vector3(side * 0.11, ANKLE_Y + SIT_DROP, -0.34), sat)
		ankle = ankle.lerp(Vector3(side * 0.17, ANKLE_Y + 0.01, -0.52), sit)
		pitch = lerpf(pitch, 0.7, sit)
		if ski > 0.01:
			ankle = ankle.lerp(slide.feet[i], ski)
			pitch = lerpf(pitch, slide.toes[i], ski)
		if _pose["swim"] > 0.01:  # out behind, kicking
			var beat := sin(_time * 7.0 + i * PI)
			var back := Vector3(side * 0.1, 0.5 + 0.09 * beat, 0.44)
			ankle = ankle.lerp(back, _pose["swim"])
			pitch = lerpf(pitch, -1.2, _pose["swim"])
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
	phone.position = at + Vector3(0.0, 0.055, -0.012)
	phone.rotation = Vector3(_pose["tip"], -PI * 0.5 * _ear, 0.25 * _ear)
	# a flick every so often, and a tap when something was worth it
	var scroll := fposmod(_time * 0.62, 1.0)
	var flick := smoothstep(0.0, 0.1, scroll) - smoothstep(0.1, 0.32, scroll)
	_thumb.rotation = Vector3(-0.32 * flick, 0.0, -0.12 * flick) * (1.0 - _ear)
	if other_hand.is_finite():
		phone.position = other_hand
		phone.rotation = Vector3(-0.5, 0.0, 0.0)
		_thumb.rotation = Vector3.ZERO
	look_up.apply_arms(mood, phone, _thumb, _time, other_hand)
	_reach(0, phone.transform * PHONE_WRIST)
	_hold_leash()


## The fist on the reel: its knuckles toward the rope, its wrist toward the
## shoulder.
func _hold_leash() -> void:
	var grip: Node3D = arms[1][2]
	var from := torso.transform * chest.transform * SHOULDER
	var up := (from - leash_hand).normalized().lerp(Vector3.UP, 0.35).normalized()
	var out := Vector3(leash_hand.x, 0.0, leash_hand.z)
	out = Vector3.FORWARD if out.length_squared() < 1e-6 else out.normalized()
	out = (out + Vector3.FORWARD * 0.4).normalized()
	if absf(out.dot(up)) > 0.95:
		out = Vector3.RIGHT
	grip.transform = Transform3D(Basis.looking_at(out, up), leash_hand)
	_reach(1, grip.transform * REEL_WRIST)


## Bends arm `i` so its hand is at `at`, stretching it a little if it must.
func _reach(i: int, at: Vector3) -> void:
	var side := -1.0 if i == 0 else 1.0
	var from := torso.transform * chest.transform * (SHOULDER * Vector3(side, 1.0, 1.0))
	var far := from.distance_to(at) / (UPPER + FOREARM)
	var s := clampf(far * 1.01, 1.0, STRETCH)
	var pole := Vector3(side * 0.7, -0.8, 0.5)
	var elbow := DogBody.bend(from, at, UPPER * s, FOREARM * s, pole)
	var arm := arms[i]
	var upper: Node3D = arm[0]
	var fore: Node3D = arm[1]
	DogBody.hang(upper, from, elbow)
	DogBody.hang(fore, elbow, at)
	upper.scale.y = s
	fore.scale.y = s


func _set_face(dt: float) -> void:
	var lu_face := look_up.face_of(mood)
	var shape: Dictionary = FACES.get(mood, {}) if lu_face.is_empty() else lu_face
	face.want.clear()
	for c: String in shape:
		var to: float = shape[c]
		face.want[c] = to
	if mood == Mood.WALK and lu_face.is_empty():
		if eyes_up:
			face.want.assign({"lid": 0.08, "brow": 0.9, "open": 0.14, "wide": 0.55, "smile": 0.0})
		elif alert:
			face.want.assign({"lid": 0.15, "brow": 1.0, "smile": 0.5})
		elif sin(_time * 0.37) > 0.55:  # something funny
			face.want.assign({"smile": 0.75, "cheek": 0.45, "brow": 0.3, "skew": 0.5})
	elif mood == Mood.SLIDE and slide.fright > 0.45:
		face.want.assign(EXPRESSIONS["panic"])
	if EXPRESSIONS.has(expression):
		face.want.assign(EXPRESSIONS[expression])
	face.talking = mood == Mood.CALL
	var seen := (
		(chest.transform * face.transform).affine_inverse() * torso.transform.affine_inverse()
	)
	var away := eyes_up or look_up.looks_away(mood) or (mood == Mood.SLIDE and slide.fright > 0.45)
	var off_phone := away or mood in [Mood.CALL, Mood.STUMBLE, Mood.WHIRL, Mood.FLUNG]
	if look_at_point.is_finite():
		face.gaze_at = seen * look_at_point
	elif mood in [Mood.WARN, Mood.YANK, Mood.SCOLD]:
		face.gaze_at = seen * Vector3(-sin(look), 0.4, -cos(look))
	else:
		face.gaze_at = Vector3.INF if off_phone else seen * phone.position
	face.tick(dt)
