class_name GatTail
extends MeshInstance3D
## El Gat's tail, a rolled rug with a mind of its own: a tube through six
## points that go from one shape to another, in his sculpture's frame (+x is
## his front). The leash goes round the end of it (GatSim.tail).

const RINGS := 22
const SIDES := 12
const ROOT := Vector3(-1.95, 1.33, 0.0)
const THICK: Array[float] = [0.3, 0.235, 0.22, 0.2, 0.185, 0.16]
const COLOR := Color("#5a4431")
const WORN := Color("#a5763c")
## Up and curled over, as the statue has it.
const CURL: Array[Vector3] = [
	Vector3(-1.95, 1.33, 0.0),
	Vector3(-2.42, 1.62, 0.02),
	Vector3(-2.5, 2.02, 0.04),
	Vector3(-2.24, 2.2, 0.06),
	Vector3(-1.95, 2.04, 0.08),
	Vector3(-1.9, 1.86, 0.09),
]
const UP: Array[Vector3] = [
	Vector3(-1.95, 1.33, 0.0),
	Vector3(-2.45, 1.5, 0.0),
	Vector3(-2.72, 1.9, 0.0),
	Vector3(-2.72, 2.35, 0.0),
	Vector3(-2.6, 2.75, 0.0),
	Vector3(-2.75, 3.05, 0.0),
]
## Straight out behind him, as low as a leash.
const OUT: Array[Vector3] = [
	Vector3(-1.95, 1.33, 0.0),
	Vector3(-2.4, 1.1, 0.0),
	Vector3(-2.85, 0.78, 0.0),
	Vector3(-3.3, 0.58, 0.0),
	Vector3(-3.75, 0.5, 0.0),
	Vector3(-4.15, 0.52, 0.0),
]

var _at := PackedVector3Array(CURL)
var _time := 0.0
var _swing := 0.0
var _way := 1.0
var _sweeping := false
var _index: PackedInt32Array
var _colors := PackedColorArray()


func _init() -> void:
	mesh = ArrayMesh.new()
	material_override = Statues.bronze()
	_index = RopeView.tube_index(RINGS, SIDES)
	for r in RINGS:
		var worn := smoothstep(0.55, 1.0, float(r) / (RINGS - 1)) * 0.7
		for _s in SIDES:
			_colors.append(COLOR.lerp(WORN, worn))
	_draw_tube()


## `much` is how far a warning has run; `body` is where his body is, which
## the tail's root goes with and its end, when it rests on the ground, does not.
func act(what: String, delta: float, much: float, body: Node3D) -> void:
	_time += delta
	var goal := CURL
	var sway := 0.0
	match what:
		"statue":
			pass
		"lash":
			goal = OUT
			sway = 1.25 * _way * smoothstep(0.0, 0.8, much)
		"sweep":
			goal = OUT
			sway = -1.35 * _way
		"sulk":
			goal = _hoop(body)
			sway = 0.0
		"crouch":
			goal = OUT
			sway = 0.3 * sin(_time * 7.0)
		"leap":
			goal = OUT
		"down":
			goal = OUT
			sway = 0.5
		_:
			goal = UP
			sway = 0.25 * sin(_time * 1.7)
	# each sweep starts from the other side
	if _sweeping and what != "sweep":
		_way = -_way
	_sweeping = what == "sweep"
	_swing = lerpf(_swing, sway, 1.0 - exp(-(9.0 if _sweeping else 6.0) * delta))
	var k := 1.0 - exp(-(5.0 if what == "sulk" else 8.0) * delta)
	for i in _at.size():
		var bent := Basis(Vector3.UP, _swing * (0.35 + 0.65 * i / 5.0))
		_at[i] = _at[i].lerp(ROOT + bent * (goal[i] - ROOT), k)
	_draw_tube()


func end() -> Vector3:
	return _at[_at.size() - 1]


## Up, over and down to the ground behind him: a dog goes under it and the
## leash goes round its end, which stands where the sim has it.
static func _hoop(body: Node3D) -> Array[Vector3]:
	var back := body.transform.affine_inverse()
	var x := -GatSim.POST
	var out: Array[Vector3] = [ROOT]
	for p: Vector3 in [
		Vector3(-2.55, 1.7, 0.0),
		Vector3(-3.25, 1.72, 0.0),
		Vector3(x + 0.05, 1.25, 0.0),
		Vector3(x, 0.62, 0.0),
		Vector3(x, 0.02, 0.0),
	]:
		out.append(back * p)
	return out


func _draw_tube() -> void:
	var center := PackedVector3Array()
	center.resize(RINGS)
	RopeView.sample_catmull_rom(_at, center)
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var normal := Vector3.BACK
	for i in RINGS:
		var u := float(i) / (RINGS - 1)
		var along := (center[mini(RINGS - 1, i + 1)] - center[maxi(0, i - 1)]).normalized()
		normal = (normal - along * normal.dot(along)).normalized()
		var side := along.cross(normal)
		var k := mini(4, floori(u * 5.0))
		var r := lerpf(THICK[k], THICK[k + 1], u * 5.0 - k)
		# the end is round
		var tip := maxf(0.0, 1.0 - (RINGS - 1 - i) / 2.0)
		r *= sqrt(maxf(0.0, 1.0 - tip * tip)) if tip > 0.0 else 1.0
		for s in SIDES:
			var a := TAU * s / SIDES
			var out := normal * cos(a) + side * sin(a)
			pos.append(center[i] + out * r)
			nor.append(out.lerp(along, tip).normalized())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = nor
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _index
	var tube: ArrayMesh = mesh
	tube.clear_surfaces()
	tube.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
