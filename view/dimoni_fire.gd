class_name DimoniFire
extends Node3D
## The Dimoni on his float as he burns (docs/specs/cremada.md): the paint goes
## black from below, the flames climb him, and at the end he falls in and
## glows. CremadaSim says how far it has got.

const FLAME := preload("res://view/shaders/flame.gdshader")
const CHAR := preload("res://view/shaders/charring.gdshader")
const TONGUES := 54
const EMBERS := 70
const EMBER_LIFE := 3.4  # s
const FALL_FROM := 0.93  # of the burn, when he starts to fall in
const HEAP := 0.2  # of his height, what is left of him
const COOLS := 40.0  # s until the heap has stopped glowing
const LIGHT := Color("#ff8a3a")
const SPARK := Color("#ffb45a")
const REACH := 26.0  # m the firelight goes

var _him: Node3D
var _half := Vector3.ONE
var _foot := 0.0
var _skins: Array[ShaderMaterial] = []
var _tongues: MultiMesh
var _embers: MultiMesh
var _flames := ShaderMaterial.new()
var _light := OmniLight3D.new()
var _time := 0.0


## Takes over the drawn Dimoni in `city`; false where there is none.
func bind(city: Node3D, layout: Layout) -> bool:
	var him := layout.solid(CremadaSim.DIMONI)
	_him = city.get_node_or_null(CremadaSim.DIMONI) as Node3D
	if him == null or _him == null:
		return false
	_half = him.half
	_foot = him.bottom()
	position = Vector3(him.center.x, _foot, him.center.z)
	for n: MeshInstance3D in _him.find_children("*", "MeshInstance3D", true, false):
		_wrap(n)
	if _him is MeshInstance3D:
		_wrap(_him as MeshInstance3D)
	var card := QuadMesh.new()
	card.center_offset = Vector3(0.0, 0.5, 0.0)
	_flames.shader = FLAME
	_tongues = _many(card, TONGUES, _flames, true)
	for k in TONGUES:
		_tongues.set_instance_custom_data(k, Color(TracaView._hash(k * 1.37), 0.0, 0.0, 0.0))
	var bit := BoxMesh.new()
	bit.size = Vector3.ONE * 0.05
	_embers = _many(bit, EMBERS, glowing(SPARK, 4.0), false)
	_light.light_color = LIGHT
	_light.omni_range = REACH
	_light.omni_attenuation = 1.1
	_light.position = Vector3.UP * _half.y * 1.2
	add_child(_light)
	draw(0.0, 0.0, 0.0)
	return true


## `burnt` 0 to 1 and, once it is 1, `since` s.
func draw(burnt: float, since: float, dt: float) -> void:
	_time += dt
	var lit := burnt > 0.0
	visible = lit
	var heat := smoothstep(0.0, 0.25, burnt)
	var fallen := smoothstep(FALL_FROM, 1.0, burnt)
	if burnt >= 1.0:
		heat = exp(-since / COOLS * 4.0)
	for m in _skins:
		m.set_shader_parameter("burnt", minf(burnt, 0.86))
		m.set_shader_parameter("glow", heat)
	if _him != null and lit:
		var tall := lerpf(1.0, HEAP, fallen * fallen)
		_him.scale.y = tall
		_him.position.y = _foot + _half.y * tall
	if not lit:
		return
	var top := _half.y * 2.0 * minf(burnt * 1.7, 1.0) * lerpf(1.0, HEAP, fallen)
	_flames.set_shader_parameter("strength", clampf(heat * 1.3, 0.0, 1.0))
	for k in TONGUES:
		_tongues.set_instance_transform(k, _tongue(k, top, heat))
	for k in EMBERS:
		_embers.set_instance_transform(k, _ember(k, top, heat))
	var beat := 0.82 + 0.12 * sin(_time * 11.0) + 0.1 * sin(_time * 23.7 + 1.0)
	_light.light_energy = 7.0 * heat * beat * lerpf(1.0, 0.55, fallen)


## One tongue: on him somewhere under `top`, larger the lower it stands.
func _tongue(k: int, top: float, heat: float) -> Transform3D:
	var a := TAU * TracaView._hash(k * 3.1)
	var up := TracaView._hash(k + 0.5)
	var out := sqrt(TracaView._hash(k * 7.7)) * lerpf(1.0, 0.45, up)
	var at := Vector3(cos(a) * _half.x * out, up * top, sin(a) * _half.z * out)
	var pulse := 0.8 + 0.2 * sin(_time * (5.0 + 3.0 * up) + k)
	var tall := (1.0 + top * 0.36) * lerpf(1.25, 0.8, up) * pulse * heat
	return Transform3D(Basis.from_scale(Vector3(tall * 0.62, tall, 1.0)), at)


func _ember(k: int, top: float, heat: float) -> Transform3D:
	var age := fposmod(_time / EMBER_LIFE + TracaView._hash(k * 2.3), 1.0)
	var a := TAU * TracaView._hash(k * 5.9)
	var out := _half.x * (0.3 + 0.6 * TracaView._hash(k * 1.9)) * (1.0 + age)
	var sway := sin(_time * 2.2 + k) * 0.5 * age
	var at := Vector3(cos(a) * out + sway, top * 0.5 + age * (7.0 + 4.0 * up_of(k)), sin(a) * out)
	return Transform3D(Basis.from_scale(Vector3.ONE * (1.0 - age) * heat), at)


static func up_of(k: int) -> float:
	return TracaView._hash(k * 4.7)


## His own paint, on the shader that burns it.
func _wrap(n: MeshInstance3D) -> void:
	if n.mesh == null:
		return
	for i in n.mesh.get_surface_count():
		var was := n.mesh.surface_get_material(i) as StandardMaterial3D
		var m := ShaderMaterial.new()
		m.shader = CHAR
		if was != null:
			m.set_shader_parameter("paint", was.albedo_color)
			m.set_shader_parameter("rough", was.roughness)
		m.set_shader_parameter("low", -_half.y)
		m.set_shader_parameter("high", _half.y)
		n.set_surface_override_material(i, m)
		_skins.append(m)


func _many(mesh: Mesh, n: int, mat: Material, told_apart: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = told_apart
	mm.mesh = mesh
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-8.0, -1.0, -8.0), Vector3(16.0, 24.0, 16.0))  # coord-ok: a size
	add_child(mi)
	return mm


static func glowing(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m
