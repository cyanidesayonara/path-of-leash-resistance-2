class_name RiderView
extends Node3D
## Who rides and runs by (docs/specs/street-life.md, Passing through): one MultiMesh for
## each thing ridden, its wheels and the people on it, whatever their number, posed by
## `crowd_body.gdshader` as the crowd is. Reads RiderSim, never writes it.

## Where whoever rides stands or sits, and their ankles and hands, in the thing's frame.
const SEATS: Dictionary[int, Dictionary] = {
	RiderSim.Kind.BIKE:
	{"at": Vector3(0.0, 0.185, 0.2), "foot": Vector2(0.38, 0.02), "grip": Vector2(1.01, -0.21)},
	RiderSim.Kind.KICK:
	{"at": Vector3(0.0, 0.13, 0.12), "foot": Vector2(0.18, 0.12), "grip": Vector2(1.08, -0.3)},
}
const PAINT := preload("res://view/shaders/bike_paint.gdshader")
const LEAN: Dictionary[int, float] = {RiderSim.Kind.BIKE: 0.24, RiderSim.Kind.KICK: 0.05}
const PAINTS: Array[Color] = [
	Color("#d9534a"), Color("#2f6f8f"), Color("#e8b23a"), Color("#4d7d5b"), Color("#e9e2d2")
]
const CROUCH := Vector2(0.5, 0.26)  # rad, a skater's thighs and how wide they stand
const KICK_INK := Color("#33373d")
const KICK_WHEEL := Vector2(0.105, 0.42)  # m, and how far fore and aft
const BANK := 0.3  # rad most, into a turn
const EASE := 7.0  # 1/s, how fast somebody turns
const SIDE_ON := 1.25  # rad, a skater from the way they go
const JOG_SWING := 0.85  # rad, legs at a run
const JOG_STRIDE := 1.9  # m
const NEAR := 17.0  # m within which somebody is drawn in full
const FIRST := 300  # of the crowd's seeds: nobody has a double walking about

var _world: SimWorld
var _sets: Dictionary[int, Ride] = {}
var _cars := CarView.new()
var _prev := PackedVector3Array()
var _yaw := PackedFloat32Array()
var _bank := PackedFloat32Array()
var _gone := PackedFloat32Array()
var _was := PackedVector3Array()
var _at := 0.0


## Everybody on one kind of thing.
class Ride:
	var who := PackedInt32Array()  # by RiderSim's numbers
	var things: MultiMesh
	var wheels: MultiMesh
	var cranks: MultiMesh
	var near: MultiMesh
	var far: MultiMesh
	var shade: MultiMesh


func bind(world: SimWorld) -> void:
	_world = world
	for c in get_children():
		if c != _cars:
			remove_child(c)
			c.queue_free()
	if _cars.get_parent() == null:
		add_child(_cars)
	_cars.bind(world)
	_sets.clear()
	if world.riders == null:
		return
	var r := world.riders
	for i in r.size():
		if not _sets.has(r.kinds[i]):
			_sets[r.kinds[i]] = Ride.new()
		_sets[r.kinds[i]].who.append(i)
	for kind in _sets:
		_make(kind, _sets[kind])
	_prev = r.pos.duplicate()
	_was = r.pos.duplicate()
	_yaw.resize(r.size())
	_bank.resize(r.size())
	_gone.resize(r.size())
	for i in r.size():
		_yaw[i] = _yaw_of(r.facing[i])
	draw(1.0)


func before_step() -> void:
	_cars.before_step()
	if _world != null and _world.riders != null:
		_prev = _world.riders.pos.duplicate()


func draw(alpha: float) -> void:
	_cars.draw(alpha)
	if _world == null or _world.riders == null:
		return
	var r := _world.riders
	var now := (_world.tick + alpha) * SimClock.DT
	var dt := clampf(now - _at, 0.0, 0.1)
	_at = now
	var eye := _eye()
	var seen := InView.of(self)
	for kind in _sets:
		var ride := _sets[kind]
		var near := 0
		var far := 0
		var shades := 0
		for k in ride.who.size():
			var i := ride.who[k]
			var p := _prev[i].lerp(r.pos[i], alpha)
			var frame := _frame(i, kind, p, r, dt)
			_place(ride, kind, k, i, frame)
			if not seen.sees(p):
				continue
			var body := _body(kind, i, frame, r)
			var look := _pose(kind, i, r)
			if seen.shades(p):
				MeshSpots.put(ride.shade, shades, body)
				ride.shade.set_instance_custom_data(shades, look)
				shades += 1
			if p.distance_squared_to(eye) < NEAR * NEAR:
				MeshSpots.put(ride.near, near, body)
				ride.near.set_instance_custom_data(near, look)
				near += 1
			else:
				MeshSpots.put(ride.far, far, body)
				ride.far.set_instance_custom_data(far, look)
				far += 1
		ride.near.visible_instance_count = near
		ride.far.visible_instance_count = far
		ride.shade.visible_instance_count = shades


## Where the thing stands, as it leans into a turn.
func _frame(i: int, kind: int, p: Vector3, r: RiderSim, dt: float) -> Transform3D:
	_gone[i] += minf(p.distance_to(_was[i]), 1.0)
	_was[i] = p
	var was := _yaw[i]
	_yaw[i] = lerp_angle(was, _yaw_of(r.facing[i]), 1.0 - exp(-EASE * dt))
	var turn := angle_difference(was, _yaw[i]) / maxf(dt, 0.001)
	var want := clampf(turn * r.speed[i] * 0.09, -BANK, BANK)
	_bank[i] = lerpf(_bank[i], want, 1.0 - exp(-5.0 * dt))
	var lean := _bank[i] if kind != RiderSim.Kind.JOG else _bank[i] * 0.3
	return Transform3D(Basis(Vector3.UP, _yaw[i]) * Basis(Vector3.BACK, lean), p)


static func _yaw_of(way: Vector3) -> float:
	return atan2(-way.x, -way.z)


func _place(ride: Ride, kind: int, k: int, i: int, frame: Transform3D) -> void:
	if ride.things == null:
		return
	var lift := SkaterView.DECK_AT if kind == RiderSim.Kind.SKATE else 0.0
	MeshSpots.put(ride.things, k, frame.translated_local(Vector3.UP * lift))
	if ride.wheels != null:
		var wheel := _wheel_of(kind)
		var spin := Basis(Vector3.RIGHT, -fmod(_gone[i] / wheel.x, TAU))
		for end in 2:
			var hub := Vector3(0.0, wheel.x, wheel.y * (end * 2 - 1))
			MeshSpots.put(ride.wheels, k * 2 + end, frame * Transform3D(spin, hub))
	if ride.cranks != null:
		var turned := Basis(Vector3.RIGHT, -_pedals(i))
		MeshSpots.put(ride.cranks, k, frame * Transform3D(turned, HazardView.CRANK_AT))


static func _wheel_of(kind: int) -> Vector2:
	return KICK_WHEEL if kind == RiderSim.Kind.KICK else HazardView.WHEELS[HazardSim.Kind.BIKE]


func _pedals(i: int) -> float:
	return fmod(_gone[i] / HazardView.PEDALLED * TAU, TAU)


func _body(kind: int, i: int, frame: Transform3D, r: RiderSim) -> Transform3D:
	var size := CrowdBodies.build(FIRST + i, false)
	match kind:
		RiderSim.Kind.SKATE:
			var up := Vector3.UP * (SkaterView.DECK_AT + SkaterView.DECK.y)
			var side := Basis(Vector3.UP, SIDE_ON if i % 2 == 0 else -SIDE_ON)
			return frame * Transform3D(side.scaled_local(size), up)
		RiderSim.Kind.JOG:
			var fast := r.speed[i] / RiderSim.SPEEDS[kind]
			return (
				frame
				* Transform3D(Basis(Vector3.RIGHT, -0.1 * fast).scaled_local(size), Vector3.ZERO)
			)
	var at: Vector3 = SEATS[kind]["at"]
	return frame * Transform3D(Basis.IDENTITY, at)


func _pose(kind: int, i: int, r: RiderSim) -> Color:
	var who := CrowdBodies.seed_of(FIRST + i, false)
	var mask := _wears(kind, i)
	match kind:
		RiderSim.Kind.BIKE:
			return CrowdBodies.pack(who, mask, _pedals(i), 0.0)
		RiderSim.Kind.JOG:
			var fast := r.speed[i] / RiderSim.SPEEDS[kind]
			return CrowdBodies.pack(who, mask, _gone[i] / JOG_STRIDE * TAU, JOG_SWING * fast)
	return CrowdBodies.pack(who, mask, 0.0, 0.0)


## No phone in hand, no bag to swing; a helmet on a bicycle.
static func _wears(kind: int, i: int) -> int:
	var f := CrowdBodies.Feature
	if kind == RiderSim.Kind.BIKE:
		return 1 << f.SHORT_HAIR | 1 << f.CAP
	var mask := CrowdBodies.outfit_mask(FIRST + i, false)
	return mask & ~(1 << f.PHONE | 1 << f.BAG | 1 << f.SKIRT)


## Whom they are seen up close by: the camera.
func _eye() -> Vector3:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return cam.global_position if cam != null else _world.dogs[0].position


func _make(kind: int, ride: Ride) -> void:
	var n := ride.who.size()
	match kind:
		RiderSim.Kind.BIKE:
			ride.things = _many(HazardView.mesh_of("Bike"), n, true)
			ride.wheels = _many(HazardView.mesh_of("BikeWheel"), n * 2, true)
			ride.cranks = _many(HazardView.mesh_of("Crank"), n, false)
			for k in n:
				ride.things.set_instance_custom_data(k, PAINTS[ride.who[k] % PAINTS.size()])
		RiderSim.Kind.KICK:
			ride.things = _many(_scooter(), n, true)
			ride.wheels = _many(_small_wheel(), n * 2, true)
		RiderSim.Kind.SKATE:
			ride.things = _many(SkaterView.board_mesh(), n, false)
	var mat := CrowdBodies.material(false)
	if SEATS.has(kind):
		var seat := SEATS[kind]
		var at: Vector3 = seat["at"]
		var foot: Vector2 = seat["foot"]
		var grip: Vector2 = seat["grip"]
		mat.set_shader_parameter("riding", true)
		mat.set_shader_parameter("helmet", kind == RiderSim.Kind.BIKE)
		mat.set_shader_parameter("foot", foot - Vector2(at.y, at.z))
		mat.set_shader_parameter("grip", grip - Vector2(at.y, at.z))
		mat.set_shader_parameter("lean", LEAN[kind])
		mat.set_shader_parameter("pedal", HazardView.CRANK if kind == RiderSim.Kind.BIKE else 0.0)
	elif kind == RiderSim.Kind.SKATE:
		mat.set_shader_parameter("dancing", true)
		mat.set_shader_parameter("raise", 0.55)
		mat.set_shader_parameter("crouch", CROUCH.x)
		mat.set_shader_parameter("stance", CROUCH.y)
	ride.near = _people(CrowdBodies.person_mesh(), n, false, mat)
	ride.far = _people(CrowdBodies.shade_mesh(false), n, false, mat)
	ride.shade = _people(CrowdBodies.shade_mesh(false), n, true, mat)


func _people(mesh: Mesh, n: int, shade: bool, mat: Material) -> MultiMesh:
	var mm := CrowdBodies.multimesh(mesh, n)
	var body := CrowdBodies.drawn(mm, shade)
	body.material_override = mat
	add_child(body)
	return mm


func _many(mesh: Mesh, n: int, shadow: bool) -> MultiMesh:
	var mm := CrowdBodies.multimesh(_painted(mesh), n)
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	if not shadow:
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)
	return mm


## The sculpted ones have a surface called "paint", which takes each one's own color.
static func _painted(mesh: Mesh) -> Mesh:
	var out: Mesh = mesh.duplicate()
	for k in out.get_surface_count():
		var what := out.surface_get_material(k).resource_name
		if what == "paint":
			var paint := ShaderMaterial.new()
			paint.shader = PAINT
			out.surface_set_material(k, paint)
		elif what == "trim":
			out.surface_set_material(k, HazardView.paint_of(what, Color.WHITE))
	return out


## An electric one: a deck, a bent neck, a stem and its bar.
static func _scooter() -> ArrayMesh:
	var t := ToyMesh.new()
	var cache: Dictionary[String, Material] = {}
	var ink := ToyMesh.paint(cache, "ink", KICK_INK, 0.5)
	var grip := ToyMesh.paint(cache, "grip", Color("#1d1f22"), 0.9)
	var mark := ToyMesh.paint(cache, "mark", Color("#5fc9a0"), 0.5)
	t.box(ink, Vector3(0.15, 0.05, 0.62), Vector3(0.0, 0.12, 0.03))
	t.box(grip, Vector3(0.13, 0.006, 0.52), Vector3(0.0, 0.148, 0.05))
	t.box(mark, Vector3(0.154, 0.016, 0.4), Vector3(0.0, 0.12, 0.03))
	var neck := PackedVector3Array(
		[Vector3(0.0, 0.13, -0.26), Vector3(0.0, 0.24, -0.38), Vector3(0.0, 1.06, -0.31)]
	)
	t.tube(ink, neck, 0.024)
	t.tube(ink, PackedVector3Array([Vector3(0.0, 0.26, -0.39), Vector3(0.0, 0.11, -0.42)]), 0.02)
	var bar := PackedVector3Array([Vector3(-0.24, 1.07, -0.3), Vector3(0.24, 1.07, -0.3)])
	t.tube(grip, bar, 0.018)
	t.box(ink, Vector3(0.1, 0.03, 0.2), Vector3(0.0, 0.2, 0.42), Basis(Vector3.RIGHT, 0.25))
	return t.mesh()


static func _small_wheel() -> ArrayMesh:
	var t := ToyMesh.new()
	var cache: Dictionary[String, Material] = {}
	var rubber := ToyMesh.paint(cache, "rubber", Color("#232528"), 0.9)
	var hub := ToyMesh.paint(cache, "hub", Color("#a8adb2"), 0.4, 0.5)
	var on_side := Basis(Vector3.BACK, PI * 0.5)
	var r := KICK_WHEEL.x
	t.cylinder(rubber, r, r, 0.045, Vector3.ZERO, 14, on_side)
	t.cylinder(hub, r * 0.5, r * 0.5, 0.05, Vector3.ZERO, 6, on_side)
	return t.mesh()
