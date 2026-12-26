class_name GatBody
extends Node3D
## El Gat's body: the bronze cat of the Raval in pieces that move
## (tools/sculpt/statues.py), his feet at the origin and his front at -z.
## GatView poses him by the sim, a film by its keys. He is bronze and very
## fat, so he does it all with his weight: he sinks over his feet, he does not
## bend his legs.

const ACTS: Array[String] = [
	"statue",
	"stand",
	"walk",
	"aim",
	"swat",
	"sore",
	"lash",
	"sweep",
	"crouch",
	"leap",
	"down",
	"sulk",
	"nose",
]
const MODEL := preload("res://view/models/gat.glb")
## In the sculpture's frame, which looks along +x; as in statues.py.
const HEAD := Vector3(2.14, 1.84, 0.0)
const EYE := Vector3(0.4, 0.13, 0.235)
const HIPS: Array[Vector3] = [
	Vector3(1.06, 0.9, 0.53),
	Vector3(1.06, 0.9, -0.53),
	Vector3(-1.5, 0.9, 0.53),
	Vector3(-1.5, 0.9, -0.53),
]
const NOSE := Vector3(2.74, 1.82, 0.0)
const PIVOT := Vector3(-0.4, 0.95, 0.0)  # what his body tips about
const BLINK_EVERY := 4.3  # s
const LID_UP := 2.45  # rad, out of sight in his brow
const STRIDE := 0.32  # m
const PACE := 6.2  # rad/s

## What each act asks of him: how far his body sinks (m) and goes forward,
## tips (rad, + nose up), and his head's drop, reach and nod.
const POSES: Dictionary[String, Array] = {
	"statue": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	"stand": [0.04, 0.0, 0.0, 0.0, 0.0, -0.05],
	"walk": [0.06, 0.0, 0.0, 0.05, 0.06, -0.08],
	"aim": [0.1, -0.15, 0.07, 0.0, 0.0, -0.2],
	"swat": [0.24, 0.3, -0.16, 0.12, 0.1, -0.2],
	"sore": [0.2, -0.1, -0.05, 0.5, 0.2, -0.6],
	"lash": [0.05, 0.0, 0.04, 0.0, 0.0, 0.1],
	"sweep": [0.1, 0.0, -0.05, 0.05, 0.0, 0.0],
	"crouch": [0.42, 0.0, -0.17, 0.25, 0.1, 0.12],
	"leap": [-0.1, 0.0, 0.1, 0.0, 0.2, -0.1],
	"down": [0.62, 0.0, -0.04, 0.42, 0.15, -0.2],
	"sulk": [0.34, 0.0, 0.2, 0.1, 0.0, 0.1],
	"nose": [0.42, 0.1, -0.13, 0.4, 0.2, 0.0],
}
## How far each act shuts his eyes, 0 to 1.
const LIDS: Dictionary[String, float] = {
	"statue": 0.0,
	"stand": 0.28,
	"walk": 0.28,
	"sore": 0.42,
	"lash": 0.36,
	"sweep": 0.36,
	"down": 0.55,
	"sulk": 0.5,
	"nose": 0.15,
}

var tail := GatTail.new()
var _frame := Node3D.new()
var _torso := Node3D.new()
var _head := Node3D.new()
var _legs: Array[Node3D] = []
var _eyes: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _pose := PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
var _time := 0.0
var _shut := 0.0
var _turned := 0.0
var _wide := 0.0
var _raise := 0.0
var _splay := 0.0
var _air := 0.0
var _step := 0.0


func _init() -> void:
	add_child(_frame)
	_frame.rotation.y = PI * 0.5
	_frame.add_child(_torso)
	_torso.add_child(_head)
	_torso.add_child(tail)
	var made := _pieces()
	_piece(made["gat_trunk"], _torso)
	_piece(made["gat_head"], _head)
	_head.position = HEAD
	for hip in HIPS:
		var leg := _piece(made["gat_leg"], _frame)
		leg.position = hip
		_legs.append(leg)
	for side: float in [1.0, -1.0]:
		var eye := Node3D.new()
		eye.position = EYE * Vector3(1.0, 1.0, side)
		eye.rotation.y = -0.32 * side
		_head.add_child(eye)
		SkinMesh.part(eye, made["gat_eye"], _glass())
		var ball := Node3D.new()
		eye.add_child(ball)
		SkinMesh.part(ball, made["gat_slit"], _glass())
		_eyes.append(ball)
		var lid := Node3D.new()
		eye.add_child(lid)
		_piece(made["gat_lid"], lid)
		_lids.append(lid)
	act("statue", 1.0)


## Moves him into `what` (ACTS) over `delta` seconds. `much`, 0 to 1, is how
## far a warning has run; `at` is what he looks at, in his own frame, or INF.
func act(what: String, delta: float, much := 0.0, at := Vector3.INF) -> void:
	_time += delta
	var fast := what in ["swat", "sweep", "leap", "down"]
	var k := 1.0 - exp(-(16.0 if fast else 7.0) * delta)
	var goal: Array = POSES[what]
	for i in _pose.size():
		var to: float = goal[i]
		_pose[i] = lerpf(_pose[i], to, k)
	var alive := 0.0 if what == "statue" else 1.0
	var sink := _pose[0] - 0.018 * sin(_time * 1.9) * alive
	var roll := 0.0
	var yaw := 0.0
	match what:
		"walk":
			_step += delta * PACE
			roll = sin(_step) * 0.045
		"crouch":
			# the back end goes, faster as he makes up his mind
			yaw = sin(_time * (9.0 + 9.0 * much)) * 0.075 * minf(1.0, much * 3.0)
			roll = yaw * 0.6
		"down":
			roll = sin(_time * 5.0) * 0.03
	var turned := (
		Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, _pose[2]) * Basis(Vector3.RIGHT, roll)
	)
	_torso.basis = turned
	_torso.position = PIVOT - turned * PIVOT + Vector3(_pose[1], -sink, 0.0)
	_nod(what, k, at)
	_walk_legs(what, delta, much, k)
	tail.act(what, delta, much, _torso)
	_look(what, delta, at, much)


## Where a point of the statue's head, such as his nose, is now.
func where(point: Vector3) -> Vector3:
	return transform * (_frame.transform * (_torso.transform * (_head.transform * (point - HEAD))))


## Where the end of his tail is now.
func tail_end() -> Vector3:
	return transform * (_frame.transform * (_torso.transform * tail.end()))


func _nod(what: String, k: float, at: Vector3) -> void:
	var seen := 0.0
	if at.is_finite():
		seen = clampf(atan2(-at.x, -at.z), -0.75, 0.75)
	if what == "sulk":
		seen = 0.45  # not looking
	elif what == "down":
		seen = sin(_time * 9.0) * 0.22
	elif what == "sore":
		seen = -0.3
	_turned = lerpf(_turned, seen, k * 0.7)
	_head.position = HEAD + Vector3(_pose[4], -_pose[3], 0.0)
	_head.basis = Basis(Vector3.UP, _turned) * Basis(Vector3.BACK, _pose[5] - _pose[2] * 0.7)


## His feet stay on the ground while his body goes about above them; the
## right forepaw is the one he hits with.
func _walk_legs(what: String, delta: float, much: float, k: float) -> void:
	var up := 0.0
	match what:
		"aim":
			up = smoothstep(0.0, 0.7, much)
		"swat":
			up = -0.35
		"sore":
			up = 0.42 + 0.1 * sin(_time * 24.0)
	_raise = lerpf(_raise, up, 1.0 - exp(-(26.0 if what == "swat" else 9.0) * delta))
	_splay = lerpf(_splay, float(what == "down"), k)
	_air = lerpf(_air, float(what == "leap"), k)
	for i in _legs.size():
		var front := i < 2
		var side := 1.0 if i % 2 == 0 else -1.0
		var at := HIPS[i]
		var swing := 0.0
		if what == "walk":
			var phase := _step + (0.0 if (i == 0 or i == 3) else PI)
			at.x += sin(phase) * STRIDE * 0.5
			at.y += maxf(0.0, cos(phase)) * 0.14
			swing = sin(phase) * 0.18
		if _air > 0.01:
			at = at.lerp(_torso.transform * HIPS[i], _air)
			swing += _air * (1.0 if front else -1.1)
		if i == 0:
			swing += _raise * 1.35
			at += Vector3(0.25 * maxf(0.0, -_raise) * 3.0, maxf(0.0, _raise) * 0.42, 0.0)
		# sunk over them, his legs go in under him
		var under := clampf((HIPS[i].y - (_torso.transform * HIPS[i]).y) / 0.4, 0.0, 1.0)
		at.z -= side * 0.24 * under * (1.0 - _splay) * (1.0 - _air)
		var out := Basis(Vector3.RIGHT, -side * 0.85 * _splay)
		at += Vector3(
			0.25 * _splay * (1.0 if front else -1.0), -0.32 * _splay, side * 0.42 * _splay
		)
		_legs[i].basis = Basis(Vector3.BACK, swing) * out
		_legs[i].position = at


func _look(what: String, delta: float, at: Vector3, much: float) -> void:
	var shut: float = LIDS.get(what, 0.12)
	if what != "statue" and fmod(_time, BLINK_EVERY) < 0.16:
		shut = 1.0
	_shut = move_toward(_shut, shut, delta * 9.0)
	# a cat about to pounce is all pupil
	var wide := 1.0 if what == "leap" else (much if what in ["crouch", "aim"] else 0.0)
	_wide = move_toward(_wide, wide, delta * 5.0)
	var down := 0.0
	if at.is_finite():
		down = clampf(atan2(at.y - HEAD.y, Vector2(at.x, at.z).length()), -0.35, 0.2)
	for i in 2:
		_lids[i].rotation.z = LID_UP * (1.0 - _shut)
		_eyes[i].rotation.z = lerpf(_eyes[i].rotation.z, down, 0.2)
		_eyes[i].scale = Vector3(1.0, 1.0, 0.62 + 0.95 * _wide)


static func _pieces() -> Dictionary[String, Mesh]:
	var out: Dictionary[String, Mesh] = {}
	var whole := MODEL.instantiate()
	for mi: MeshInstance3D in whole.find_children("*", "MeshInstance3D", true, false):
		out[str(mi.name)] = mi.mesh
	whole.free()
	return out


## His eyes are the one thing about him that is not bronze.
static func _glass() -> StandardMaterial3D:
	var m := Statues.bronze()
	m.metallic = 0.0
	m.roughness = 0.12
	return m


static func _piece(mesh: Mesh, on: Node3D) -> MeshInstance3D:
	return SkinMesh.part(on, mesh, Statues.bronze())
