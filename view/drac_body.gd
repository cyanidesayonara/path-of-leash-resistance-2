class_name DracBody
extends Node3D
## El Drac's body: the mosaic salamander of Park Güell, his front at -z and
## his belly at 0. DracView lays him along the sim's joints; in a film he
## lies along a bend of his own, which runs through him while he walks.

const ACTS: Array[String] = [
	"statue",
	"peek",
	"stand",
	"walk",
	"gulp",
	"spit",
	"wet",
	"lie",
	"sniff",
	"chase",
	"knot",
	"down",
	"hug",
	"nose",
]
const STATUE := 0.42  # his size on the stairs
const GROW := 0.9  # s from that to his own
## What he does in a film on his plinth, without growing.
const ON_PLINTH: Array[String] = ["statue", "peek", "gulp", "spit"]
const SPITS := 6.6  # m, in a film, at his own size
## What each act asks of him: his neck's lift (m), his head's nod (rad, + up)
## and reach (m), how wide his mouth is, his cheeks, and how flat he lies.
const POSES: Dictionary[String, Array] = {
	"statue": [0.16, 0.16, 0.0, 0.0, 0.0, 1.0],
	"peek": [0.16, 0.16, 0.0, 0.0, 0.0, 1.0],
	"stand": [0.14, 0.05, 0.0, 0.05, 0.0, 1.0],
	"walk": [0.1, 0.0, 0.0, 0.06, 0.0, 0.98],
	"gulp": [0.34, 0.42, -0.08, 0.0, 1.0, 1.05],
	"spit": [0.08, -0.05, 0.06, 0.95, 0.35, 0.92],
	"wet": [-0.02, -0.3, 0.0, 0.3, 0.1, 0.86],
	"lie": [-0.13, -0.02, 0.0, 0.0, 0.0, 0.76],
	"sniff": [-0.16, -0.32, 0.08, 0.05, 0.0, 0.95],
	"chase": [-0.06, 0.02, 0.1, 0.55, 0.0, 0.88],
	"knot": [0.12, 0.3, 0.0, 0.45, 0.0, 0.95],
	"down": [-0.17, -0.1, 0.02, 0.35, 0.0, 0.7],
	"hug": [0.05, 0.1, 0.0, 0.05, 0.0, 0.95],
	"nose": [-0.13, 0.12, 0.05, 0.12, 0.0, 0.76],
}
## How far each act shuts his eyes.
const LIDS: Dictionary[String, float] = {
	"gulp": 0.35, "wet": 0.75, "sniff": 0.45, "chase": 0.25, "down": 0.62, "nose": 0.3
}
const BEND := 0.26  # m, how far a film's bend goes to either side
const COLUMN_R := 0.42  # m, the one he winds himself round

var trunk := DracTrunk.new()
## Of what he is at his full length: smaller when he is a statue.
var size := 1.0
var _head := DracHead.new()
var _legs := DracLegs.new()
var _jet := DracJet.new()
var _pose := PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0, 1.0])
var _time := 0.0
var _walked := 0.0
var _yaw := 0.0
var _frames: Array[Transform3D] = []


func _init() -> void:
	add_child(trunk)
	add_child(_head)
	add_child(_legs)
	add_child(_jet)
	_frames.resize(DracSim.JOINTS)


## Moves him into `what` (ACTS) in a film, along his own bend.
func act(what: String, delta: float, seen := Vector3.INF) -> void:
	if not what in ON_PLINTH:
		size = move_toward(size, 1.0, delta * (1.0 - STATUE) / GROW)
	elif what == "statue":
		size = move_toward(size, STATUE, delta * (1.0 - STATUE) / GROW)
	if what in ["walk", "chase"]:
		_walked += delta * (7.0 if what == "chase" else 3.6)
	var line := PackedVector3Array()
	for k in DracSim.JOINTS:
		var swing := sin(k * 0.62 - _walked + 0.5) * BEND * minf(1.0, k * 0.22)
		line.append(Vector3(swing * size, 0.0, k * DracSim.GAP * 0.95 * size))
	lay(line, Vector3.INF)
	pose(what, delta, seen)
	var from := transform.affine_inverse() * mouth()
	_jet.play(what == "spit", from, Vector3(from.x, 0.0, from.z - SPITS * size), delta)


## Puts his joints along `line`, his front first. `column` is what he has
## wound himself round, up off the ground, or INF.
func lay(line: PackedVector3Array, column: Vector3) -> void:
	for k in _frames.size():
		_frames[k] = _frame(line, k, column)


## The rest of him, once he is laid.
func pose(what: String, delta: float, seen := Vector3.INF) -> void:
	_time += delta
	var fast := what in ["spit", "down", "chase"]
	var k := 1.0 - exp(-(18.0 if fast else 7.0) * delta)
	var goal: Array = POSES[what]
	for i in _pose.size():
		var to: float = goal[i]
		_pose[i] = lerpf(_pose[i], to, k)
	trunk.lift = _pose[0]
	trunk.flat = _pose[5]
	trunk.lay(_frames, size, delta)
	_legs.splay = lerpf(_legs.splay, smoothstep(0.95, 0.72, _pose[5]), k)
	_legs.step(_frames, transform, size, delta)
	_nod(what, delta, seen, k)


## Where the water comes out, and where a dog can reach him.
func mouth() -> Vector3:
	return transform * (_head.transform * Vector3(0.0, -0.05, -0.55))


func nose() -> Vector3:
	return transform * (_head.transform * Vector3(0.0, 0.0, -0.62))


func _nod(what: String, delta: float, seen: Vector3, k: float) -> void:
	var neck := trunk.neck(_frames[0], 1.0)
	neck.origin = trunk.neck(_frames[0], size).origin
	var yaw := 0.0
	if seen.is_finite():
		var way := neck.affine_inverse() * seen
		yaw = clampf(atan2(-way.x, -way.z), -0.6, 0.6)
	match what:
		"statue", "peek", "lie", "chase":
			yaw *= 0.0 if what != "chase" else 0.5
		"sniff":
			yaw = sin(_time * 7.0) * 0.4
		"wet":
			yaw = sin(_time * 21.0) * 0.3 * float(fmod(_time, 1.1) < 0.55)
		"knot", "down":
			yaw = sin(_time * 5.0) * 0.3
	_yaw = lerpf(_yaw, yaw, k)
	var nod := _pose[1]
	if what == "gulp":
		nod += 0.05 * sin(_time * 26.0)
	var turned := neck.basis * Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, nod)
	var from := neck.origin + neck.basis * Vector3(0.0, 0.33 * size * _pose[5], 0.0)
	_head.transform = Transform3D(
		turned * Basis.from_scale(Vector3.ONE * size),
		from + neck.basis * Vector3(0.0, 0.0, -_pose[2] * size)
	)
	_head.gape = _pose[3]
	_head.puff = maxf(0.0, _pose[4])
	_head.seen = _head.transform.affine_inverse() * seen if seen.is_finite() else Vector3.INF
	_head.shut = _head.shut.lerp(_eyes(what), 1.0 - exp(-16.0 * delta))
	_head.pose(delta)


## A statue has its eyes shut. This one cannot help looking.
func _eyes(what: String) -> Vector2:
	if what == "lie":
		var peek := fmod(_time, 2.1)
		return Vector2(0.55 if peek > 1.3 and peek < 1.9 else 1.0, 1.0)
	if not what in ["statue", "peek"] and fmod(_time, DracHead.BLINK_EVERY) < 0.14:
		return Vector2.ONE
	var down: float = LIDS.get(what, 0.12)
	return Vector2(down, down)


## A joint's own frame: its back up, or out from the column it is wound on.
func _frame(line: PackedVector3Array, k: int, column: Vector3) -> Transform3D:
	var at := line[k]
	var ahead := line[maxi(0, k - 1)]
	var behind := line[mini(line.size() - 1, k + 1)]
	var back := behind - ahead
	back = back.normalized() if back.length_squared() > 1e-6 else Vector3.BACK
	var up := Vector3.UP
	if column.is_finite():
		var out := Vector3(at.x - column.x, 0.0, at.z - column.z)
		var on := smoothstep(0.15, 0.7, at.y - column.y)
		on *= smoothstep(DracWays.HUG_R + 0.7, DracWays.HUG_R + 0.15, out.length())
		if on > 0.0:
			var r := out.length()
			up = up.lerp(out / maxf(r, 0.01), on).normalized()
			var skin := column + out / maxf(r, 0.01) * minf(r, COLUMN_R)
			at = at.lerp(Vector3(skin.x, at.y, skin.z), on)
	var right := up.cross(back)
	right = right.normalized() if right.length_squared() > 1e-6 else Vector3.RIGHT
	return Transform3D(Basis(right, back.cross(right), back), at)
