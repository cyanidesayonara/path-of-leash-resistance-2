class_name DroneShow
extends Node3D
## The drones that fly before the Dimoni burns (docs/specs/cremada.md): they
## come up off the sand, draw one figure after another (DroneFigures), and the
## last of them, the Dimoni's own face, rains the fire that lights him.

const DRONES := 500
const SPARKS := 420
const SIZE := 13.5  # m to a figure's unit
const RISE := 2.8  # s off the ground
const CHANGE := 1.7  # s from one figure to the next
const RAIN_FROM := 0.86  # of the show
const RAIN_AFTER := 3.0  # s it goes on over the fire
const LEAVE := 3.0  # s, up and out
const RAIN_LIFE := 1.7  # s
const ORDER: Array[DroneFigures.Figure] = [
	DroneFigures.Figure.WALK,
	DroneFigures.Figure.PAW,
	DroneFigures.Figure.BOAT,
	DroneFigures.Figure.DEVIL
]

var _drones: MultiMesh
var _rain: MultiMesh
var _figures: Array[Array] = []
var _time := 0.0


## The middle of the show stands at `at`, facing the beach to the north.
func bind(at: Vector3) -> void:
	position = at
	rotation.y = PI
	for f in ORDER:
		_figures.append(DroneFigures.points(f, DRONES))
	var ball := SphereMesh.new()
	ball.radius = 0.14
	ball.height = 0.28
	ball.radial_segments = 6
	ball.rings = 3
	_drones = _many(ball, DRONES)
	var bit := BoxMesh.new()
	bit.size = Vector3(0.1, 0.55, 0.1)  # coord-ok: a size
	_rain = _many(bit, SPARKS)
	draw(-1.0, 0.0)


## `t` s since they took off, below 0 before that.
func draw(t: float, dt: float) -> void:
	_time += dt
	var over := CremadaSim.SHOW_TIME + RAIN_AFTER
	visible = t >= 0.0 and t < over + LEAVE
	if not visible:
		return
	var each := (CremadaSim.SHOW_TIME - RISE) / ORDER.size()
	var now := clampi(floori((t - RISE) / each), 0, ORDER.size() - 1)
	var into := t - RISE - now * each
	var went := smoothstep(over, over + LEAVE, t)
	for k in DRONES:
		var to := _at(now, k)
		var tone := _color(now, k)
		var late := 0.5 * TracaView._hash(k * 1.7)  # they do not all start at once
		if t < RISE:
			to = _start(k).lerp(to, smoothstep(late, RISE, t))
		elif now > 0:
			var f := smoothstep(late * 0.6, CHANGE, into)
			to = _at(now - 1, k).lerp(to, f) + Vector3.BACK * sin(f * PI) * (late * 6.0 - 1.5)
			tone = _color(now - 1, k).lerp(tone, f)
		to += Vector3(sin(_time * 1.3 + k), cos(_time * 1.1 + k * 2.0), 0.0) * 0.05
		to += Vector3(to.x * 0.8, 9.0 + 4.0 * late, 0.0) * went
		_drones.set_instance_transform(k, _sized(1.0 - went, to))
		_drones.set_instance_color(k, tone)
	_draw_rain(t, over)


func _draw_rain(t: float, over: float) -> void:
	var from := CremadaSim.SHOW_TIME * RAIN_FROM
	var last := ORDER.size() - 1
	for k in SPARKS:
		var turn := t / RAIN_LIFE + TracaView._hash(k * 2.7)
		var age := fposmod(turn, 1.0) * RAIN_LIFE
		var born := t - age
		if born < from or born > over:
			_rain.set_instance_transform(k, _sized(0.0, Vector3.ZERO))
			continue
		var one := int(TracaView._hash(k * 3.1 + floorf(turn) * 5.3) * DRONES) % DRONES
		var side := (TracaView._hash(k + 0.3) - 0.5) * 1.6
		var at := _at(last, one) + Vector3(side * age, -1.4 * age - 2.6 * age * age, 0.6 * age)
		_rain.set_instance_transform(k, _sized(1.0 - 0.75 * age / RAIN_LIFE, at))
		_rain.set_instance_color(k, DroneFigures.WHITE.lerp(DroneFigures.LEASH, age / RAIN_LIFE))


func _at(figure: int, k: int) -> Vector3:
	var one: Dictionary = _figures[figure][k]
	var p: Vector2 = one["at"]
	return Vector3(p.x, p.y, 0.0) * SIZE


func _color(figure: int, k: int) -> Color:
	var one: Dictionary = _figures[figure][k]
	return one["color"]


## In rows on the last of the sand, before they take off.
func _start(k: int) -> Vector3:
	@warning_ignore("integer_division")
	var row := k / 34
	return Vector3((k % 34 - 16.5) * 0.7, 0.4 - position.y, row * 0.7 + 3.0)


func _many(mesh: Mesh, n: int) -> MultiMesh:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.disable_fog = true
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -30.0, Vector3.ONE * 60.0)
	add_child(mi)
	return mm


static func _sized(size: float, at: Vector3) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * size), at)
