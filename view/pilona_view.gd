class_name PilonaView
extends Node3D
## The bollards that rise (docs/specs/pilones.md), drawn from PilonaSim: the
## built posts moved up and down, a steel ring in the paving where each one
## sleeps, the lamp in its cap, which strobes amber before it comes up and
## glows red while it stands, a beep, and the motor. Reads the sim, never
## writes it.

const RING_IN := 0.15  # m
const RING_OUT := 0.24  # m
const HALO_OUT := 0.62  # m, the light it throws on the stone
const CAP := 0.1  # m
const LAID := 0.006  # m
const STROBES := 4.0  # flashes over the warning
const HEARD := 40.0  # m
const STEEL := Color("#8b9094")
const ASLEEP := Color("#3d3a34")
const AMBER := Color("#ffae1f")
const RED := Color("#ff4b33")

var _world: SimWorld
var _built: Array[Node3D] = []
var _lamps: StandardMaterial3D
var _halo: StandardMaterial3D
var _caps: Array[Node3D] = []
var _beep: AudioStreamPlayer3D
var _motor: AudioStreamPlayer3D
var _was := PilonaSim.Phase.DOWN


func bind(world: SimWorld) -> void:
	_world = world
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_caps.clear()
	_built.clear()
	if world.pilones == null:
		return
	_lamps = _glow()
	_halo = _glow()
	_halo.vertex_color_use_as_albedo = true
	_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var steel := StandardMaterial3D.new()
	steel.albedo_color = STEEL
	steel.metallic = 0.4
	steel.roughness = 0.45
	for foot in world.pilones.feet:
		_still(_ring(RING_IN, RING_OUT), steel, foot + Vector3.UP * LAID)
		_still(_ring(RING_OUT, HALO_OUT, 0.0), _halo, foot + Vector3.UP * LAID * 0.7)
		var lamp := CylinderMesh.new()
		lamp.top_radius = CAP
		lamp.bottom_radius = CAP
		lamp.height = 0.012
		lamp.radial_segments = 16
		_caps.append(_still(lamp, _lamps, foot))
	_beep = _sound(CoastSynth.beeps(PilonaSim.STROBE_TIME, int(STROBES)), -5.0)
	_motor = _sound(CoastSynth.motor(PilonaSim.SINK_TIME), -9.0)
	draw(0.0)


func draw(alpha: float) -> void:
	if _world == null or _world.pilones == null:
		return
	var sim := _world.pilones
	var phase := sim.phase()
	if phase != _was and is_inside_tree():
		if phase == PilonaSim.Phase.STROBE:
			_beep.play()
		elif phase == PilonaSim.Phase.RISE or phase == PilonaSim.Phase.SINK:
			_motor.play()
	_was = phase
	var rise := sim.up()
	if phase == PilonaSim.Phase.RISE:
		rise = minf(rise + alpha * SimClock.DT / PilonaSim.RISE_TIME, 1.0)
	elif phase == PilonaSim.Phase.SINK:
		rise = maxf(rise - alpha * SimClock.DT / PilonaSim.SINK_TIME, 0.0)
	_light(sim, phase)
	if _built.is_empty() and is_inside_tree():
		_find(sim)
	for k in sim.posts.size():
		var high := sim.posts[k].half.y * 2.0
		_caps[k].position = sim.feet[k] + Vector3.UP * (high * rise + LAID)
	for n in _built:
		var k: int = n.get_meta("pilona")
		n.position.y = sim.feet[k].y + sim.posts[k].half.y * (2.0 * rise - 1.0) - LAID


## Amber flashes quicken to the rise; red while they stand; asleep between.
func _light(sim: PilonaSim, phase: PilonaSim.Phase) -> void:
	var color := ASLEEP
	var thrown := 0.0
	if phase == PilonaSim.Phase.STROBE:
		var on := fposmod(sim.share() * STROBES, 1.0) < 0.55
		color = AMBER if on else ASLEEP
		thrown = 0.55 if on else 0.0
	elif phase != PilonaSim.Phase.DOWN:
		color = RED
	_lamps.albedo_color = color
	_halo.albedo_color = Color(AMBER, thrown)


## The posts GreyboxBuilder built for this layout, whichever session's.
func _find(sim: PilonaSim) -> void:
	for n in get_tree().get_nodes_in_group(PilonaSim.KIND):
		var node := n as Node3D
		for k in sim.posts.size():
			if str(node.get_meta(GreyboxBuilder.META, "")) == sim.posts[k].id:
				node.set_meta("pilona", k)
				_built.append(node)


func _still(mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = GreyboxBuilder.RANGE_SMALL
	add_child(mi)
	return mi


static func _glow() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = ASLEEP
	return m


## A flat ring on the ground, as strong as `edge` at its rim.
static func _ring(near: float, far: float, edge := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var sides := 28
	for k in sides:
		var a := Vector3(cos(TAU * k / sides), 0.0, sin(TAU * k / sides))
		var b := Vector3(cos(TAU * (k + 1) / sides), 0.0, sin(TAU * (k + 1) / sides))
		for p: Vector3 in [a * near, a * far, b * far, a * near, b * far, b * near]:
			st.set_color(Color(1.0, 1.0, 1.0, 1.0 if p.length() < far - 0.001 else edge))
			st.add_vertex(p)
	return st.commit()


func _sound(stream: AudioStreamWAV, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = db
	p.unit_size = 6.0
	p.max_distance = HEARD
	p.bus = AudioBuses.EFFECTS
	var mid := Vector3.ZERO
	for foot in _world.pilones.feet:
		mid += foot / _world.pilones.feet.size()
	p.position = mid + Vector3.UP * 0.5
	add_child(p)
	return p
