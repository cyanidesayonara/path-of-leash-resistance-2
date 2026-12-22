class_name GegantView
extends Node3D
## The festival giant (El Gegant), a papier-mache king on a carrier's
## shoulders, and the rosette he drops (docs/specs/festa-de-gracia.md).
## Reads GegantSim, never writes it.

const SKIRT_COLOR := Color("#2b4c7e")
const WARN_COLOR := Color("#f5a524")
const TORSO_COLOR := Color("#b8352c")
const HEAD_COLOR := Color("#e8c39e")
const ROSETTE_COLOR := Color("#f15bb5")
const CHEEK := Color("#d98f78")
const GOLD := Color("#e5b13c")
const HAIR := Color("#4a2d1f")
const ERMINE := Color("#f4eee2")
const WAIST := 2.1  # m, his belt
const NECK := 3.05  # m
## A bow puts his nose where a dog's is: down on his robe, bent double, and
## his head up to see who it is.
const BOW_BEND := 1.9  # rad
const BOW_NOD := -1.45  # rad
const BOW_SINK := 0.6  # of the robe's height
const FOLDS := 9.0  # in the robe
const SWAY := 0.035  # rad, side to side as he is carried
## Rings: [z, y, half width, half depth].
const ROBE: Array[Vector4] = [
	Vector4(0.0, 0.08, 0.86, 0.8),
	Vector4(0.0, 0.1, 0.95, 0.88),
	Vector4(0.0, 0.8, 0.82, 0.74),
	Vector4(0.0, 1.6, 0.6, 0.5),
	Vector4(0.0, 2.12, 0.47, 0.36),
	Vector4(0.0, 2.2, 0.3, 0.2),
]
const CHEST: Array[Vector4] = [
	Vector4(0.0, 2.0, 0.3, 0.2),
	Vector4(0.0, 2.06, 0.47, 0.35),
	Vector4(-0.02, 2.4, 0.52, 0.37),
	Vector4(0.0, 2.8, 0.6, 0.34),
	Vector4(0.02, 3.05, 0.42, 0.27),
	Vector4(0.02, 3.15, 0.18, 0.17),
]
const RUFF: Array[Vector4] = [
	Vector4(0.03, 2.88, 0.3, 0.24),
	Vector4(0.03, 2.9, 0.5, 0.36),
	Vector4(0.03, 3.02, 0.47, 0.33),
	Vector4(0.02, 3.13, 0.2, 0.19),
]
const FACE: Array[Vector4] = [
	Vector4(0.0, 3.05, 0.14, 0.14),
	Vector4(-0.02, 3.18, 0.2, 0.22),
	Vector4(-0.02, 3.35, 0.31, 0.32),
	Vector4(0.0, 3.55, 0.34, 0.34),
	Vector4(0.0, 3.76, 0.24, 0.25),
	Vector4(0.0, 3.8, 0.02, 0.02),
]
const LOCKS: Array[Vector4] = [
	Vector4(0.22, 3.0, 0.2, 0.06),
	Vector4(0.18, 3.05, 0.37, 0.16),
	Vector4(0.12, 3.3, 0.4, 0.26),
	Vector4(0.06, 3.6, 0.39, 0.32),
	Vector4(0.0, 3.8, 0.27, 0.27),
	Vector4(0.0, 3.84, 0.02, 0.02),
]
const BEARD: Array[Vector4] = [
	Vector4(-0.2, 2.98, 0.02, 0.02),
	Vector4(-0.21, 3.04, 0.1, 0.09),
	Vector4(-0.19, 3.18, 0.2, 0.14),
	Vector4(-0.15, 3.3, 0.24, 0.17),
	Vector4(-0.1, 3.34, 0.1, 0.1),
]
const SLEEVE: Array[Vector4] = [
	Vector4(0.0, 2.95, 0.04, 0.04),
	Vector4(0.0, 2.9, 0.15, 0.16),
	Vector4(-0.05, 2.6, 0.15, 0.16),
	Vector4(-0.2, 2.35, 0.14, 0.14),
	Vector4(-0.42, 2.3, 0.17, 0.17),
	Vector4(-0.44, 2.3, 0.08, 0.08),
]

## The robe's material, tinted to warn.
var skirt_mat: StandardMaterial3D

var _world: SimWorld
var _giant: Node3D
var _rosette: MeshInstance3D
var _prev_pos := Vector3.ZERO
var _prev_yaw := 0.0
var _time := 0.0


func bind(world: SimWorld) -> void:
	_world = world
	if world.gegant == null:
		return
	_giant = build_giant()
	add_child(_giant)
	_rosette = _build_rosette()
	_rosette.visible = false
	add_child(_rosette)
	before_step()


func before_step() -> void:
	if _world == null or _world.gegant == null:
		return
	_prev_pos = _world.gegant.pos
	_prev_yaw = _world.gegant.yaw


func draw(alpha: float, dt := SimClock.DT) -> void:
	if _world == null or _world.gegant == null or _giant == null:
		return
	var g := _world.gegant
	_giant.position = _prev_pos.lerp(g.pos, alpha)
	_giant.rotation.y = lerpf(_prev_yaw, g.yaw, alpha)
	_time += dt
	_giant.rotation.z = sin(_time * 1.7) * SWAY
	skirt_mat.albedo_color = WARN_COLOR if g.state == GegantSim.State.WARN else Color.WHITE
	_rosette.visible = g.rosette_active
	if g.rosette_active:
		_rosette.position = g.rosette_pos + Vector3(0.0, 0.14, 0.0)


## The figure itself, which GegantBossView borrows.
func build_giant() -> Node3D:
	var root := Node3D.new()
	var top := Node3D.new()
	top.name = "Head"
	root.add_child(top)
	# a robe in folds, a gold hem and gold flowers
	var robe := func(p: Vector3, _n: Vector3) -> Color:
		var round_him := atan2(p.x, p.z)
		var col := SKIRT_COLOR.lightened(0.09 * sin(round_him * FOLDS * 2.0))
		var sprig := cos(round_him * FOLDS) * cos(p.y * 9.0)
		col = col.lerp(GOLD, smoothstep(0.72, 0.86, sprig))
		return col.lerp(GOLD, smoothstep(0.32, 0.28, p.y))
	var skirt := _skin(root, ROBE, robe, 0.02)
	skirt_mat = SkinMesh.material(false)
	skirt.material_override = skirt_mat
	_skin(
		root,
		CHEST,
		func(p: Vector3, _n: Vector3) -> Color:
			var front := smoothstep(0.075, 0.06, absf(p.x)) if p.z < 0.0 else 0.0
			var belt := smoothstep(0.07, 0.05, absf(p.y - 2.16))
			return TORSO_COLOR.lerp(GOLD, maxf(front, belt))
	)
	_skin(
		root,
		RUFF,
		func(p: Vector3, _n: Vector3) -> Color:
			var spot := sin(p.x * 34.0 + 1.0) * sin(p.y * 40.0 + p.z * 30.0)
			return ERMINE.lerp(HAIR.darkened(0.4), smoothstep(0.7, 0.85, spot))
	)
	_skin(top, FACE, _tint(HEAD_COLOR))
	_skin(top, LOCKS, _tint(HAIR), 0.012)
	_skin(top, BEARD, _tint(HAIR), 0.012)
	for side: float in [-1.0, 1.0]:
		var cuff := func(p: Vector3, _n: Vector3) -> Color:
			return TORSO_COLOR.lerp(GOLD, smoothstep(-0.34, -0.37, p.z))
		_skin(root, SLEEVE, cuff).position.x = side * 0.6
		_ball(root, Vector3(0.1, 0.1, 0.12), Vector3(side * 0.6, 2.3, -0.5), HEAD_COLOR)
		_ball(top, Vector3(0.055, 0.045, 0.03), Vector3(side * 0.12, 3.53, -0.315), ERMINE)
		_ball(top, Vector3(0.026, 0.03, 0.02), Vector3(side * 0.12, 3.525, -0.335), HAIR)
		_ball(top, Vector3(0.075, 0.018, 0.025), Vector3(side * 0.12, 3.61, -0.32), HAIR)
		_ball(top, Vector3(0.05, 0.04, 0.02), Vector3(side * 0.18, 3.42, -0.285), CHEEK)
		_ball(top, Vector3(0.09, 0.024, 0.03), Vector3(side * 0.07, 3.35, -0.345), HAIR)
	_ball(top, Vector3(0.045, 0.07, 0.07), Vector3(0.0, 3.45, -0.35), HEAD_COLOR)
	_regalia(root, top)
	# everything above the belt bends at it
	skirt.name = "Skirt"
	var waist := Node3D.new()
	waist.name = "Waist"
	for part in root.get_children():
		if part != skirt:
			var worn: Node3D = part
			root.remove_child(worn)
			waist.add_child(worn)
			worn.position.y -= WAIST
	waist.position.y = WAIST
	root.add_child(waist)
	return root


## Folds a figure of build_giant: `down` 0 to 1, how far his robe has sunk
## under him, `bend` at the belt and `nod` at the neck (rad, forward).
static func fold(figure: Node3D, down: float, bend: float, nod := 0.0) -> void:
	var skirt := figure.get_node("Skirt") as Node3D
	var waist := figure.get_node("Waist") as Node3D
	var wide := 1.0 + 0.14 * down
	skirt.scale = Vector3(wide, 1.0 - BOW_SINK * down, wide)
	waist.position.y = WAIST * (1.0 - BOW_SINK * down)
	waist.rotation.x = -bend
	var top := waist.get_node("Head") as Node3D
	var neck := Vector3(0.0, NECK, 0.0)
	top.basis = Basis(Vector3.RIGHT, -nod)
	top.position = neck - Vector3(0.0, WAIST, 0.0) - top.basis * neck


## His crown, and the sceptre he never puts down.
func _regalia(root: Node3D, top: Node3D) -> void:
	var gold := SkinMesh.flat(GOLD, 0.32)
	gold.metallic = 0.5
	var kit := ToyMesh.new()
	for i in 24:
		var a := TAU * i / 24.0
		var at := Vector3(sin(a) * 0.29, 3.82, cos(a) * 0.29)
		kit.box(gold, Vector3(0.085, 0.16, 0.03), at, Basis(Vector3.UP, a))
		if i % 3 == 0:
			kit.box(gold, Vector3(0.06, 0.16, 0.03), at + Vector3.UP * 0.14, Basis(Vector3.UP, a))
	var crown := MeshInstance3D.new()
	crown.mesh = kit.mesh()
	top.add_child(crown)
	for i in 8:
		var a := TAU * i / 8.0
		var tip := Vector3(sin(a) * 0.29, 4.06, cos(a) * 0.29)
		_ball(top, Vector3.ONE * 0.035, tip, TORSO_COLOR)
	var staff := MeshInstance3D.new()
	var rod := CylinderMesh.new()
	rod.top_radius = 0.028
	rod.bottom_radius = 0.028
	rod.height = 1.5
	staff.mesh = rod
	staff.material_override = gold
	staff.position = Vector3(0.6, 2.45, -0.52)
	root.add_child(staff)
	_ball(root, Vector3.ONE * 0.08, Vector3(0.6, 3.26, -0.52), GOLD)


static func _tint(c: Color) -> Callable:
	return func(_p: Vector3, _n: Vector3) -> Color: return c


static func _skin(
	root: Node3D, rings: Array[Vector4], paint: Callable, curls := 0.0
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = SkinMesh.loft(rings, paint, curls)
	mi.material_override = SkinMesh.material(false)
	root.add_child(mi)
	return mi


static func _ball(root: Node3D, size: Vector3, at: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 20
	ball.rings = 10
	mi.mesh = ball
	mi.scale = size
	mi.position = at
	mi.material_override = SkinMesh.flat(c, 0.5)
	root.add_child(mi)


func _build_rosette() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.32
	disc.bottom_radius = 0.32
	disc.height = 0.12
	mi.mesh = disc
	mi.material_override = _mat(ROSETTE_COLOR)
	return mi


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.55
	return m
