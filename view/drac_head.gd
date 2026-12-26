class_name DracHead
extends Node3D
## El Drac's head: flat, wide and pleased with itself, a jaw that opens, and
## two eyes on top like a frog's. Its origin is where the neck ends, its front
## at -z.

const HALF := 26
const GOLD := Color("#e9b93a")
const LIP := Color("#c9553d")
const EYE := Vector3(0.2, 0.2, -0.17)
const HINGE := Vector3(0.0, -0.03, 0.02)
const LID_UP := 1.15  # rad, back in his head
const LID_DOWN := -1.0
const CHEEK := Vector3(0.3, 0.0, -0.14)
const BLINK_EVERY := 3.7  # s
## [z, y, half width, half height]
const UPPER: Array[Vector4] = [
	Vector4(0.16, 0.0, 0.05, 0.05),
	Vector4(0.12, 0.01, 0.21, 0.17),
	Vector4(0.0, 0.02, 0.3, 0.21),
	Vector4(-0.16, 0.03, 0.355, 0.215),
	Vector4(-0.32, 0.02, 0.335, 0.17),
	Vector4(-0.46, 0.005, 0.27, 0.125),
	Vector4(-0.57, -0.005, 0.18, 0.09),
	Vector4(-0.62, -0.01, 0.0, 0.0),
]
const LOWER: Array[Vector4] = [
	Vector4(0.08, -0.05, 0.0, 0.0),
	Vector4(0.02, -0.05, 0.24, 0.1),
	Vector4(-0.16, -0.05, 0.33, 0.12),
	Vector4(-0.34, -0.05, 0.305, 0.095),
	Vector4(-0.48, -0.045, 0.235, 0.07),
	Vector4(-0.57, -0.04, 0.14, 0.05),
	Vector4(-0.61, -0.04, 0.0, 0.0),
]
const PALATE := -0.045  # m, where the two halves meet

## 0 shut, 1 as wide as it goes.
var gape := 0.0
## How far his cheeks are blown out, and each eye shut, 0 to 1.
var puff := 0.0
var shut := Vector2.ZERO
## What he looks at, in his own frame, or INF.
var seen := Vector3.INF
var _jaw := Node3D.new()
var _cheeks: Array[MeshInstance3D] = []
var _lids: Array[Node3D] = []
var _balls: Array[Node3D] = []


func _init() -> void:
	var tiles := DracSkin.paint()
	var upper := func(p: Vector3, _n: Vector3) -> Vector3:
		return Vector3(p.x, maxf(p.y, PALATE), p.z)
	var face := func(p: Vector3, n: Vector3) -> Color:
		var brow := smoothstep(0.1, 0.05, absf(absf(p.x) - 0.13)) * smoothstep(-0.3, -0.42, p.z)
		return Color(smoothstep(0.02, -0.03, p.y), brow * float(n.y > 0.4), 0.0)
	SkinMesh.part(self, DracSkin.mesh(UPPER, HALF, upper, face), tiles)
	_jaw.position = HINGE
	add_child(_jaw)
	var lower := func(p: Vector3, _n: Vector3) -> Vector3:
		return Vector3(p.x, minf(p.y, PALATE - 0.005), p.z)
	var chin := func(_p: Vector3, _n: Vector3) -> Color: return Color(1.0, 0.0, 0.0)
	var jaw := SkinMesh.part(_jaw, DracSkin.mesh(LOWER, HALF, lower, chin), tiles)
	jaw.position = -HINGE
	_mouth()
	for side: float in [-1.0, 1.0]:
		var cheek := Carved.ball(self, Vector3.ONE * 0.1, CHEEK * Vector3(side, 1.0, 1.0), tiles)
		cheek.mesh = _bubble()
		_cheeks.append(cheek)
		_eye(side)
		var hole := SkinMesh.flat(Color("#1d3a55"), 0.6)
		Carved.ball(self, Vector3(0.022, 0.012, 0.022), Vector3(side * 0.09, 0.075, -0.53), hole)


func pose(delta: float) -> void:
	_jaw.rotation.x = -0.85 * gape
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_cheeks[i].scale = Vector3(0.12, 0.13, 0.17) * (0.55 + puff)
		_cheeks[i].position = CHEEK * Vector3(side, 1.0, 1.0)
		var down := shut.x if i == 0 else shut.y
		_lids[i].rotation.x = lerpf(LID_UP, LID_DOWN, down)
		var to := Vector2.ZERO
		if seen.is_finite():
			var way := _balls[i].get_parent_node_3d().transform.affine_inverse() * seen
			to = Vector2(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length()))
			to = to.clamp(Vector2(-0.6, -0.5), Vector2(0.6, 0.35))
		var k := 1.0 - exp(-9.0 * delta)
		_balls[i].rotation.y = lerpf(_balls[i].rotation.y, to.x, k)
		_balls[i].rotation.x = lerpf(_balls[i].rotation.x, to.y, k)


func _mouth() -> void:
	var red := SkinMesh.flat(LIP.darkened(0.45), 0.7)
	var roof := Carved.ball(self, Vector3(0.27, 0.012, 0.3), Vector3(0.0, PALATE, -0.24), red)
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Carved.ball(_jaw, Vector3(0.26, 0.012, 0.29), Vector3(0.0, PALATE, -0.24) - HINGE, red)
	var tongue := SkinMesh.flat(LIP, 0.45)
	Carved.ball(_jaw, Vector3(0.12, 0.03, 0.2), Vector3(0.0, PALATE + 0.02, -0.3) - HINGE, tongue)


func _eye(side: float) -> void:
	var on := Node3D.new()
	on.position = EYE * Vector3(side, 1.0, 1.0)
	on.rotation = Vector3(0.12, -side * 0.55, 0.0)
	add_child(on)
	var ball := Node3D.new()
	on.add_child(ball)
	Carved.ball(ball, Vector3.ONE * 0.098, Vector3.ZERO, SkinMesh.flat(GOLD, 0.12))
	var slit := SkinMesh.flat(Color("#101114"), 0.12)
	Carved.ball(ball, Vector3(0.026, 0.062, 0.02), Vector3(0.0, 0.0, -0.086), slit)
	var glint := SkinMesh.flat(Color.WHITE)
	glint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	Carved.ball(ball, Vector3.ONE * 0.013, Vector3(0.03, 0.04, -0.09), glint)
	_balls.append(ball)
	var lid := Node3D.new()
	on.add_child(lid)
	var half := SphereMesh.new()
	half.radius = 0.112
	half.height = 0.112
	half.is_hemisphere = true
	half.radial_segments = 20
	half.rings = 8
	var cap := SkinMesh.flat(Color("#3f9c8c"), 0.35)
	cap.cull_mode = BaseMaterial3D.CULL_DISABLED
	SkinMesh.part(lid, half, cap)
	_lids.append(lid)


## A round cheek in the same tiles as the rest of him, its UV in meters.
static func _bubble() -> ArrayMesh:
	var rings: Array[Vector4] = []
	for k in 7:
		var a := PI * k / 6.0
		rings.append(Vector4(cos(a), 0.0, sin(a), sin(a)))
	var small := func(p: Vector3, n: Vector3) -> Color: return DracSkin.plain(p, n)
	var made := DracSkin.arrays(rings, 16, Callable(), small)
	var uv: PackedVector2Array = made[Mesh.ARRAY_TEX_UV]
	for i in uv.size():
		uv[i] *= 0.24
	made[Mesh.ARRAY_TEX_UV] = uv
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made)
	return out
