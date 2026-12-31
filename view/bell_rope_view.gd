class_name BellRopeView
extends Node3D
## Draws the Cathedral Cloister bronze bell overhead and an expanding golden
## chime ring when BellRopeSim tolls. Pure view; never writes sim state.

const BELL_HEIGHT := 3.85  # m above ground
const SWING_FREQ := 9.5  # rad/s
const SWING_MAX := 0.42  # rad

var _world: SimWorld
var _pivot: Node3D
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D


static func open(parent: Node, world: SimWorld) -> BellRopeView:
	if world == null or world.bell == null:
		return null
	var v := BellRopeView.new()
	v.bind(world)
	parent.add_child(v)
	return v


func bind(world: SimWorld) -> void:
	_world = world
	if world == null or world.bell == null:
		return
	var at := world.bell.at
	position = at
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("#2f3538")
	var beam := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.1, 0.12, 0.12)
	beam.mesh = box
	beam.material_override = iron
	beam.position = Vector3(0.0, BELL_HEIGHT + 0.12, 0.0)
	add_child(beam)
	_pivot = Node3D.new()
	_pivot.position = Vector3(0.0, BELL_HEIGHT, 0.0)
	add_child(_pivot)
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = Color("#c89b3c")
	bronze.metallic = 0.65
	bronze.roughness = 0.35
	var bell := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.18
	cyl.bottom_radius = 0.38
	cyl.height = 0.52
	bell.mesh = cyl
	bell.material_override = bronze
	bell.position = Vector3(0.0, -0.28, 0.0)
	_pivot.add_child(bell)
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.albedo_color = Color(1.0, 0.85, 0.3, 0.0)
	_ring_mat.emission_enabled = true
	_ring_mat.emission = Color("#ffd166")
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var torus := TorusMesh.new()
	torus.inner_radius = 0.55
	torus.outer_radius = 0.72
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.material_override = _ring_mat
	_ring.position = Vector3(0.0, BELL_HEIGHT - 0.35, 0.0)
	_ring.visible = false
	add_child(_ring)


func _process(_dt: float) -> void:
	if _world == null or _world.bell == null or _pivot == null:
		return
	var b := _world.bell
	if b.ring_t > 0.0:
		var elapsed := BellRopeSim.COOLDOWN - b.ring_t
		var decay := clampf(b.ring_t / BellRopeSim.COOLDOWN, 0.0, 1.0)
		_pivot.rotation.z = sin(elapsed * SWING_FREQ) * SWING_MAX * decay
		var pulse := clampf(elapsed / 1.2, 0.0, 1.0)
		_ring.visible = pulse < 1.0
		if _ring.visible:
			var sc := 0.8 + pulse * 5.0
			_ring.scale = Vector3(sc, 1.0, sc)
			_ring_mat.albedo_color.a = (1.0 - pulse) * 0.75
	else:
		_pivot.rotation.z = 0.0
		_ring.visible = false
