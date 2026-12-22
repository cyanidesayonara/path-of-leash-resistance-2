class_name CastellersView
extends Node3D
## Renders the Castellers human tower (CastellersSim): a burgundy-shirted pinya
## base, three rising tiers, the red-helmeted enxaneta raising one hand at the
## summit, wobble sway, and a crisp "Aleta!" / "Equilibri!" callout.

const SHIRT_COLOR := Color("#9e2234")
const PANTS_COLOR := Color("#f2ede4")
const SASH_COLOR := Color("#1c1e24")
const SKIN_COLOR := Color("#e8c39e")
const HELMET_COLOR := Color("#d93829")
const HAIR_COLOR := Color("#33241c")
## Rings, as CrowdBodies has them: [z, y, half width, half depth].
const SASH: Array[Vector4] = [
	Vector4(0.0, 0.89, 0.12, 0.08),
	Vector4(0.0, 0.9, 0.166, 0.12),
	Vector4(0.0, 1.0, 0.17, 0.124),
	Vector4(0.0, 1.09, 0.162, 0.117),
	Vector4(0.0, 1.1, 0.12, 0.08),
]
const HELMET: Array[Vector4] = [
	Vector4(0.01, 1.6, 0.1, 0.1),
	Vector4(0.01, 1.61, 0.142, 0.15),
	Vector4(0.008, 1.7, 0.136, 0.144),
	Vector4(0.004, 1.77, 0.08, 0.086),
	Vector4(0.004, 1.785, 0.004, 0.004),
]
const HAND: Array[Vector4] = [
	Vector4(0.0, 0.89, 0.01, 0.01),
	Vector4(0.0, 0.87, 0.034, 0.038),
	Vector4(0.0, 0.81, 0.034, 0.04),
	Vector4(0.0, 0.78, 0.01, 0.01),
]
const EYE: Array[Vector4] = [
	Vector4(-0.1, 1.612, 0.003, 0.003),
	Vector4(-0.108, 1.612, 0.013, 0.014),
	Vector4(-0.12, 1.612, 0.009, 0.01),
	Vector4(-0.124, 1.612, 0.001, 0.001),
]
const TIER_H := 1.45  # m per tier

var _world: SimWorld
var _tower: Node3D
var _tiers: Array[Node3D] = []
var _enxaneta: Node3D
var _callout: Label3D
var _t := 0.0


func bind(world: SimWorld) -> void:
	_world = world
	if world.castellers == null:
		return
	var c := world.castellers
	position = c.origin
	var adult := body_mesh(false)
	var child := body_mesh(true)
	# Circular pinya base (8 castellers ringed together)
	for i in 8:
		var ang := float(i) * TAU / 8.0
		var p := _casteller(adult)
		p.position = Vector3(cos(ang) * 1.15, 0.0, sin(ang) * 1.15)
		p.rotation.y = -ang + PI * 0.5
		add_child(p)
	# Swaying upper tower container
	_tower = Node3D.new()
	add_child(_tower)
	# Three rising tiers (3, 2, 1 castellers)
	var tier_counts := [3, 2, 1]
	var tier_radii := [0.55, 0.34, 0.0]
	for t_idx in tier_counts.size():
		var tnode := Node3D.new()
		var cnt: int = tier_counts[t_idx]
		var rad: float = tier_radii[t_idx]
		for k in cnt:
			var ang := float(k) * TAU / float(cnt)
			var m := _casteller(adult)
			m.position = Vector3(cos(ang) * rad, 0.0, sin(ang) * rad)
			tnode.add_child(m)
		_tower.add_child(tnode)
		_tiers.append(tnode)
	# Little enxaneta at the summit with red helmet
	_enxaneta = _casteller(child)
	_enxaneta.scale = Vector3.ONE * 0.72
	_tower.add_child(_enxaneta)
	# Callout label above the summit
	_callout = Label3D.new()
	_callout.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_callout.font_size = 34
	_callout.outline_size = 8
	_callout.pixel_size = 0.016
	_callout.modulate = Color("#ffb020")
	_callout.outline_modulate = Color("#14203d")
	_callout.position = Vector3(0.0, 6.8, 0.0)
	_callout.visible = false
	add_child(_callout)


func draw(dt: float) -> void:
	if _world == null or _world.castellers == null or _tower == null:
		return
	_t += dt
	var c := _world.castellers
	var sway := sin(_t * 6.5) * (0.04 + c.wobble * 0.24) * c.progress
	_tower.rotation.z = sway
	for i in _tiers.size():
		var thresh := float(i) / 3.0
		var local := clampf((c.progress - thresh) * 3.0, 0.0, 1.0)
		_tiers[i].visible = local > 0.02
		_tiers[i].position.y = 0.6 + float(i) * TIER_H * local
		_tiers[i].scale = Vector3.ONE * (0.4 + 0.6 * local)
	var top_local := clampf((c.progress - 0.85) / 0.15, 0.0, 1.0)
	_enxaneta.visible = top_local > 0.05
	_enxaneta.position.y = 0.6 + 3.0 * TIER_H * c.progress + 0.35 * top_local
	if c.wobble > 0.2:
		_callout.text = "Whoa! Hold steady!"
		_callout.visible = true
	elif c.phase == CastellersSim.Phase.CROWN:
		_callout.text = "Aleta! (Hold Shift for Equilibri!)"
		_callout.visible = true
	else:
		_callout.visible = false


static func _casteller(mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	return mi


## A casteller in white trousers, black sash and the colla's shirt, arms up
## to hold whoever stands on the shoulders. The enxaneta has a helmet on and
## one hand raised: the aleta.
static func body_mesh(child: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add(st, CrowdBodies.TORSO, SHIRT_COLOR)
	_add(st, CrowdBodies.HIPS, PANTS_COLOR)
	_add(st, SASH, SASH_COLOR)
	_add(st, CrowdBodies.HEAD, SKIN_COLOR)
	_add(st, HELMET if child else CrowdBodies.HAIR, HELMET_COLOR if child else HAIR_COLOR)
	for side: float in [-1.0, 1.0]:
		var hip := Transform3D(Basis.IDENTITY, Vector3(side * 0.088, 0.0, 0.0))
		_add(st, CrowdBodies.THIGH, PANTS_COLOR, hip)
		_add(st, CrowdBodies.CALF, PANTS_COLOR, hip)
		_add(st, CrowdBodies.SHOE, PANTS_COLOR.darkened(0.15), hip)
		var shoulder := Vector3(side * 0.18, CrowdBodies.SHOULDER_Y, 0.0)
		var lift := 2.5 if not child else (2.9 if side > 0.0 else 0.5)
		var turn := Basis(Vector3.RIGHT, lift) * Basis(Vector3.BACK, side * 0.12)
		var arm := Transform3D(turn, shoulder)
		arm *= Transform3D(Basis.IDENTITY, Vector3.DOWN * CrowdBodies.SHOULDER_Y)
		_add(st, CrowdBodies.UPPER_ARM, SHIRT_COLOR, arm)
		_add(st, CrowdBodies.FOREARM, SHIRT_COLOR, arm)
		_add(st, HAND, SKIN_COLOR, arm)
		var eye := Transform3D(Basis.IDENTITY, Vector3(side * 0.045, 0.0, 0.0))
		_add(st, EYE, SASH_COLOR, eye)
	var mesh := st.commit()
	mesh.surface_set_material(0, SkinMesh.material(false))
	return mesh


static func _add(
	st: SurfaceTool, rings: Array[Vector4], color: Color, at := Transform3D.IDENTITY
) -> void:
	var shell := SkinMesh.shell(rings, 10, 2)
	var points: PackedVector3Array = shell[0]
	var normals: PackedVector3Array = shell[1]
	var index: PackedInt32Array = shell[2]
	for k in index:
		st.set_color(color)
		st.set_normal(at.basis * normals[k])
		st.add_vertex(at * points[k])
