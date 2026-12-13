class_name HazardView
extends Node3D
## Grey-box traffic hazards (docs/specs/hazards.md): scooters, bikes and
## delivery vans interpolated between sim ticks. Reads HazardSim, never writes it.

const COLORS: Dictionary[int, Color] = {
	HazardSim.Kind.SCOOTER: Color("#e5484d"),
	HazardSim.Kind.BIKE: Color("#16b8c4"),
	HazardSim.Kind.VAN: Color("#f5a524"),
}
const TRIM_COLOR := Color("#232734")
const LAMP_COLOR := Color("#fff3b0")

var _world: SimWorld
var _nodes: Array[Node3D] = []
var _prev: PackedVector3Array = []
var _prev_facing: PackedVector3Array = []


func bind(world: SimWorld) -> void:
	_world = world
	if world.hazards == null:
		return
	for i in world.hazards.kinds.size():
		_nodes.append(_build(world.hazards.kinds[i]))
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
		_nodes[i].position = p
		var f := _prev_facing[i].lerp(hz.facing[i], alpha)
		var flat := Vector3(f.x, 0.0, f.z)
		if flat.length_squared() > 1e-6:
			_nodes[i].basis = Basis.looking_at(flat.normalized(), Vector3.UP)


func _build(kind: int) -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	match kind:
		HazardSim.Kind.VAN:
			box.size = Vector3(1.9, 1.9, 4.0)
			body.position = Vector3(0.0, 1.1, 0.0)
		HazardSim.Kind.BIKE:
			box.size = Vector3(0.45, 0.9, 1.5)
			body.position = Vector3(0.0, 0.55, 0.0)
		_:
			box.size = Vector3(0.65, 1.0, 1.7)
			body.position = Vector3(0.0, 0.6, 0.0)
	body.mesh = box
	var col: Color = COLORS.get(kind, Color("#e5484d"))
	body.material_override = _mat(col)
	root.add_child(body)
	var head := MeshInstance3D.new()
	var lamp := BoxMesh.new()
	lamp.size = Vector3(box.size.x * 0.7, 0.16, 0.08)
	head.mesh = lamp
	head.material_override = _mat(LAMP_COLOR)
	head.position = Vector3(0.0, body.position.y + 0.1, -box.size.z * 0.5 - 0.02)
	root.add_child(head)
	add_child(root)
	return root


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	return m
