class_name PetancaView
extends Node3D
## The petanca court (docs/specs/el-barri.md): sand between boards, the ring
## they throw from, the jack (bolig), the steel boule in play and three more
## waiting for their owners.
## Reads PetancaSim, never writes it.

const COURT_COLOR := Color("#b39a76")
const JACK_COLOR := Color("#e85d3f")
const BOULE_COLOR := Color("#8a95a5")
const BOOP_COLOR := Color("#f5a524")
const BOARD_COLOR := Color("#8b6a4a")
const RING_COLOR := Color("#d9483b")
const WIDE := 3.4  # m
const BOARD := Vector2(0.09, 0.07)  # m wide, high: low enough to step over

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
	var jack := _ball(PetancaSim.JACK_RADIUS, _mat(JACK_COLOR, 0.5))
	jack.position = p.jack_at + Vector3(0.0, PetancaSim.JACK_RADIUS, 0.0)
	add_child(jack)
	_boule_mat = _steel()
	_boule_node = _ball(PetancaSim.BOULE_RADIUS, _boule_mat)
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
	box.size = Vector3(WIDE, 0.02, span)
	strip.mesh = box
	strip.material_override = _mat(COURT_COLOR, 0.95)
	strip.position = Vector3(mid.x, mid.y + 0.01, mid.z)
	if to.length_squared() > 1e-6:
		strip.basis = Basis.looking_at(to.normalized(), Vector3.UP)
	add_child(strip)
	for side: float in [-1.0, 1.0]:
		var along := Vector3(BOARD.x, BOARD.y, span + BOARD.x * 2.0)
		_board(strip, along, Vector3(side * (WIDE + BOARD.x) * 0.5, BOARD.y * 0.5, 0.0))
		var across := Vector3(WIDE, BOARD.y, BOARD.x)
		_board(strip, across, Vector3(0.0, BOARD.y * 0.5, side * (span + BOARD.x) * 0.5))
	var ring := MeshInstance3D.new()
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.22
	hoop.outer_radius = 0.25
	ring.mesh = hoop
	ring.material_override = _mat(RING_COLOR, 0.5)
	ring.position = Vector3(0.0, 0.02, to.length() * 0.5)
	strip.add_child(ring)
	for i in 3:
		var r := PetancaSim.BOULE_RADIUS
		var spare := _ball(r, _steel())
		var in_from_board := r * (1.3 + 0.7 * (i % 2))
		var back := to.length() * 0.5 + 0.5 + i * r * 2.3
		spare.position = Vector3(WIDE * 0.5 - in_from_board, 0.01 + r, back)
		strip.add_child(spare)


static func _board(strip: Node3D, size: Vector3, at: Vector3) -> void:
	var board := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	board.mesh = box
	board.material_override = _mat(BOARD_COLOR, 0.85)
	board.position = at
	strip.add_child(board)


static func _ball(r: float, mat: Material) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = r
	ball.height = r * 2.0
	out.mesh = ball
	out.material_override = mat
	return out


static func _steel() -> StandardMaterial3D:
	var m := _mat(BOULE_COLOR, 0.25)
	m.metallic = 0.6
	return m


static func _mat(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m
