class_name WhirlSim
extends RefCounted
## Whirl and fling around a pole (docs/specs/whirl.md): the other way a coil
## comes off a lamppost. Planar orbit on XZ, 3D presentation in CapsuleView.

enum State { IDLE, WHIRLING, FLUNG, COOLDOWN }

const ARM_TIME := 0.25  # s
const ARM_TURNS := 0.55  # turns
const ARM_TENSION := 8.0  # m/s^2
const REARM_TIME := 0.9  # s
const ORBIT_RADIUS := 0.56  # m (PoLR 1 38 px at 68 px = 1 m)
const ORBIT_PAD := 0.15  # m beyond pole.radius + HumanSim.RADIUS
const OMEGA_START := 6.0  # rad/s
const OMEGA_ACCEL := 18.0  # rad/s^2
const OMEGA_MAX := 20.0  # rad/s
const FLING_MIN := 5.3  # m/s (360 px/s)
const FLING_MAX := 14.0  # m/s (950 px/s)
const TURN_BUDGET_MIN := 0.6  # turns
const TURN_BUDGET_MAX := 4.0  # turns
const TURN_BUDGET_SCALE := 1.4
const WHIRL_TIMEOUT := 3.5  # s
const FREE_SLIP_TIME := 0.8  # s
const FLING_DAMP := 3.2  # 1/s
const FLING_STOP_SPEED := 0.5  # m/s
const FLING_MAX_TIME := 2.0  # s
const ORBIT_PULL_SPEED := 12.0  # m/s cap on pull into orbit (0.1 m/tick < HumanSim.RADIUS)

var state: State = State.IDLE
var arm_timer := 0.0
var timer := 0.0
var pole_id := -1
var pole_center := Vector2.ZERO
var orbit_r := ORBIT_RADIUS
var angle := 0.0
var spin_dir := 1.0
var omega := 0.0
var turn_budget := TURN_BUDGET_MIN
var turns_done := 0.0
var fling_vel := Vector3.ZERO


func is_active() -> bool:
	return state == State.WHIRLING or state == State.FLUNG


func reset() -> void:
	state = State.IDLE
	arm_timer = 0.0
	timer = 0.0
	pole_id = -1
	pole_center = Vector2.ZERO
	orbit_r = ORBIT_RADIUS
	angle = 0.0
	spin_dir = 1.0
	omega = 0.0
	turn_budget = TURN_BUDGET_MIN
	turns_done = 0.0
	fling_vel = Vector3.ZERO


func step(
	human: HumanSim,
	rope: RopeSim,
	tug: TugSim,
	obs: RopeObstacles,
	solids: Array[Solid],
	dt: float
) -> void:
	match state:
		State.IDLE:
			_step_idle(human, rope, tug, obs, dt)
		State.WHIRLING:
			_step_whirling(human, rope, solids, dt)
		State.FLUNG:
			_step_flung(human, solids, dt)
		State.COOLDOWN:
			timer += dt
			if timer >= REARM_TIME:
				state = State.IDLE
				timer = 0.0
				arm_timer = 0.0


func write_state(out: StreamPeerBuffer) -> void:
	out.put_u8(state)
	out.put_double(arm_timer)
	out.put_double(timer)
	out.put_32(pole_id)
	out.put_double(pole_center.x)
	out.put_double(pole_center.y)
	out.put_double(orbit_r)
	out.put_double(angle)
	out.put_double(spin_dir)
	out.put_double(omega)
	out.put_double(turn_budget)
	out.put_double(turns_done)
	out.put_double(fling_vel.x)
	out.put_double(fling_vel.z)


func _step_idle(
	human: HumanSim, rope: RopeSim, tug: TugSim, obs: RopeObstacles, dt: float
) -> void:
	var turns := maxf(absf(rope.nearest_pole_coil) / TAU, absf(rope.static_winding))
	var ready := (
		rope.nearest_pole >= 0
		and rope.nearest_pole < obs.size()
		and obs.is_pole(rope.nearest_pole)
		and turns >= ARM_TURNS
		and tug.tension >= ARM_TENSION
	)
	if not ready:
		arm_timer = maxf(0.0, arm_timer - dt * 2.0)
		return
	arm_timer += dt
	if arm_timer < ARM_TIME:
		return
	pole_id = rope.nearest_pole
	pole_center = obs.center[pole_id]
	orbit_r = maxf(ORBIT_RADIUS, obs.radius[pole_id] + HumanSim.RADIUS + ORBIT_PAD)
	angle = atan2(human.position.z - pole_center.y, human.position.x - pole_center.x)
	# Unwind direction: opposite whichever measure carried the larger coil.
	var coil := (
		rope.nearest_pole_coil
		if absf(rope.nearest_pole_coil) / TAU >= absf(rope.static_winding)
		else rope.static_winding
	)
	spin_dir = -1.0 if coil >= 0.0 else 1.0
	turn_budget = clampf(turns * TURN_BUDGET_SCALE, TURN_BUDGET_MIN, TURN_BUDGET_MAX)
	turns_done = 0.0
	omega = OMEGA_START
	timer = 0.0
	arm_timer = 0.0
	state = State.WHIRLING
	rope.whirl = true
	human.paused = true
	human.velocity = Vector3.ZERO
	# A whirl can start mid-yank: the yank eases rope.rest in and keeps the
	# full reel in base_rest, so the reel comes back before the tug forgets.
	rope.rest = tug.base_rest
	tug.reset(tug.base_rest)


func _step_whirling(human: HumanSim, rope: RopeSim, solids: Array[Solid], dt: float) -> void:
	rope.whirl = true
	human.paused = true
	omega = minf(OMEGA_MAX, omega + OMEGA_ACCEL * dt)
	var d_ang := omega * dt
	angle += spin_dir * d_ang
	turns_done += d_ang / TAU
	timer += dt
	var target := Vector3(
		pole_center.x + cos(angle) * orbit_r, human.position.y, pole_center.y + sin(angle) * orbit_r
	)
	human.position = human.position.move_toward(target, ORBIT_PULL_SPEED * dt)
	var tangent := Vector3(-sin(angle) * spin_dir, 0.0, cos(angle) * spin_dir)
	if tangent.length_squared() > 1e-6:
		human.facing = tangent.normalized()
	human.collide(solids)
	if turns_done >= turn_budget or timer >= WHIRL_TIMEOUT:
		var frac := clampf((omega - OMEGA_START) / (OMEGA_MAX - OMEGA_START), 0.0, 1.0)
		fling_vel = human.facing * lerpf(FLING_MIN, FLING_MAX, frac)
		rope.whirl = false
		rope.free_slip = FREE_SLIP_TIME
		state = State.FLUNG
		timer = 0.0


func _step_flung(human: HumanSim, solids: Array[Solid], dt: float) -> void:
	human.paused = true
	var want := human.position + fling_vel * dt
	human.position = want
	human.collide(solids)
	var push := Vector2(human.position.x - want.x, human.position.z - want.z)
	if push.length_squared() > 1e-6:
		var n := push.normalized()
		var v := Vector2(fling_vel.x, fling_vel.z)
		var into := v.dot(n)
		if into < 0.0:
			v -= n * into
		v *= 0.5
		fling_vel = Vector3(v.x, 0.0, v.y)
	fling_vel *= exp(-FLING_DAMP * dt)
	timer += dt
	if fling_vel.length() < FLING_STOP_SPEED or timer >= FLING_MAX_TIME:
		fling_vel = Vector3.ZERO
		human.paused = false
		state = State.COOLDOWN
		timer = 0.0
