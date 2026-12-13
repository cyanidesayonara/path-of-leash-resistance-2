class_name PetancaSim
extends RefCounted
## Petanca court in a plaza (backlog 33, docs/specs/el-barri.md): a steel boule
## rolls toward the jack (bolig) and the dog can boop it off course.

const BOULE_RADIUS := 0.14  # m (oversized slightly so it reads from play camera)
const JACK_RADIUS := 0.07  # m
const THROW_SPEED := 5.2  # m/s
const THROW_PAUSE := 2.2  # s between throws
const ROLL_DAMP := 0.85  # 1/s
const STOP_SPEED := 0.25  # m/s
const BOOP_PAD := 0.25  # m extra reach for nose boop
const BOOP_SPEED := 6.5  # m/s
const BOOP_COOLDOWN := 1.0  # s
const MAX_RANGE := 22.0  # m from throw end before resetting

var start_at := Vector3.ZERO
var jack_at := Vector3.ZERO
var boule := Vector3.ZERO
var vel := Vector3.ZERO
var pause := 0.6
var boop_cd := 0.0
var boop_flash := 0.0
var boops := 0


static func court_of(layout: Layout) -> Array[Vector3]:
	if layout.anchors.has("petanca_0") and layout.anchors.has("petanca_1"):
		return [layout.anchors["petanca_0"], layout.anchors["petanca_1"]]
	return []


func _init(p_start: Vector3, p_jack: Vector3) -> void:
	start_at = p_start
	jack_at = p_jack
	boule = p_start
	vel = Vector3.ZERO


func step(dogs: Array[DogSim], dt: float) -> void:
	boop_cd = maxf(0.0, boop_cd - dt)
	boop_flash = maxf(0.0, boop_flash - dt)
	if pause > 0.0:
		pause -= dt
		if pause <= 0.0:
			_launch()
	else:
		boule += vel * dt
		vel *= SimMath.exp(-ROLL_DAMP * dt)
		var speed := Vector2(vel.x, vel.z).length()
		var out_of_court := boule.distance_to(start_at) > MAX_RANGE
		if speed < STOP_SPEED or out_of_court:
			vel = Vector3.ZERO
			pause = THROW_PAUSE
	if boop_cd <= 0.0:
		_check_boop(dogs)


func write_state(out: StreamPeerBuffer) -> void:
	for v: Vector3 in [boule, vel]:
		out.put_double(v.x)
		out.put_double(v.y)
		out.put_double(v.z)
	out.put_double(pause)
	out.put_double(boop_cd)
	out.put_32(boops)


func _launch() -> void:
	boule = start_at
	var to := Vector3(jack_at.x - start_at.x, 0.0, jack_at.z - start_at.z)
	var dir := to.normalized() if to.length_squared() > 1e-6 else Vector3.RIGHT
	vel = dir * THROW_SPEED


func _check_boop(dogs: Array[DogSim]) -> void:
	var reach := DogSim.RADIUS + BOULE_RADIUS + BOOP_PAD
	for d in dogs:
		var flat := Vector2(boule.x - d.position.x, boule.z - d.position.z)
		if flat.length() > reach:
			continue
		var kick := Vector2(d.facing.x, d.facing.z)
		if kick.length_squared() < 1e-6:
			kick = flat if flat.length_squared() > 1e-6 else Vector2.RIGHT
		kick = kick.normalized()
		vel = Vector3(kick.x, 0.0, kick.y) * BOOP_SPEED
		pause = 0.0
		boops += 1
		boop_cd = BOOP_COOLDOWN
		boop_flash = 0.6
		return
