class_name PetancaView
extends Node3D
## Grey-box petanca court, jack (bolig) and steel boule (docs/specs/el-barri.md).
## Reads PetancaSim, never writes it.

const COURT_COLOR := Color("#c8b79f")
const JACK_COLOR := Color("#e85d3f")
const BOULE_COLOR := Color("#8a95a5")
const BOOP_COLOR := Color("#f5a524")

var _world: SimWorld
var _boule_node: MeshInstance3D
var _boule_mat: StandardMaterial3D
var _prev := Vector3.ZERO


func bind(world: SimWorld) -> void:
	_world = world
	if world.petanca == null:
		return
	var p := world.petanca
	_build_court(p.start_at, p.jack_at)
	var jack := MeshInstance3D.new()
	var jball := SphereMesh.new()
	jball.radius = PetancaSim.JACK_RADIUS
	jball.height = PetancaSim.JACK_RADIUS * 2.0
	jack.mesh = jball
	jack.material_override = _mat(JACK_COLOR, 0.5)
	jack.position = p.jack_at + Vector3(0.0, PetancaSim.JACK_RADIUS, 0.0)
	add_child(jack)
	_boule_node = MeshInstance3D.new()
	var bball := SphereMesh.new()
	bball.radius = PetancaSim.BOULE_RADIUS
	bball.height = PetancaSim.BOULE_RADIUS * 2.0
	_boule_node.mesh = bball
	_boule_mat = _mat(BOULE_COLOR, 0.25)
	_boule_node.material_override = _boule_mat
	add_child(_boule_node)
	before_step()


func before_step() -> void:
	if _world == null or _world.petanca == null:
		return
	_prev = _world.petanca.boule


func draw(alpha: float) -> void:
	if _world == null or _world.petanca == null or _boule_node == null:
		return
	var p := _world.petanca
	var at := _prev.lerp(p.boule, alpha)
	if at.distance_squared_to(p.boule) > 9.0:
		at = p.boule
	_boule_node.position = at + Vector3(0.0, PetancaSim.BOULE_RADIUS, 0.0)
	_boule_mat.albedo_color = BOOP_COLOR if p.boop_flash > 0.0 else BOULE_COLOR


func _build_court(a: Vector3, b: Vector3) -> void:
	var to := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var span := to.length() + 3.0
	var mid := (a + b) * 0.5
	var strip := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(3.4, 0.02, span)
	strip.mesh = box
	strip.material_override = _mat(COURT_COLOR, 0.95)
	strip.position = Vector3(mid.x, mid.y + 0.01, mid.z)
	if to.length_squared() > 1e-6:
		strip.basis = Basis.looking_at(to.normalized(), Vector3.UP)
	add_child(strip)


static func _mat(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m
