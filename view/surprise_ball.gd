class_name SurpriseBall
extends Surprise
## A football somebody lost. It rolls out ahead of the dog and off the walls, and
## a dog who runs into it sends it on.

const R := 0.2  # m, larger than life, to be seen
const START := 11.0  # m ahead of her
const ROLLS := 4.6  # m/s
const HOP := 2.6  # m/s up
const GRAVITY := 9.8
const BOUNCE := 0.52
const SLOWS := 0.5  # 1/s
const KICK := Vector2(1.35, 1.6)  # times her speed, and m/s on top
const REACH := 0.42  # m, her chest and paws
const LASTS := 22.0  # s after anybody last touched it
const FAR := 34.0  # m
const THUD := 1.2  # m/s, what is heard

var at := Vector3.ZERO
var going := Vector3.ZERO
var kicks := 0

var _age := 0.0
var _since := 0.0
var _ball: MeshInstance3D


func _init() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = R
	mesh.height = R * 2.0
	mesh.radial_segments = 20
	mesh.rings = 10
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://view/shaders/football.gdshader")
	_ball = SkinMesh.part(self, mesh, paint)


func start(dog: Vector3, heading: Vector3, _balcony: Transform3D) -> bool:
	var aside := Vector3.UP.cross(heading) * (1.0 if rng.randf() < 0.5 else -1.0)
	var from := dog + heading * START + aside * 5.0 + Vector3.UP * R
	at = clear(clear(from, R + 0.1), R + 0.1)
	var floor_at := ground(at, -INF)
	if at.distance_to(from) > 5.5 or absf(floor_at - dog.y) > 0.6:
		return false
	at.y = floor_at + 0.9
	var to := dog + heading * 4.0 - aside * 2.0
	going = Vector3(to.x - at.x, 0.0, to.z - at.z).normalized() * ROLLS + Vector3.UP * HOP
	kicks = 0
	_age = 0.0
	_since = 1.0
	return true


func step(dt: float, dogs: Array[DogSim]) -> bool:
	_age += dt
	_since += dt
	going.y -= GRAVITY * dt
	var was := at
	at += going * dt
	_walls()
	_floor(dt)
	var near := INF
	for d in dogs:
		near = minf(near, at.distance_to(d.position))
		_paws(d)
	_roll(at - was)
	_ball.position = at
	return near < FAR and _age < LASTS


func _walls() -> void:
	var out := clear(at, R)
	var push := Vector3(out.x - at.x, 0.0, out.z - at.z)
	if push.length() > 0.0005:
		var n := push.normalized()
		var into := going.dot(n)
		if into < 0.0:
			going -= n * into * (1.0 + BOUNCE)
			_thud(-into)
		at = Vector3(out.x, at.y, out.z)


func _floor(dt: float) -> void:
	var floor_at := ground(at, at.y - 1.0) + R
	if at.y > floor_at:
		return
	at.y = floor_at
	if going.y < -THUD:
		_thud(-going.y)
		going.y *= -BOUNCE
	else:
		going.y = 0.0
	var slow := exp(-SLOWS * dt)
	going = Vector3(going.x * slow, going.y, going.z * slow)


func _paws(d: DogSim) -> void:
	var off := Vector3(at.x - d.position.x, 0.0, at.z - d.position.z)
	if off.length() > REACH or at.y - d.position.y > 0.7 or _since < 0.25:
		return
	var away := off.normalized() if off.length() > 0.01 else d.facing
	var hard := maxf(0.0, d.velocity.dot(away)) * KICK.x + KICK.y
	going = away * hard + Vector3.UP * minf(HOP, hard * 0.4)
	at += away * 0.05
	_since = 0.0
	_age = 0.0
	kicks += 1
	_thud(hard)


func _roll(moved: Vector3) -> void:
	var flat := Vector3(moved.x, 0.0, moved.z)
	if flat.length() > 0.0001:
		var axis := Vector3.UP.cross(flat).normalized()
		_ball.basis = (Basis(axis, flat.length() / R) * _ball.basis).orthonormalized()


func _thud(hard: float) -> void:
	if hard > THUD:
		tell("ball", at)
