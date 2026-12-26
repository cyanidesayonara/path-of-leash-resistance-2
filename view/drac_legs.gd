class_name DracLegs
extends Node3D
## El Drac's four feet. Each stays where it was put until his body has gone
## on without it, and then it steps: two at a time, crosswise, as a
## salamander does. Everything here is in his body's own frame, but a foot
## remembers where it stands in the walk.

const JOINTS: Array[int] = [0, 0, 5, 5]
const HIP := Vector3(0.3, 0.36, 0.0)
const FOOT := Vector3(0.72, 0.0, -0.1)
const KNEE_OUT := 0.2  # m
const KNEE_UP := 0.27
const REACH := 0.3  # m a foot is left behind before it steps
const HIGH := 0.16  # m
const LOST := 1.6  # m, farther than this it was never walked
const GLAZE := Color("#e0a32e")
const FOREARM: Array[Vector4] = [
	Vector4(0.12, 0.0, 0.0, 0.0),
	Vector4(0.08, 0.0, 0.1, 0.1),
	Vector4(0.0, 0.0, 0.135, 0.135),
	Vector4(-0.5, 0.0, 0.115, 0.115),
	Vector4(-1.0, 0.0, 0.1, 0.1),
	Vector4(-1.06, 0.0, 0.07, 0.07),
	Vector4(-1.1, 0.0, 0.0, 0.0),
]

## How far his feet are thrown out from under him, 0 to 1.
var splay := 0.0
var _uppers: Array[Node3D] = []
var _lowers: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _at := PackedVector3Array()
var _from := PackedVector3Array()
var _was := PackedVector3Array()
var _t := PackedFloat64Array([1.0, 1.0, 1.0, 1.0])
var _time := 0.0


func _init() -> void:
	var tiles := DracSkin.paint()
	var limb := DracSkin.mesh(FOREARM, 14, Callable(), DracSkin.plain)
	for i in 4:
		_uppers.append(SkinMesh.part(self, limb, tiles))
		_lowers.append(SkinMesh.part(self, limb, tiles))
		_feet.append(_foot())


## `frames` are his joints', `on` where his body's frame is in the walk.
func step(frames: Array[Transform3D], on: Transform3D, size: float, delta: float) -> void:
	_time += delta
	if _at.is_empty():
		for i in 4:
			_at.append(on * _rest(frames, i, size))
		_from = _at.duplicate()
		_was = _at.duplicate()
	var back := on.affine_inverse()
	for i in 4:
		var rest := on * _rest(frames, i, size)
		var pace := (rest - _was[i]) / maxf(delta, 0.001)
		_was[i] = rest
		if _at[i].distance_to(rest) > LOST:
			_at[i] = rest
			_t[i] = 1.0
		var other := 1 if i in [0, 3] else 0
		var free := _t[other] >= 1.0 and _t[3 - other] >= 1.0
		var behind := _at[i].distance_to(rest)
		if _t[i] >= 1.0 and behind > REACH * size * (1.0 if free else 1.9):
			_t[i] = 0.0
			_from[i] = _at[i]
		var up := 0.0
		if _t[i] < 1.0:
			var time := clampf(REACH * 1.3 / maxf(pace.length(), 0.1), 0.07, 0.2)
			_t[i] = minf(1.0, _t[i] + delta / time)
			# down again as far ahead as it was left behind
			var ahead := pace.limit_length(6.0) * 0.045
			_at[i] = _from[i].lerp(rest + ahead, smoothstep(0.0, 1.0, _t[i]))
			up = sin(PI * _t[i]) * HIGH
		var f := frames[JOINTS[i]]
		_place(i, f, back * _at[i] + f.basis.y * up * size, size)


func _rest(frames: Array[Transform3D], i: int, size: float) -> Vector3:
	var side := 1.0 if i % 2 == 0 else -1.0
	var out := FOOT + Vector3(0.22 * splay, 0.0, 0.0)
	return frames[JOINTS[i]] * (Vector3(out.x * side, out.y, out.z) * size)


func _place(i: int, f: Transform3D, foot: Vector3, size: float) -> void:
	var side := 1.0 if i % 2 == 0 else -1.0
	var hip := f * (Vector3(HIP.x * side, HIP.y * (1.0 - 0.45 * splay), 0.0) * size)
	var bend := f.basis * Vector3(KNEE_OUT * side, KNEE_UP * (1.0 - 0.6 * splay), 0.08)
	var knee := hip.lerp(foot, 0.5) + bend * size
	var ankle := foot + f.basis.y * 0.07 * size
	_stretch(_uppers[i], hip, knee, 1.0 * size)
	_stretch(_lowers[i], knee, ankle, 0.8 * size)
	_feet[i].position = foot
	var out := Basis(Vector3.UP, -side * 0.4)
	_feet[i].basis = f.basis * out * Basis.from_scale(Vector3.ONE * size)


static func _stretch(limb: Node3D, a: Vector3, b: Vector3, thick: float) -> void:
	var way := b - a
	var far := maxf(way.length(), 0.01)
	var up := Vector3.UP if absf(way.y) < far * 0.95 else Vector3.RIGHT
	var turned := Basis.looking_at(way / far, up)
	limb.transform = Transform3D(turned * Basis.from_scale(Vector3(thick, thick, far)), a)


## A flat palm and four round toes, all glazed.
func _foot() -> Node3D:
	var out := Node3D.new()
	add_child(out)
	var glaze := SkinMesh.flat(GLAZE, 0.3)
	Carved.ball(out, Vector3(0.12, 0.06, 0.14), Vector3(0.0, 0.05, -0.02), glaze)
	for k in 4:
		var a := (k - 1.5) * 0.52
		var tip := Vector3(sin(a) * 0.24, 0.035, -0.02 - cos(a) * 0.24)
		Carved.limb(out, Vector3(0.0, 0.05, -0.04), tip, 0.045, 0.035, glaze)
		Carved.ball(out, Vector3(0.048, 0.036, 0.048), tip, glaze)
	Carved.weld(out)
	return out
