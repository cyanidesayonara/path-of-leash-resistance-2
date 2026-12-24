class_name HazardView
extends Node3D
## The traffic (docs/specs/hazards.md, How it looks): a delivery scooter, a
## bicycle and a van, sculpted by `tools/sculpt/traffic.py`, their wheels and
## pedals turned by the distance they go, ridden by people of the crowd's own
## make (`CrowdBodies`). Reads HazardSim, never writes it.

const MODEL := preload("res://view/models/traffic.glb")
const NAMES: Dictionary[int, String] = {
	HazardSim.Kind.SCOOTER: "Scooter",
	HazardSim.Kind.BIKE: "Bike",
	HazardSim.Kind.VAN: "Van",
}
## Each kind keeps its color, so what is coming reads from afar.
const COLORS: Dictionary[int, Color] = {
	HazardSim.Kind.SCOOTER: Color("#e5484d"),
	HazardSim.Kind.BIKE: Color("#16b8c4"),
	HazardSim.Kind.VAN: Color("#f5a524"),
}
# shared with tools/sculpt/traffic.py: wheel radius, how far fore and aft
const WHEELS: Dictionary[int, Vector2] = {
	HazardSim.Kind.SCOOTER: Vector2(0.2, 0.6),
	HazardSim.Kind.BIKE: Vector2(0.32, 0.53),
	HazardSim.Kind.VAN: Vector2(0.36, 1.22),
}
const VAN_HALF := 0.86  # m, its wheels to the side
const CRANK_AT := Vector3(0.0, 0.3, 0.02)
const CRANK := 0.095
const PEDALLED := 4.6  # m for one turn of the pedals
## Where whoever rides sits, ankles and hands, in the vehicle's frame.
const SEATS: Dictionary[int, Dictionary] = {
	HazardSim.Kind.SCOOTER:
	{"at": Vector3(0.0, 0.17, 0.16), "foot": Vector2(0.4, -0.13), "grip": Vector2(1.03, -0.33)},
	HazardSim.Kind.BIKE:
	{"at": Vector3(0.0, 0.185, 0.2), "foot": Vector2(0.38, 0.02), "grip": Vector2(1.01, -0.21)},
}
const LEAN: Dictionary[int, float] = {HazardSim.Kind.SCOOTER: 0.3, HazardSim.Kind.BIKE: 0.24}
const BANK := 0.35  # rad most, into a turn
const SIGN := "Tard i Mai\nenviaments"  # "Late and Never, deliveries"

static var _parts: Dictionary[String, Mesh] = {}

var _world: SimWorld
var _nodes: Array[Node3D] = []
var _wheels: Array[Array] = []
var _cranks: Dictionary[int, Node3D] = {}
var _riders: Dictionary[int, Array] = {}  # the bodies and their shadow
var _gone := PackedFloat32Array()  # m each has been drawn going
var _bank := PackedFloat32Array()
var _prev: PackedVector3Array = []
var _prev_facing: PackedVector3Array = []


func bind(world: SimWorld) -> void:
	_world = world
	if world.hazards == null:
		return
	for i in world.hazards.kinds.size():
		_nodes.append(_build(world.hazards.kinds[i], i))
	_gone.resize(_nodes.size())
	_bank.resize(_nodes.size())
	before_step()


func before_step() -> void:
	if _world == null or _world.hazards == null:
		return
	var hz := _world.hazards
	_prev = hz.pos.duplicate()
	_prev_facing = hz.facing.duplicate()


func draw(alpha: float) -> void:
	if _world == null or _world.hazards == null:
		return
	var hz := _world.hazards
	for i in _nodes.size():
		var show_it := hz.active(i)
		_nodes[i].visible = show_it
		if not show_it:
			continue
		var p := _prev[i].lerp(hz.pos[i], alpha)
		if p.distance_squared_to(hz.pos[i]) > 16.0:
			p = hz.pos[i]
		var went := p.distance_to(_nodes[i].position)
		_nodes[i].position = p
		var f := _prev_facing[i].lerp(hz.facing[i], alpha)
		var flat := Vector3(f.x, 0.0, f.z)
		if flat.length_squared() > 1e-6:
			var was := -_nodes[i].basis.z
			_nodes[i].basis = Basis.looking_at(flat.normalized(), Vector3.UP)
			_roll(
				i, hz.kinds[i], went if went < 2.0 else 0.0, was.signed_angle_to(flat, Vector3.UP)
			)


## How far round its wheels and pedals are (rad), for tests.
func turned(i: int) -> float:
	return _gone[i]


func _roll(i: int, kind: int, went: float, turn: float) -> void:
	_gone[i] += went
	for w: Node3D in _wheels[i]:
		w.rotation.x = -fmod(_gone[i] / WHEELS[kind].x, TAU)
	if kind == HazardSim.Kind.VAN:
		return
	# two wheels lean into it
	var want := clampf(turn / maxf(went, 0.02) * 1.2, -BANK, BANK) if went > 0.0 else 0.0
	_bank[i] = lerpf(_bank[i], want, 0.12)
	_nodes[i].basis *= Basis(Vector3.BACK, _bank[i])
	if _cranks.has(i):
		var phase := fmod(_gone[i] / PEDALLED * TAU, TAU)
		_cranks[i].rotation.x = -phase
		_seat_rider(i, phase)


func _build(kind: int, i: int) -> Node3D:
	var root := Node3D.new()
	var label: String = NAMES.get(kind, "Scooter")
	_part(root, label, kind)
	var spin: Array[Node3D] = []
	var wheel: Vector2 = WHEELS[kind]
	for z: float in [-wheel.y, wheel.y]:
		for x: float in [-VAN_HALF, VAN_HALF] if kind == HazardSim.Kind.VAN else [0.0]:
			spin.append(_part(root, label + "Wheel", kind, Vector3(x, wheel.x, z)))
	_wheels.append(spin)
	if kind == HazardSim.Kind.VAN:
		_sign(root)
	else:
		if kind == HazardSim.Kind.BIKE:
			_cranks[i] = _part(root, "Crank", kind, CRANK_AT)
		_ride(root, kind, i)
	add_child(root)
	return root


func _part(root: Node3D, label: String, kind: int, at := Vector3.ZERO) -> MeshInstance3D:
	if _parts.is_empty():
		var whole := MODEL.instantiate()
		for mi: MeshInstance3D in whole.find_children("*", "MeshInstance3D", true, false):
			_parts[String(mi.name)] = mi.mesh
		whole.free()
	var out := MeshInstance3D.new()
	var mesh: Mesh = _parts[label]
	out.mesh = mesh
	out.position = at
	for k in mesh.get_surface_count():
		var kept := mesh.surface_get_material(k)
		out.set_surface_override_material(k, _paint(kept.resource_name, COLORS[kind]))
	root.add_child(out)
	return out


## Someone from the crowd in the saddle, helmet on.
func _ride(root: Node3D, kind: int, i: int) -> void:
	var seat: Dictionary = SEATS[kind]
	var at: Vector3 = seat["at"]
	var foot: Vector2 = seat["foot"]
	var grip: Vector2 = seat["grip"]
	var from := Vector2(at.y, at.z)
	var mat := CrowdBodies.material(false)
	mat.set_shader_parameter("riding", true)
	mat.set_shader_parameter("helmet", true)
	mat.set_shader_parameter("foot", foot - from)
	mat.set_shader_parameter("grip", grip - from)
	mat.set_shader_parameter("lean", LEAN[kind])
	mat.set_shader_parameter("pedal", CRANK if kind == HazardSim.Kind.BIKE else 0.0)
	var both: Array[MultiMesh] = []
	for shade: bool in [false, true]:
		var mesh := CrowdBodies.shade_mesh(false) if shade else CrowdBodies.person_mesh()
		var mm := CrowdBodies.multimesh(mesh, 1)
		mm.set_instance_transform(0, Transform3D(Basis.IDENTITY, at))
		var body := CrowdBodies.drawn(mm, shade)
		body.material_override = mat
		root.add_child(body)
		both.append(mm)
	_riders[i] = both
	_seat_rider(i, 0.0)


func _seat_rider(i: int, phase: float) -> void:
	var mask := 1 << CrowdBodies.Feature.SHORT_HAIR | 1 << CrowdBodies.Feature.CAP
	var who := CrowdBodies.seed_of(100 + i, false)
	for mm: MultiMesh in _riders[i]:
		mm.set_instance_custom_data(0, CrowdBodies.pack(who, mask, phase, 0.0))


static func _sign(root: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		var l := Label3D.new()
		l.text = SIGN
		l.font_size = 72
		l.outline_size = 0
		l.pixel_size = 0.0042
		l.line_spacing = -14.0
		l.modulate = Color("#7a3b1d")
		l.shaded = true
		l.double_sided = false
		l.position = Vector3(side * 0.945, 1.36, 0.72)
		l.rotation.y = side * PI * 0.5
		root.add_child(l)


static func _paint(what: String, color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.45
	m.rim_enabled = true
	m.rim = 0.2
	m.rim_tint = 0.7
	match what:
		"paint":
			m.albedo_color = color
			m.roughness = 0.35
		"glass":
			m.roughness = 0.08
			m.metallic_specular = 0.8
		"lamp":
			m.emission_enabled = true
			m.emission = Color("#fff0c0")
			m.emission_energy_multiplier = 0.35
	return m
