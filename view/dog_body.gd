class_name DogBody
extends Node3D
## One dog, from her sculpt (DogSculpt) and posed by code (docs/specs/dog-body.md).
## Set what she is doing (`speed`, `planted`, `pull`, `act`, `turn`) and call
## `tick`: poses blend, paws are placed on the ground and the legs are bent
## to reach them, and the ears and tail follow late. Feet at y 0, nose -z.
## Drawing only: nothing here is read back by the sim.

enum Leg { FRONT_LEFT, FRONT_RIGHT, HIND_LEFT, HIND_RIGHT }

const TRUNK_Y := 0.4  # m, the torso's middle on Millie's legs
const LEG_PARTS: Array[String] = ["Upper", "Lower", "Hock", "Paw"]
const SHOULDER := Vector3(0.078, -0.035, -0.2)
const HIP := Vector3(0.082, 0.0, 0.2)
const NECK_AT := Vector3(0.0, 0.03, -0.24)
const HEAD_AT := Vector3(0.0, 0.17, -0.105)
const TAIL_AT := Vector3(0.0, 0.085, 0.27)
const EYE_AT := Vector3(0.05, 0.088, -0.07)
const EYE_R := 0.0295
const SKULL_END := -0.1  # z where the muzzle starts
const EAR_AT := Vector3(0.058, 0.118, 0.028)
## m, the links of each kind of tail
const TAILS: Dictionary[String, Array] = {
	"long": [0.12, 0.11, 0.1],
	"stub": [0.05],
	"short": [0.07, 0.06],
	"brush": [0.11, 0.1, 0.09],
	"plume": [0.09, 0.08, 0.07],
}
const PAW_Y := 0.028  # m, ankle above the ground
const UPPER := 0.18
const LOWER := 0.172
const THIGH := 0.17
const SHANK := 0.16
const HOCK := Vector3(0.0, 0.115, 0.05)  # the hock from the hind ankle

const TROT_STRIDE := 1.15  # m a trot covers per cycle
const RUN_STRIDE := 2.0
const RUN_FROM := 5.4  # m/s, where a trot starts to become a gallop
const RUN_FULL := 7.2
const REACH_MOST := 0.19  # m a paw swings each way
const LIFT := 0.085
const BLEND := 11.0  # 1/s, how fast a pose arrives
const SIT_AFTER := 5.0  # s idle before she sits down to wait
const MOVING := 0.25  # m/s
const SETTLE := 14.0  # 1/s, how fast a stride starts and stops
const GAZE := 16.0  # 1/s, how fast her head goes where she looks
## Where in the cycle each leg is: a trot pairs diagonals, a gallop runs the
## hind pair and then the front.
const TROT_PHASE: Array[float] = [0.0, 0.5, 0.5, 0.0]
const RUN_PHASE: Array[float] = [0.45, 0.57, 0.0, 0.12]

## The pose, each from 0 (standing): see `_want`.
const CHANNELS: Array[String] = [
	"drop", "pitch", "roll", "back", "neck", "head", "tail", "front", "hind", "sit", "lift", "ears"
]

const MOUTH := Vector3(0.0, -0.03, -0.2)  # from the head's joint

var breed := "mutt"
var speed := 0.0
var planted := false
## Under a bench or a table (Headroom), or stalking a human (Herding): head
## down, ears back.
var low := false
## How far through a leap she is (DogLeap), 0 to 1; under 0 on the ground.
var air := -1.0
var water := 0.0  # how deep in the sea she is (SwimSea), 1 afloat
var woof := 0.0  # 1 as he barks, falling to 0
var pull := 0.0  # 0-1, how hard the leash holds her
var act := 0  # DogBusiness.Act
var alert := false  # somebody she wants to meet is near
var turn := 0.0  # rad/s, left positive
var sitting := false
## A film's: a feeling (FilmActing.FEELINGS), and a point to look at in this frame.
var feeling := ""
var look_at_point := Vector3.INF
## What somebody or something near her makes her feel (DogFace.EXPRESSIONS), or nothing.
var stirred := ""

var trunk: Node3D
var neck: Node3D
var collar: DogCollar
var head: Node3D
var legs: Array[Array] = []  # per Leg: its parts, hip to paw
var ears: Array[Node3D] = []
var tail_links: Array[Node3D] = []
var eyes: Array[DogEye] = []
var phase := 0.0  # cycles
var sculpt: DogSculpt
var jaw: Node3D
var face := DogFace.new()

var _bones: Skeleton3D
var _on_bones: Array[Node3D] = []  # a joint for each bone
var _skull: MeshInstance3D
var _tongue: MeshInstance3D
var _rims: Array[MeshInstance3D] = []
var _pose: Dictionary[String, float] = {}
var _time := 0.0
var _idle := 0.0
var _frame: Node3D  # everything, at the size of the breed
var _size := 1.0
var _leg_scale := 1.0
var _length := 1.0
var _run := 0.0
var _pace := 0.0  # m/s, `speed` without its jumps
var _gait := 0.0  # 0-1, how much of a stride her legs take
var _beat := 0.0  # rad, the tail's
var _wag := 0.0  # 0-1, how much of a wag it has in it
var _swing := 0.0  # rad, the tail's and ears' late swing
var _swing_rate := 0.0
var _blink := 0.0
var _cocked := 0.0  # rad a film has her head aside
var _gaze := EaseSpring.new()  # her head's pitch, yaw and tilt


## Builds her as `id`, wearing a collar of `tint` instead of the breed's own if given.
func build(id: String, tint := Color.TRANSPARENT) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	legs.clear()
	ears.clear()
	tail_links.clear()
	eyes.clear()
	breed = id if DogBreeds.BREEDS.has(id) else "mutt"
	for c in CHANNELS:
		_pose[c] = 0.0
	var b := DogBreeds.breed(breed)
	_leg_scale = b["leg"]
	_size = b.get("size", 1.0)
	_frame = _joint(self, "Frame", Vector3.ZERO)
	_frame.scale = Vector3.ONE * _size
	_length = b["length"]
	sculpt = DogSculpt.of(breed)
	trunk = _joint(_frame, "Trunk", Vector3.UP * _trunk_y())
	neck = _joint(trunk, "Neck", NECK_AT * Vector3(1.0, 1.0, _length))
	var tail: String = b["tail"]
	_tail(tail)
	for i in 4:
		_leg(i)
	_body()
	collar = DogCollar.new()
	neck.add_child(collar)
	var own: Color = b["collar"]
	collar.build(breed, tint if tint.a > 0.0 else own, sculpt)
	var tall: float = b.get("neck", 1.0)
	head = _joint(neck, "Head", HEAD_AT * tall)
	var size: float = b["head"]
	head.scale = Vector3.ONE * size * 1.12
	_face(b)
	tick(0.0)


## The middle of her neck where the collar goes round it, in the space she stands in.
func neck_at() -> Vector3:
	return transform * (_frame.transform * (trunk.transform * neck.transform * DogCollar.AT))


## Where the leash is clipped on, in the space she stands in, as it pulls toward `to`:
## the ring runs round her collar to that side.
func clip_leash(to: Vector3) -> Vector3:
	var around := transform * _frame.transform * trunk.transform * neck.transform
	return around * collar.clip(around.affine_inverse() * to)


## Lifts what of a leash's `line` goes through her trunk out to lie on it.
func wear_leash(line: PackedVector3Array, radius: float) -> void:
	var around := transform * _frame.transform * trunk.transform
	var inside := around.affine_inverse()
	for i in line.size():
		if line[i].distance_squared_to(around.origin) < 0.5:
			var p := inside * line[i]
			var out := collar.back.out_of(p, radius / _size)
			if out != p:
				line[i] = around * out


## A point on her head, in the space she stands in.
func head_at(p: Vector3) -> Vector3:
	return transform * (_frame.transform * (trunk.transform * neck.transform * head.transform * p))


## Which way her head is turned, in the space she stands in.
func head_way() -> Basis:
	return (transform.basis * trunk.basis * neck.basis * head.basis).orthonormalized()


func _trunk_y() -> float:
	return TRUNK_Y * lerpf(0.0, 1.0, _leg_scale) + 0.09 * (1.0 - _leg_scale)


static func _joint(parent: Node3D, label: String, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = label
	n.position = at
	parent.add_child(n)
	return n


## A piece of her sculpt on `parent`.
func _piece(parent: Node3D, what: String) -> MeshInstance3D:
	var mi := SkinMesh.part(parent, sculpt.pieces[what], sculpt.paints[what])
	mi.name = what
	return mi


## Her coat from her neck to her toes, on bones that go where the joints do.
func _body() -> void:
	var model := sculpt.model.instantiate()
	_bones = model.find_children("*", "Skeleton3D", true, false)[0]
	_bones.get_parent().remove_child(_bones)
	_bones.owner = null
	model.free()
	_frame.add_child(_bones)
	var coat: MeshInstance3D = _bones.find_child("Body", true, false)
	coat.owner = null
	coat.mesh = sculpt.pieces["Body"]
	coat.material_override = sculpt.paints["Body"]
	coat.extra_cull_margin = 1.0  # the bones carry it past its resting box
	if coat.mesh.has_meta("skin"):
		var shade: MeshInstance3D = coat.duplicate()
		shade.name = "Shade"
		shade.mesh = coat.mesh.get_meta("skin")
		shade.material_override = null
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shade.skeleton = NodePath("../..")
		coat.add_child(shade)
		coat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_on_bones = [trunk, neck]
	for leg in legs:
		for part: Node3D in leg:
			_on_bones.append(part)
	_on_bones.append_array(tail_links)
	assert(_on_bones.size() == _bones.get_bone_count(), "a bone for every joint")


## Her coat as a plain mesh in the pose she has: for a carving.
func stiffen() -> void:
	var coat: MeshInstance3D = _bones.find_child("Body", true, false)
	coat.mesh = sculpt.posed(bones_at())


func _face(b: Dictionary) -> void:
	_skull = _piece(head, "Head")
	_piece(head, "Nose")
	_piece(head, "TeethTop")
	_rims = [_piece(head, "RimTop"), _piece(head, "RimLow")]
	var reach: float = b["muzzle"]
	var tip := lerpf(SKULL_END, -0.25, reach)
	var hinge := Vector3(0.0, -0.016, minf(tip + 0.135, -0.045))
	jaw = _joint(head, "Jaw", hinge)
	for what: String in ["Jaw", "Tongue", "TeethLow"]:
		_piece(jaw, what).position = -hinge
	_tongue = jaw.get_node("Tongue")
	var wide: float = b.get("skull", 1.0)
	for side: float in [-1.0, 1.0]:
		var big: float = b.get("eye", 1.0)
		var eye := DogEye.make(b, side, EYE_R * big)
		eye.name = "Eye%d" % eyes.size()
		eye.position = EYE_AT * Vector3(side * lerpf(1.0, wide, 0.6), 1.0, 1.0)
		head.add_child(eye)
		eyes.append(eye)
	_ears(b)


func _ears(b: Dictionary) -> void:
	var kind: String = b["ear"]
	var big: float = b.get("ear_size", 1.0)
	var wide: float = b.get("skull", 1.0)
	for side: float in [-1.0, 1.0]:
		var at := EAR_AT if kind != "drop" else EAR_AT + Vector3(0.022, -0.012, 0.0)
		var ear := _joint(head, "Ear%d" % ears.size(), at * Vector3(side * wide, 1.0, 1.0))
		var leaf := _joint(ear, "Leaf", Vector3.ZERO)
		leaf.scale = Vector3.ONE * big
		_piece(leaf, "Ear")
		if kind == "fold":
			_piece(_joint(leaf, "Fold", Vector3(0.0, 0.076, 0.008)), "Flap")
		ears.append(ear)


func _tail(kind: String) -> void:
	var at := TAIL_AT * Vector3(1.0, 1.0, _length)
	var parent := trunk
	for span: float in TAILS[kind]:
		var link := _joint(parent, "Tail%d" % tail_links.size(), at)
		tail_links.append(link)
		parent = link
		at = Vector3.UP * span


func _leg(i: int) -> void:
	var parts: Array[Node3D] = []
	var front := ["Upper", "Lower", "Paw"]
	for label: String in front if i < Leg.HIND_LEFT else LEG_PARTS:
		parts.append(_joint(_frame, "%s%d" % [label, i], Vector3.ZERO))
	legs.append(parts)


## Where each of her bones is, in the space of her frame.
func bones_at() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for joint in _on_bones:
		var on := joint.transform
		var up := joint.get_parent_node_3d()
		while up != _frame:
			on = up.transform * on
			up = up.get_parent_node_3d()
		out.append(on)
	return out


## Moves her on by `dt` seconds. `went` is how far she travelled (m), so her
## paws keep pace with the ground at any frame rate.
func tick(dt: float, went := -1.0) -> void:
	var gone := (went if went >= 0.0 else speed * dt) / _size
	_time += dt
	var soon := 1.0 - exp(-SETTLE * dt)
	_pace = lerpf(_pace, speed, soon)
	_gait = lerpf(_gait, 1.0 if speed > MOVING and not planted else 0.0, soon)
	_run = smoothstep(RUN_FROM, RUN_FULL, _pace)
	if speed > MOVING:
		phase = fposmod(phase + gone / (lerpf(TROT_STRIDE, RUN_STRIDE, _run) * _stride()), 1.0)
	var resting := speed < MOVING and not planted and act == 0 and pull < 0.1 and not alert
	_idle = _idle + dt if resting else 0.0
	var want := _want()
	var felt: Dictionary = FilmActing.FEELINGS.get(feeling, {})
	for c: String in felt:
		var more: float = felt[c]
		want[c] = want.get(c, 0.0) + more
	var aside: float = felt.get("cock", 0.0)
	_cocked = lerpf(_cocked, aside, 1.0 - exp(-9.0 * dt))
	var k := 1.0 - exp(-BLEND * dt) if dt > 0.0 else 0.0
	for c in CHANNELS:
		var goal: float = want.get(c, 0.0)
		_pose[c] = lerpf(_pose[c], goal, k)
	face.tick(self, dt)
	_follow_through(dt)
	_set_trunk()
	_set_head(dt)
	_set_tail(dt)
	for i in 4:
		_set_leg(i)
	var at := bones_at()
	for i in at.size():
		_bones.set_bone_global_pose(i, at[i])


func _stride() -> float:
	return lerpf(0.6, 1.0, minf(_pace / 4.0, 1.0)) * lerpf(0.55, 1.0, _leg_scale)


## The pose she is heading for.
func _want() -> Dictionary[String, float]:
	var w: Dictionary[String, float] = {}
	var go := minf(speed / 5.0, 1.0)
	if air >= 0.0:
		w = {"neck": -0.25, "head": 0.2, "tail": 0.2, "ears": -0.6 + 1.6 * air}
	elif woof > 0.45:
		w = {"pitch": 0.16, "neck": 0.3, "head": 0.35, "tail": 0.9, "ears": -0.4, "front": 0.03}
	elif act == DogBusiness.Act.SNIFF:
		w = {"drop": 0.06, "pitch": -0.2, "neck": -1.4, "head": 0.35, "tail": 0.5}
	elif act == DogBusiness.Act.DIG:
		w = {"drop": 0.05, "pitch": -0.28, "neck": -0.95, "head": 0.1, "tail": 1.0, "hind": 0.05}
	elif act == DogBusiness.Act.MARK:
		w = {"roll": -0.16, "lift": 1.0, "neck": 0.1, "head": 0.1, "tail": 0.7, "ears": -0.3}
	elif water > 0.6:
		w = OffGround.SWIM.duplicate()
	elif planted:
		w = {"drop": 0.075, "pitch": 0.2, "back": 0.075, "neck": -0.35, "head": 0.12}
		w.merge({"tail": -0.35, "front": 0.11, "hind": -0.05, "ears": 0.6})
	elif low:
		w = {"drop": 0.1, "pitch": -0.04, "neck": -1.3, "head": 0.95, "tail": -0.5, "ears": 1.5}
	elif pull > 0.1 and speed < 3.0:
		w = {"drop": 0.05 * pull, "pitch": -0.14 * pull, "back": -0.05 * pull}
		w.merge({"neck": -0.55 * pull, "head": 0.4 * pull, "tail": 0.3, "hind": 0.07 * pull})
		w["ears"] = 0.4 * pull
	elif speed > MOVING:
		w = {"neck": -0.18 * go - 0.35 * _run, "head": 0.12 * go + 0.25 * _run}
		w.merge({"tail": 0.85 - 1.0 * _run, "ears": 0.25 * go + 0.9 * _run, "drop": 0.025 * _run})
		w["roll"] = clampf(turn * speed * 0.012, -0.24, 0.24)
	elif _idle > SIT_AFTER or sitting:
		w = {"sit": 1.0, "neck": 0.05, "head": -0.1, "tail": -0.2}
	else:
		w = {"tail": 1.0 if alert else 0.35}
	return w


## The tail and ears swing after the body on a loose spring.
func _follow_through(dt: float) -> void:
	var push := clampf(turn, -8.0, 8.0) * 0.09
	var left := minf(dt, 0.1)
	while left > 0.0:
		var h := minf(left, 0.01)
		_swing_rate += ((push - _swing) * 90.0 - _swing_rate * 9.0) * h
		_swing += _swing_rate * h
		left -= h
	# a blink every few seconds, never on the beat
	var beat := fposmod(_time * 0.31 + sin(_time * 0.21) * 0.4, 1.0)
	_blink = 1.0 if beat < 0.035 else 0.0


func _set_trunk() -> void:
	var breathe := sin(_time * 2.4) * 0.003 * (1.0 - _run)
	var bounce := 0.0
	var rock := 0.0
	if air >= 0.0:
		rock = lerpf(0.5, -0.42, air)  # nose up, then nose down
	else:
		var go := minf(_pace / 4.0, 1.0)
		var trot := absf(sin(phase * TAU)) * 0.028 * go
		bounce = lerpf(trot, sin(phase * TAU + 0.6) * 0.045 + 0.02, _run) * _gait
		rock = sin(phase * TAU - 0.5) * 0.17 * _run * _gait
	if planted and pull > 0.3:
		rock += sin(_time * 34.0) * 0.012 * pull  # straining
	if act == DogBusiness.Act.DIG:
		bounce += sin(_time * 22.0) * 0.008
	var sit := _pose["sit"]
	var y := _trunk_y() - _pose["drop"] * _leg_scale + bounce * _leg_scale + breathe
	var tilt := _pose["pitch"] + rock + sit * 0.62
	# she folds at the shoulders when she sits: the chest stays, the rump drops
	var hinge := Vector3(0.0, 0.0, -0.2 * _length)
	var rot := Basis(Vector3.RIGHT, tilt) * Basis(Vector3.BACK, _pose["roll"])
	var keep := hinge - Basis(Vector3.RIGHT, sit * 0.62) * hinge
	var at := Vector3(0.0, y, _pose["back"]) + keep
	trunk.transform = Transform3D(rot, at)


func _set_head(dt: float) -> void:
	var nod := sin(phase * TAU * 2.0) * 0.035 * (1.0 - _run) * _gait
	var look := clampf(turn * 0.09, -0.5, 0.5)
	var cock := 0.0
	if act == DogBusiness.Act.SNIFF and speed <= MOVING:
		nod = sin(_time * 17.0) * 0.05
		look = sin(_time * 1.9) * 0.3
	elif act == 0 and not planted and pull < 0.1 and speed <= MOVING:
		look += sin(_time * 0.7) * sin(_time * 0.43 + 1.0) * 0.55
		cock = sin(_time * 0.37) * 0.16
	var level := -trunk.rotation.x * 0.8
	var up := 0.0
	if look_at_point.is_finite():
		var to := look_at_point / _size - trunk.transform * (NECK_AT + HEAD_AT)
		up = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.8, 0.9)
		look = clampf(atan2(-to.x, -to.z), -1.5, 1.5)
		cock = 0.0
	var aim := _gaze.step(Vector3(up, look, cock), GAZE, dt)
	neck.rotation = Vector3(_pose["neck"] + level * 0.6 + nod + aim.x * 0.35, aim.y * 0.45, 0.0)
	collar.settle(neck.transform, dt)
	head.rotation = Vector3(
		_pose["head"] + level * 0.4 - nod * 0.6 + aim.x * 0.6, aim.y * 0.55, aim.z + _cocked
	)
	for eye in eyes:
		var lead := Vector2(clampf(-aim.y * 0.5, -0.25, 0.25), clampf(aim.x * 0.4, -0.2, 0.2))
		eye.look(lead, 0.0 if _blink > 0.0 else face.lids(), face.slant())
	_rims[0].visible = _blink == 0.0 and face.lids() > 0.5  # the lid has her lashes then
	face.show(_skull, jaw, _tongue)
	var bob := absf(sin(phase * TAU)) * minf(speed / 6.0, 1.0)
	for i in ears.size():
		var side := -1.0 if i == 0 else 1.0
		var laid := _pose["ears"]
		var drop: bool = DogBreeds.breed(breed)["ear"] == "drop"
		if drop:
			var out := 0.2 + bob * 0.35 + laid * 0.55
			ears[i].rotation = Vector3(laid * 0.5, 0.0, side * out + _swing * 0.5)
		else:
			var spread := -side * (0.24 + laid * 0.25)
			var out := 0.0
			if breed == "mutt":  # hers fold outward, and never quite agree
				out = -side * 0.45
				spread = -side * ((0.75 if i == 0 else 0.4) + laid * 0.2)
			ears[i].rotation = Vector3(laid * 0.75 + bob * 0.12, out, spread + _swing * 0.4)
			var fold := ears[i].get_node_or_null("Leaf/Fold") as Node3D
			if fold != null:
				fold.rotation.x = 0.25 + bob * 0.6 - laid * 0.2


func _set_tail(dt: float) -> void:
	var happy := clampf(_pose["tail"], -1.0, 1.0)
	_beat += (15.0 if speed > MOVING else 8.5) * dt
	_wag = lerpf(_wag, 0.0 if planted else 1.0, 1.0 - exp(-BLEND * dt))
	var wide := _wag * (0.12 + 0.3 * maxf(happy, 0.0)) * (1.0 - _run * 0.7)
	for i in tail_links.size():
		var late := i * 0.7
		var wag := sin(_beat - late) * wide - _swing * (0.5 + i * 0.4)
		# links point up +y: lean the root back, then curl each up a little
		var lean := (
			lerpf(2.2, 0.35, happy * 0.5 + 0.5) if i == 0 else -0.12 - maxf(happy, 0.0) * 0.6
		)
		tail_links[i].rotation = Vector3(lean, 0.0, 0.0)
		tail_links[i].rotate_object_local(Vector3.BACK, wag)


## Where leg `i`'s ankle belongs on the ground, before the ground is felt.
func _paw_target(i: int) -> Vector3:
	var front := i < Leg.HIND_LEFT
	var side := -1.0 if i % 2 == 0 else 1.0
	var root := SHOULDER if front else HIP
	var at := Vector3(root.x * side, PAW_Y, (root.z + (0.0 if front else 0.015)) * _length)
	var sit := _pose["sit"]
	if front:
		at.z -= _pose["front"]
		at.x += side * _pose["front"] * 0.25
	else:
		at.z += _pose["hind"]
		at.z = lerpf(at.z, 0.09 * _length, sit)
		at.x += side * 0.045 * sit
	if air >= 0.0:
		return at + OffGround.leap(front, air) * _leg_scale
	if water > 0.6:
		return at + OffGround.paddle(front, i, _time) * _leg_scale
	if _gait > 0.001:
		var turnover := lerpf(TROT_PHASE[i], RUN_PHASE[i], _run)
		var p := fposmod(phase + turnover, 1.0)
		var duty := lerpf(0.56, 0.36, _run)
		var stride := lerpf(TROT_STRIDE, RUN_STRIDE, _run) * _stride()
		var reach := minf(stride * duty * 0.5, REACH_MOST * lerpf(1.0, 1.25, _run) * _leg_scale)
		if p < duty:
			at.z += lerpf(-reach, reach, p / duty) * _gait
		else:
			var u := (p - duty) / (1.0 - duty)
			at.z += lerpf(reach, -reach, smoothstep(0.0, 1.0, u)) * _gait
			at.y += (
				sin(u * PI) * LIFT * _leg_scale * lerpf(0.5, 1.2, minf(_pace / 5.0, 1.0)) * _gait
			)
	if act == DogBusiness.Act.DIG and front and speed <= MOVING:
		var u := fposmod(_time * 3.6 + (0.5 if i == 0 else 0.0), 1.0)
		at.z += -0.1 + sin(u * TAU) * 0.085
		at.y += maxf(0.0, cos(u * TAU)) * 0.09
	if i == Leg.HIND_RIGHT and _pose["lift"] > 0.01:
		at += Vector3(0.2, 0.27 * _leg_scale, 0.05) * _pose["lift"]
	return at


func _set_leg(i: int) -> void:
	var front := i < Leg.HIND_LEFT
	var side := -1.0 if i % 2 == 0 else 1.0
	var k := _leg_scale
	var root := (SHOULDER if front else HIP) * Vector3(side, 1.0, _length)
	var hip := trunk.transform * root
	var ankle := _paw_target(i)
	var parts: Array = legs[i]
	var upper: Node3D = parts[0]
	var lower: Node3D = parts[1]
	var paw: Node3D = parts[parts.size() - 1]
	if front:
		var knee := bend(hip, ankle, UPPER * k, LOWER * k, Vector3.BACK)
		ankle = reach_of(hip, ankle, (UPPER + LOWER) * k)
		hang(upper, hip, knee)
		hang(lower, knee, ankle)
	else:
		var hock_rest := HOCK.lerp(Vector3(0.0, 0.03, 0.115), _pose["sit"])
		var hock_at := ankle + hock_rest * k
		var knee := bend(hip, hock_at, THIGH * k, SHANK * k, Vector3.FORWARD)
		var hock := reach_of(hip, hock_at, (THIGH + SHANK) * k)
		ankle += hock - hock_at
		var hock_part: Node3D = parts[2]
		hang(upper, hip, knee)
		hang(lower, knee, hock)
		hang(hock_part, hock, ankle)
	paw.position = ankle
	paw.rotation.x = -clampf((ankle.y - PAW_Y) * 6.0, 0.0, 0.9)


## `to`, no further from `from` than `most`.
static func reach_of(from: Vector3, to: Vector3, most: float) -> Vector3:
	var d := to - from
	return from + d.limit_length(most * 0.998)


## The joint between two bones of lengths `a` and `b` that run from `from`
## to `to`, bending toward `pole`.
static func bend(from: Vector3, to: Vector3, a: float, b: float, pole: Vector3) -> Vector3:
	var end := reach_of(from, to, a + b)
	var d := end - from
	var span := maxf(d.length(), absf(a - b) + 0.001)
	var way := d.normalized()
	var along := (a * a - b * b + span * span) / (2.0 * span)
	var out := sqrt(maxf(a * a - along * along, 0.0))
	var side := (pole - way * pole.dot(way)).normalized()
	return from + way * along + side * out


## Stands a bone hanging down its -y from `from` toward `to`.
static func hang(n: Node3D, from: Vector3, to: Vector3) -> void:
	var up := (from - to).normalized()
	var right := up.cross(Vector3.BACK).normalized()
	n.transform = Transform3D(Basis(right, up, right.cross(up)), from)
