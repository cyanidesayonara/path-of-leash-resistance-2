class_name WhirlSim
extends RefCounted
## Whirl and fling around a pole (docs/specs/whirl.md): the other way a coil
## comes off a lamppost. Planar orbit on XZ, 3D presentation in CapsuleView.

enum State { IDLE, WHIRLING, FLUNG, COOLDOWN }

# Arming is deliberate (playtest of PR 12: a loop past a post whirled by
# accident): a wrap, a hard pull and the dog herself straining, held.
const ARM_TIME := 0.6  # s
const ARM_TURNS := 0.75  # measured turns; about a lap and a quarter run round the post
const ARM_TENSION := 18.0  # m/s^2 to start arming, of TugSim.TENSION_CAP 23.5
const ARM_TENSION_HOLD := 15.0  # m/s^2 to keep arming once started
const STRAIN_INPUT := 0.6  # move magnitude that counts as pulling
const STRAIN_DOT := 0.5  # cos of the largest angle between move and away-from-rope
const STRAIN_REACH := 0.3  # m from the collar to the rope point that gives the pull direction
const REARM_TIME := 0.9  # s
const ORBIT_RADIUS := 0.56  # m (PoLR 1 38 px at 68 px = 1 m)
const ORBIT_PAD := 0.15  # m beyond pole.radius + HumanSim.RADIUS
## A push out from the whirled pole points away from its center to within this.
const OWN_POLE_DOT := 0.9
const OMEGA_START := 5.0  # rad/s
const OMEGA_ACCEL := 10.0  # rad/s^2
const OMEGA_MAX := 12.0  # rad/s
const FLING_MIN := 2.5  # m/s
const FLING_MAX := 7.0  # m/s
# The fling leaves the orbit this far outward of its tangent, so the human
# clears the post instead of skimming round it (PR 13 playtest: a tangle).
const FLING_OUT := deg_to_rad(35.0)
const TURN_BUDGET_MIN := 0.6  # turns
const TURN_BUDGET_MAX := 2.5  # turns
const TURN_BUDGET_SCALE := 1.4
const WHIRL_TIMEOUT := 3.5  # s
const FREE_SLIP_TIME := 1.2  # s, a slower fling needs longer to slide the coil off
const FLING_DAMP := 3.5  # 1/s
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
## Set for one tick when a fling slams into a solid at >= HARD_FALL_SPEED.
var hard_hit := false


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
	hard_hit = false


## True while the dog pulls against the leash herself: moving away from
## where the rope leaves her collar. A human walking off with a coiled
## leash is not a whirl, and neither is a planted dog: she holds, the
## human pulls.
static func dog_strains(dog: DogSim, intent: InputFrame, rope: RopeSim) -> bool:
	if dog.planted:
		return false
	if intent.move.length() < STRAIN_INPUT or rope.points.size() < 2:
		return false
	var collar := rope.points[0]
	var pull := Vector2.ZERO
	for k in range(1, rope.points.size()):
		var d := rope.points[k] - collar
		pull = Vector2(d.x, d.z)
		if pull.length() >= STRAIN_REACH:
			break
	if pull.length_squared() < 1e-6:
		return false
	return intent.move.normalized().dot(-pull.normalized()) >= STRAIN_DOT


func step(
	human: HumanSim,
	rope: RopeSim,
	tug: TugSim,
	strain: bool,
	obs: RopeObstacles,
	grid: SolidGrid,
	dt: float
) -> void:
	hard_hit = false
	match state:
		State.IDLE:
			_step_idle(human, rope, tug, strain, obs, dt)
		State.WHIRLING:
			_step_whirling(human, rope, grid, dt)
		State.FLUNG:
			_step_flung(human, grid, dt)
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
	human: HumanSim, rope: RopeSim, tug: TugSim, strain: bool, obs: RopeObstacles, dt: float
) -> void:
	var turns := maxf(absf(rope.nearest_pole_coil) / TAU, absf(rope.static_winding))
	var ready := (
		rope.nearest_pole >= 0
		and rope.nearest_pole < obs.size()
		and obs.is_pole(rope.nearest_pole)
		and turns >= ARM_TURNS
		and tug.tension >= (ARM_TENSION if arm_timer <= 0.0 else ARM_TENSION_HOLD)
		and strain
	)
	if not ready:
		arm_timer = maxf(0.0, arm_timer - dt)
		return
	arm_timer += dt
	if arm_timer < ARM_TIME:
		return
	pole_id = rope.nearest_pole
	pole_center = obs.center[pole_id]
	orbit_r = maxf(ORBIT_RADIUS, obs.radius[pole_id] + HumanSim.RADIUS + ORBIT_PAD)
	angle = SimMath.atan2(human.position.z - pole_center.y, human.position.x - pole_center.x)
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
	var along := Vector2(-SimMath.sin(angle), SimMath.cos(angle)) * spin_dir
	human.facing = Vector3(along.x, 0.0, along.y)
	state = State.WHIRLING
	rope.whirl = true
	human.paused = true
	human.velocity = Vector3.ZERO
	# A whirl can start mid-yank: the yank eases rope.rest in and keeps the
	# full reel in base_rest, so the reel comes back before the tug forgets.
	rope.rest = tug.base_rest
	tug.reset(tug.base_rest)


func _step_whirling(human: HumanSim, rope: RopeSim, grid: SolidGrid, dt: float) -> void:
	rope.whirl = true
	human.paused = true
	omega = minf(OMEGA_MAX, omega + OMEGA_ACCEL * dt)
	var d_ang := omega * dt
	angle += spin_dir * d_ang
	turns_done += d_ang / TAU
	timer += dt
	var target := Vector3(
		pole_center.x + SimMath.cos(angle) * orbit_r,
		human.position.y,
		pole_center.y + SimMath.sin(angle) * orbit_r
	)
	human.position = human.position.move_toward(target, ORBIT_PULL_SPEED * dt)
	# Facing runs along the orbit (CapsuleView leans the human out of it);
	# the hand follows the leash, not the facing (HumanSim.follow_leash).
	var along := Vector2(-SimMath.sin(angle), SimMath.cos(angle)) * spin_dir
	human.facing = Vector3(along.x, 0.0, along.y)
	human.collide(grid)
	if turns_done >= turn_budget or timer >= WHIRL_TIMEOUT:
		var frac := clampf((omega - OMEGA_START) / (OMEGA_MAX - OMEGA_START), 0.0, 1.0)
		var tangent := Vector2(-SimMath.sin(angle), SimMath.cos(angle)) * spin_dir
		var out := Vector2(SimMath.cos(angle), SimMath.sin(angle))
		var heading := (
			(tangent * SimMath.cos(FLING_OUT) + out * SimMath.sin(FLING_OUT)).normalized()
		)
		fling_vel = Vector3(heading.x, 0.0, heading.y) * lerpf(FLING_MIN, FLING_MAX, frac)
		human.facing = Vector3(heading.x, 0.0, heading.y)
		rope.whirl = false
		rope.free_slip = FREE_SLIP_TIME
		state = State.FLUNG
		timer = 0.0


func _step_flung(human: HumanSim, grid: SolidGrid, dt: float) -> void:
	human.paused = true
	var want := human.position + fling_vel * dt
	human.position = want
	human.collide(grid)
	var push := Vector2(human.position.x - want.x, human.position.z - want.z)
	if push.length_squared() > 1e-6:
		var n := push.normalized()
		var v := Vector2(fling_vel.x, fling_vel.z)
		var into := v.dot(n)
		# The post they were whirled round is no wall to slam into: the leash
		# can drag a flung human back round it, against the fling, and that
		# broke the phone on open paving (backlog T13, the mission bots).
		# Their own post pushes them out from its center, close in; a solid
		# beside it pushes some other way and still breaks the phone.
		var off := Vector2(human.position.x - pole_center.x, human.position.z - pole_center.y)
		var own_pole := off.length() <= orbit_r and n.dot(off.normalized()) > OWN_POLE_DOT
		if into < -HumanAutopilot.HARD_FALL_SPEED and not own_pole:
			hard_hit = true
			fling_vel = Vector3.ZERO
			human.paused = false
			state = State.COOLDOWN
			timer = 0.0
			return
		if into < 0.0:
			v -= n * into
		v *= 0.5
		fling_vel = Vector3(v.x, 0.0, v.y)
	if fling_vel.length_squared() > 1e-6:
		human.facing = fling_vel.normalized()
	fling_vel *= SimMath.exp(-FLING_DAMP * dt)
	timer += dt
	if fling_vel.length() < FLING_STOP_SPEED or timer >= FLING_MAX_TIME:
		fling_vel = Vector3.ZERO
		human.paused = false
		state = State.COOLDOWN
		timer = 0.0
