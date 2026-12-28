class_name SurpriseBubbles
extends Surprise
## Somebody on a balcony blows soap bubbles. They come down over the street, and
## burst on the ground, on a wall or on a dog's nose.

const COUNT := 26
const EVERY := 0.16  # s between two
const SINKS := Vector2(0.45, 0.8)  # m/s
const OUT := Vector2(0.5, 1.5)  # m/s, over the street
const SIZE := Vector2(0.07, 0.19)  # m
const DRAWN := 0.45  # m/s, toward the dog, or she would never get one
const SWAY := 0.35  # m/s
const NOSE := 0.5  # m from her middle, or near it
const RAIL := 1.15  # m over the balcony's floor

var bubbles: MultiMesh
var at := PackedVector3Array()
var burst := 0  # by a dog

var _size := PackedFloat32Array()
var _pace := PackedVector2Array()
var _from := Transform3D.IDENTITY
var _t := 0.0


func _init() -> void:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 14
	ball.rings = 8
	bubbles = MultiMesh.new()
	bubbles.transform_format = MultiMesh.TRANSFORM_3D
	bubbles.mesh = ball
	bubbles.instance_count = COUNT
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = bubbles
	var film := ShaderMaterial.new()
	film.shader = preload("res://view/shaders/soap_bubble.gdshader")
	mi.material_override = film
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	add_child(mi)


func from_balcony() -> bool:
	return true


func start(_dog: Vector3, _heading: Vector3, balcony: Transform3D) -> bool:
	_from = balcony
	_t = 0.0
	burst = 0
	at.clear()
	_size.clear()
	_pace.clear()
	for _k in COUNT:
		at.append(_from * Vector3(rng.randf_range(-0.3, 0.3), RAIL, 0.5))
		_size.append(rng.randf_range(SIZE.x, SIZE.y))
		_pace.append(Vector2(rng.randf_range(OUT.x, OUT.y), rng.randf_range(SINKS.x, SINKS.y)))
	return true


func step(dt: float, dogs: Array[DogSim]) -> bool:
	_t += dt
	var left := 0
	for i in COUNT:
		var age := _t - i * EVERY
		if age > 0.0 and _size[i] > 0.0:
			_float(i, age, dt, dogs)
		left += int(_size[i] > 0.0)
		var size := _size[i] * smoothstep(0.0, 0.3, age)
		var wobble := 0.08 * sin(age * 7.0 + i)
		var shape := Vector3(size * (1.0 + wobble), size * (1.0 - wobble), size)
		MeshSpots.put(bubbles, i, Transform3D(Basis.from_scale(shape), at[i]))
	return left > 0


func _float(i: int, age: float, dt: float, dogs: Array[DogSim]) -> void:
	var out := _from.basis.z.normalized() * _pace[i].x * exp(-age * 0.25)
	var sway := Vector3(
		sin(age * 1.1 + i * 2.1), 0.4 * sin(age * 1.9 + i), cos(age * 0.9 + i * 1.3)
	)
	var to := dogs[0].position - at[i] if not dogs.is_empty() else Vector3.ZERO
	out += Vector3(to.x, 0.0, to.z).limit_length(1.0) * DRAWN
	at[i] += (out + sway * SWAY + Vector3.DOWN * _pace[i].y * smoothstep(0.0, 1.0, age)) * dt
	var by_dog := false
	for d in dogs:
		by_dog = by_dog or at[i].distance_to(d.position + Vector3.UP * 0.35) < NOSE
	var wall := clear(at[i], _size[i]).distance_to(at[i]) > 0.001
	if by_dog or (wall and age > 1.5) or at[i].y < ground(at[i], -INF) + _size[i]:
		burst += int(by_dog)
		_size[i] = 0.0
		tell("pop", at[i])
