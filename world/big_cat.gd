class_name BigCat
extends RefCounted
## The big bronze cat of the Rambla del Raval (docs/specs/raval.md), after
## Fernando Botero's: a barrel on four stumps, a small round face with its eyes
## wide open, and a tail like a rolled rug. It looks along +x, and is in one
## mesh inside its collider.

const KIND := "big_cat"
const BRONZE := Color("#3f3022")
const WARM := Color("#6d5233")  # rubbed by children, back, nose and paws
const DARK := Color("#1d1712")
const STONE := Color("#8d8a86")
const BASE := 0.22  # m
const SIDES := 24
const FLAT := Vector3(0.9, 1.0, 1.0)
const NECK := Vector3(-0.42, -0.14, 0.0)  # m from the head
const CHEEK := Vector3(0.33, 0.27, 0.33)  # m
const PUPIL := Vector3(0.045, 0.07, 0.05)  # m
## The barrel: how round, and how far along, from the rump to the chest (m).
const ROUND: Array[Vector2] = [
	Vector2(0.0, -2.2),
	Vector2(0.3, -2.17),
	Vector2(0.58, -2.03),
	Vector2(0.8, -1.76),
	Vector2(0.92, -1.4),
	Vector2(0.96, -1.0),
	Vector2(0.94, -0.5),
	Vector2(0.92, 0.0),
	Vector2(0.92, 0.5),
	Vector2(0.92, 1.0),
	Vector2(0.86, 1.4),
	Vector2(0.72, 1.76),
	Vector2(0.5, 2.0),
	Vector2(0.24, 2.11),
	Vector2(0.0, 2.14)
]


## The one mesh for `s`, in its node's frame; null for another's kind.
static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if s.kind.id != KIND:
		return null
	if not meshes.has(KIND):
		var t := ToyMesh.new()
		t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * s.half.y)
		_cat(t, s.half, cache)
		meshes[KIND] = t.mesh()
	return meshes[KIND]


static func _cat(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var bronze := ToyMesh.paint(cache, "_cat_bronze", BRONZE, 0.38, 0.65)
	var warm := ToyMesh.paint(cache, "_cat_warm", WARM, 0.28, 0.75)
	var dark := ToyMesh.paint(cache, "_cat_dark", DARK, 0.5, 0.4)
	var stone := ToyMesh.paint(cache, "_cat_stone", STONE, 0.6)
	t.box(stone, Vector3(half.x * 2.0, BASE, half.z * 2.0), Vector3.UP * BASE * 0.5)
	var body := Vector3(-0.35, BASE + 1.28, 0.0)  # coord-ok: a size
	# one barrel from rump to chest, a little flatter than it is wide
	var barrel := PackedVector2Array()
	for k in ROUND.size():
		barrel.append(ROUND[k])
	var lying := Basis(Vector3.BACK, -PI * 0.5) * Basis.from_scale(FLAT)
	t.lathe(bronze, barrel, body, SIDES, lying)
	_ball(t, warm, body + Vector3(-0.2, 0.47, 0.0), Vector3(1.5, 0.375, 0.5))  # coord-ok: a size
	for x: float in [-1.45, 1.05]:
		for side: float in [-1.0, 1.0]:
			var hip := Vector3(body.x + x, BASE, side * 0.52)
			t.cylinder(bronze, 0.34, 0.42, 0.95, hip + Vector3.UP * 0.47, 16)
			_ball(t, warm, hip + Vector3(0.17, 0.13, 0.0), Vector3(0.42, 0.17, 0.33))  # coord-ok: a size
			for toe: float in [-0.13, 0.0, 0.13]:
				var at := hip + Vector3(0.56, 0.12, toe)
				t.box(dark, Vector3(0.03, 0.1, 0.018), at)  # coord-ok: a size
	_head(t, Vector3(half.x - 0.98, BASE + 1.72, 0.0), cache)
	# the tail, up off the rump and curling over the back
	var line := PackedVector3Array()
	for k in 15:
		var f := k / 14.0
		var a := lerpf(-0.35, 3.5, f)
		var r := 0.52 - 0.12 * f
		var turn := Vector3(-cos(a) * r, sin(a) * r, 0.16 * sin(f * PI))
		line.append(Vector3(body.x - 1.78, BASE + 1.72, 0.0) + turn)
	t.tube(bronze, line, 0.17, 12)
	_ball(t, warm, line[line.size() - 1], Vector3.ONE * 0.2)


## Small for all that body: cheeks, two ears, eyes that do not blink.
static func _head(t: ToyMesh, at: Vector3, cache: Dictionary[String, Material]) -> void:
	var bronze := ToyMesh.paint(cache, "_cat_bronze", BRONZE, 0.38, 0.65)
	var warm := ToyMesh.paint(cache, "_cat_warm", WARM, 0.28, 0.75)
	var dark := ToyMesh.paint(cache, "_cat_dark", DARK, 0.5, 0.4)
	t.cylinder(bronze, 0.6, 0.5, 0.7, at + NECK, 18, Basis(Vector3.BACK, -1.2))
	_ball(t, bronze, at, Vector3(0.52, 0.52, 0.62))  # coord-ok: a size
	for side: float in [-1.0, 1.0]:
		_ball(t, bronze, at + Vector3(0.24, -0.17, side * 0.25), CHEEK)
		var ear := at + Vector3(-0.02, 0.53, side * 0.36)
		t.cylinder(bronze, 0.19, 0.03, 0.34, ear, 10, Basis(Vector3.RIGHT, side * 0.22))
		var eye := at + Vector3(0.44, 0.13, side * 0.23)
		_ball(t, warm, eye, Vector3(0.09, 0.12, 0.13))  # coord-ok: a size
		_ball(t, dark, eye + Vector3(0.06, 0.0, side * 0.01), PUPIL)
		for w: float in [-0.12, 0.0, 0.12]:
			var root := at + Vector3(0.53, -0.16 + w * 0.6, side * 0.2)
			var tip := root + Vector3(0.05, w * 0.7, side * 0.42)
			t.tube(bronze, PackedVector3Array([root, tip]), 0.014, 5)
	_ball(t, warm, at + Vector3(0.55, -0.02, 0.0), Vector3(0.07, 0.06, 0.09))  # coord-ok: a size
	t.box(dark, Vector3(0.02, 0.025, 0.24), at + Vector3(0.565, -0.2, 0.0))  # coord-ok: a size


static func _ball(t: ToyMesh, mat: Material, at: Vector3, size: Vector3) -> void:
	t.ball(mat, 1.0, at, size, SIDES)
