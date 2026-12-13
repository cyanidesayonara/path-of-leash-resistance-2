class_name GegantView
extends Node3D
## Grey-box festival giant (El Gegant) and its dropped rosette
## (backlog 35, docs/specs/festa-de-gracia.md). Reads GegantSim, never writes it.

const SKIRT_COLOR := Color("#2b4c7e")
const WARN_COLOR := Color("#f5a524")
const TORSO_COLOR := Color("#b8352c")
const CROWN_COLOR := Color("#ffd166")
const HEAD_COLOR := Color("#e8c39e")
const ROSETTE_COLOR := Color("#f15bb5")

var _world: SimWorld
var _giant: Node3D
var _skirt_mat: StandardMaterial3D
var _rosette: MeshInstance3D
var _prev_pos := Vector3.ZERO
var _prev_yaw := 0.0


func bind(world: SimWorld) -> void:
	_world = world
	if world.gegant == null:
		return
	_giant = _build_giant()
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


func draw(alpha: float) -> void:
	if _world == null or _world.gegant == null or _giant == null:
		return
	var g := _world.gegant
	_giant.position = _prev_pos.lerp(g.pos, alpha)
	_giant.rotation.y = lerpf(_prev_yaw, g.yaw, alpha)
	_skirt_mat.albedo_color = WARN_COLOR if g.state == GegantSim.State.WARN else SKIRT_COLOR
	_rosette.visible = g.rosette_active
	if g.rosette_active:
		_rosette.position = g.rosette_pos + Vector3(0.0, 0.14, 0.0)


func _build_giant() -> Node3D:
	var root := Node3D.new()
	var skirt := MeshInstance3D.new()
	var scyl := CylinderMesh.new()
	scyl.top_radius = 0.5
	scyl.bottom_radius = 0.95
	scyl.height = 2.1
	skirt.mesh = scyl
	_skirt_mat = _mat(SKIRT_COLOR)
	skirt.material_override = _skirt_mat
	skirt.position = Vector3(0.0, 1.05, 0.0)
	root.add_child(skirt)
	var torso := MeshInstance3D.new()
	var tbox := BoxMesh.new()
	tbox.size = Vector3(1.1, 1.1, 0.65)
	torso.mesh = tbox
	torso.material_override = _mat(TORSO_COLOR)
	torso.position = Vector3(0.0, 2.6, 0.0)
	root.add_child(torso)
	var arms := MeshInstance3D.new()
	var abox := BoxMesh.new()
	abox.size = Vector3(2.3, 0.25, 0.25)
	arms.mesh = abox
	arms.material_override = _mat(TORSO_COLOR)
	arms.position = Vector3(0.0, 2.85, 0.0)
	root.add_child(arms)
	var head := MeshInstance3D.new()
	var hball := SphereMesh.new()
	hball.radius = 0.35
	hball.height = 0.7
	head.mesh = hball
	head.material_override = _mat(HEAD_COLOR)
	head.position = Vector3(0.0, 3.45, 0.0)
	root.add_child(head)
	var crown := MeshInstance3D.new()
	var ccyl := CylinderMesh.new()
	ccyl.top_radius = 0.38
	ccyl.bottom_radius = 0.3
	ccyl.height = 0.35
	crown.mesh = ccyl
	crown.material_override = _mat(CROWN_COLOR)
	crown.position = Vector3(0.0, 3.88, 0.0)
	root.add_child(crown)
	return root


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
