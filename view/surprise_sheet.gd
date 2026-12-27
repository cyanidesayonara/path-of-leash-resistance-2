class_name SurpriseSheet
extends Surprise
## A sheet comes off its line and sails down. If the dog is under it, it lands on
## her, and for a few steps she wears it like a cape.

enum Is { FALLING, WORN, DOWN }

const SIZE := Vector2(1.7, 1.5)  # m
const SINKS := 0.95  # m/s
const SWING := 1.1  # m/s, from side to side
const DRAWN := 1.9  # m/s, toward a dog who is not far from under it
const SAILS := 1.0  # m/s, away from the house to begin with
const CATCH := Vector2(6.0, 0.7)  # m: from there it is drawn to her, there it lands on her
const TOP := 0.62  # m, a dog's back
const WEARS := 4.5  # s
const LIES := 9.0  # s
const SETTLE := 5.0  # 1/s
const LINE := 1.6  # m over the balcony's floor
const COLORS: Array[Color] = [Color("#ddd2ba"), Color("#a9c3d6"), Color("#dba995")]

var state := Is.FALLING
var at := Vector3.ZERO
var wearer: DogSim = null

var _t := 0.0
var _yaw := 0.0
var _side := Vector3.RIGHT
var _out := Vector3.ZERO
var _draped := 0.0
var _off := Vector3.ZERO  # from where it goes on her
var _cloth: MeshInstance3D
var _paint := ShaderMaterial.new()


func _init() -> void:
	var sheet := PlaneMesh.new()
	sheet.size = SIZE
	sheet.subdivide_width = 18
	sheet.subdivide_depth = 16
	_paint.shader = preload("res://view/shaders/loose_sheet.gdshader")
	_cloth = SkinMesh.part(self, sheet, _paint)
	_cloth.extra_cull_margin = 1.0


func from_balcony() -> bool:
	return true


func start(_dog: Vector3, _heading: Vector3, balcony: Transform3D) -> bool:
	at = balcony * Vector3(0.0, LINE, 0.9)
	_side = balcony.basis.x.normalized()
	_out = balcony.basis.z.normalized() * SAILS
	_yaw = rng.randf() * TAU
	_t = 0.0
	_draped = 0.0
	state = Is.FALLING
	wearer = null
	_paint.set_shader_parameter("color", COLORS[rng.randi() % COLORS.size()])
	return true


func step(dt: float, dogs: Array[DogSim]) -> bool:
	_t += dt
	match state:
		Is.FALLING:
			_fall(dt, dogs)
		Is.WORN:
			_off *= exp(-dt * SETTLE * 2.0)
			at = wearer.position + Vector3.UP * TOP + _off
			_yaw = lerp_angle(_yaw, atan2(-wearer.facing.x, -wearer.facing.z), minf(1.0, dt * 9.0))
			if _t > WEARS:
				state = Is.DOWN
				_t = 0.0
				at -= wearer.facing * 0.5
		Is.DOWN:
			var floor_at := ground(at, at.y) + 0.03
			at.y = lerpf(at.y, floor_at, minf(1.0, dt * SETTLE))
	_draped = move_toward(_draped, 1.0 if state == Is.WORN else 0.0, dt * SETTLE)
	_paint.set_shader_parameter("draped", smoothstep(0.0, 1.0, _draped))
	var still := smoothstep(0.0, 0.6, _t) if state == Is.DOWN else 0.0
	_paint.set_shader_parameter("flying", 1.0 - still if state != Is.WORN else 0.0)
	var tilt := 0.35 * cos(_t * 2.3) if state == Is.FALLING else 0.0
	var size := 1.0 - smoothstep(LIES - 0.5, LIES, _t) if state == Is.DOWN else 1.0
	var turned := Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, tilt)
	_cloth.transform = Transform3D(turned.scaled(Vector3.ONE * maxf(size, 0.001)), at)
	return state != Is.DOWN or _t < LIES


func _fall(dt: float, dogs: Array[DogSim]) -> void:
	var go := _side * SWING * sin(_t * 2.3) + Vector3.DOWN * SINKS + _out
	for d in dogs:
		var off := Vector3(d.position.x - at.x, 0.0, d.position.z - at.z)
		if off.length() < CATCH.x and at.y > d.position.y + TOP:
			go += off.limit_length(1.0) * DRAWN
		if off.length() < CATCH.y and absf(at.y - d.position.y - TOP) < 0.15:
			state = Is.WORN
			wearer = d
			_off = at - d.position - Vector3.UP * TOP
			_t = 0.0
			tell("flump", at)
			return
	at += go * dt
	var out := clear(at, 0.5)
	at = Vector3(out.x, at.y, out.z)
	_yaw += dt * 0.5
	if at.y < ground(at, -INF) + 0.12:
		state = Is.DOWN
		_t = 0.0
		tell("flump", at)
