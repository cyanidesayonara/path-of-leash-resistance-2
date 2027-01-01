class_name CarView
extends Node3D
## The cars that drive by (docs/specs/street-life.md, Cars): one MultiMesh for each kind
## of car. Reads CarSim, never writes it.

const EASE := 9.0  # 1/s, how fast one is seen to turn
const PITCH := 0.011  # rad for each m/s^2: the nose dips as it brakes
const PITCH_MOST := 0.045  # rad
const SETTLE := 6.0  # 1/s

var _world: SimWorld
var _many: Dictionary[int, MultiMesh] = {}
var _prev := PackedVector3Array()
var _yaw := PackedFloat32Array()
var _dip := PackedFloat32Array()
var _was := PackedFloat32Array()  # m/s, when last drawn
var _at := 0.0


func bind(world: SimWorld) -> void:
	_world = world
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_many.clear()
	var cars := _cars()
	if cars == null:
		return
	var cache: Dictionary[String, Material] = {}
	for body: int in CarSim.Body.values():
		var n := cars.bodies.count(body)
		if n == 0:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = CarMesh.build(body, Color.WHITE, cache)
		mm.instance_count = n
		_many[body] = mm
		var node := MultiMeshInstance3D.new()
		node.name = "Cars%d" % body
		node.multimesh = mm
		add_child(node)
	_prev = cars.pos.duplicate()
	_yaw.resize(cars.size())
	_dip.resize(cars.size())
	_was.resize(cars.size())
	for i in cars.size():
		_yaw[i] = _yaw_of(cars.facing[i])
		_was[i] = cars.speed[i]
	draw(1.0)


func before_step() -> void:
	var cars := _cars()
	if cars != null:
		_prev = cars.pos.duplicate()


func draw(alpha: float) -> void:
	var cars := _cars()
	if cars == null:
		return
	var now := (_world.tick + alpha) * SimClock.DT
	var dt := clampf(now - _at, 0.0, 0.1)
	_at = now
	var seen := InView.of(self)
	var used: Dictionary[int, int] = {}
	for i in cars.size():
		var to := cars.pos[i]
		var p := to if _prev[i].distance_squared_to(to) > 1.0 else _prev[i].lerp(to, alpha)
		_yaw[i] = lerp_angle(_yaw[i], _yaw_of(cars.facing[i]), 1.0 - exp(-EASE * dt))
		if dt > 0.0:
			var pull := (cars.speed[i] - _was[i]) / dt
			var dip := clampf(pull * PITCH, -PITCH_MOST, PITCH_MOST)
			_dip[i] = lerpf(_dip[i], dip, 1.0 - exp(-SETTLE * dt))
			_was[i] = cars.speed[i]
		if not (seen.sees(p) or seen.shades(p)):
			continue
		var body := cars.bodies[i]
		var k: int = used.get(body, 0)
		used[body] = k + 1
		var turned := Basis(Vector3.UP, _yaw[i]) * Basis(Vector3.BACK, _dip[i])
		MeshSpots.put(_many[body], k, Transform3D(turned, p))
		var paint := CarMesh.paint_of(i)
		paint.a = cars.outside(i) / CarSim.OUT
		_many[body].set_instance_custom_data(k, paint)
	for body in _many:
		_many[body].visible_instance_count = used.get(body, 0)


func _cars() -> CarSim:
	return _world.riders.cars if _world != null and _world.riders != null else null


static func _yaw_of(way: Vector3) -> float:
	return atan2(-way.z, way.x)
