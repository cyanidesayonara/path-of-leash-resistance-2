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
const TURN_BUDGET_MAX := 3.25  # turns (leaves a full 360 deg sweep once Super Whirl charges)
const TURN_BUDGET_SCALE := 1.4
const WHIRL_TIMEOUT := 3.5  # s
const FREE_SLIP_TIME := 1.2  # s, a slower fling needs longer to slide the coil off
const FLING_DAMP := 3.5  # 1/s
const FLING_STOP_SPEED := 0.5  # m/s
const FLING_MAX_TIME := 2.0  # s
const ORBIT_PULL_SPEED := 12.0  # m/s cap on pull into orbit (0.1 m/tick < HumanSim.RADIUS)
# Aimed Super Whirl (Hammer-Throw + Soft Magnetism, docs/specs/whirl.md).
const MIN_RELEASE_TURNS := 0.35  # turns before release-to-launch is enabled
const SUPER_TURNS := 2.2  # orbit turns needed to charge a Super Whirl (~1.6+ lap wrap)
const SUPER_FLING_MAX := 10.5  # m/s peak launch speed of a Super Whirl
const SUPER_FLING_DAMP := 2.2  # 1/s lighter glide damping during a Super Whirl
const SUPER_SPIN_RATE := 26.0  # rad/s Crash-style vertical spin while super_spin
const AIM_MAGNET_DEG := 18.0  # degrees soft-magnetism cone around aim targets
const AIM_MAGNET_RANGE := 7.5  # m max target distance for soft magnetism
const SUPER_HIT_RADIUS := 1.35  # m hit radius against a boss during super_spin
const BOSS_BOUNCE := 0.45  # fraction of velocity bounced back off a boss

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
## True while a charged Super Whirl (Crash-style human tornado) is flying.
var super_spin := false
## Vertical spin angle (rad) for the human tornado while super_spin is active.
var spin_angle := 0.0
## True once this Super Whirl has already damaged a boss (prevents double-hits).
var hit_boss := false
## True while WHIRLING and the current aim arrow is magnetized onto a target.
var aim_snapped := false
## Tracks previous-tick Plant button state so only a fresh tap releases a whirl.
var release_held := false
## Which dog-human pair owns this whirl (used for pest credit).
var pair_id := 0


func is_active() -> bool:
	return state == State.WHIRLING or state == State.FLUNG


func super_charge() -> float:
	if state == State.FLUNG:
		return 1.0 if super_spin else 0.0
	if state != State.WHIRLING:
		return 0.0
	return clampf(turns_done / SUPER_TURNS, 0.0, 1.0)


func is_super_ready() -> bool:
	return state == State.WHIRLING and turns_done >= SUPER_TURNS


## Exact XZ launch direction at the current orbit angle (before magnetism).
func aim_heading() -> Vector2:
	var tangent := Vector2(-SimMath.sin(angle), SimMath.cos(angle)) * spin_dir
	var out := Vector2(SimMath.cos(angle), SimMath.sin(angle))
	return (tangent * SimMath.cos(FLING_OUT) + out * SimMath.sin(FLING_OUT)).normalized()


## Returns the unit heading toward the closest-angled target within AIM_MAGNET_DEG
## and AIM_MAGNET_RANGE, or Vector2.ZERO when no target is inside the cone.
static func aim_snap(raw: Vector2, from: Vector3, targets: Array[Vector3]) -> Vector2:
	if raw.length_squared() < 1e-6 or targets.is_empty():
		return Vector2.ZERO
	var base := raw.normalized()
	var best_dot := SimMath.cos(deg_to_rad(AIM_MAGNET_DEG))
	var best := Vector2.ZERO
	for t in targets:
		if not t.is_finite():
			continue
		var d := Vector2(t.x - from.x, t.z - from.z)
		var dist := d.length()
		if dist < 0.2 or dist > AIM_MAGNET_RANGE:
			continue
		var dir := d / dist
		var dot := base.dot(dir)
		if dot > best_dot:
			best_dot = dot
			best = dir
	return best


## Snaps `raw` onto the closest-angled target within AIM_MAGNET_DEG and AIM_MAGNET_RANGE.
static func snap_heading(raw: Vector2, from: Vector3, targets: Array[Vector3]) -> Vector2:
	var snap := aim_snap(raw, from, targets)
	return snap if snap != Vector2.ZERO else raw


static func targets_of(boss: BossSim, pests: PestSim = null) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if boss != null:
		var t := boss.spin_target()
		if t.is_finite():
			out.append(t)
	if pests != null:
		out.append_array(pests.spin_targets())
	return out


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
	super_spin = false
	spin_angle = 0.0
	hit_boss = false
	aim_snapped = false
	release_held = false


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
	dt: float,
	release := false,
	boss: BossSim = null,
	pests: PestSim = null
) -> void:
	hard_hit = false
	var release_tap := release and not release_held
	release_held = release
	match state:
		State.IDLE:
			_step_idle(human, rope, tug, strain, obs, dt)
		State.WHIRLING:
			_step_whirling(human, rope, grid, release_tap, boss, pests, dt)
		State.FLUNG:
			_step_flung(human, grid, boss, pests, pair_id, dt)
		State.COOLDOWN:
			timer += dt
			if timer >= REARM_TIME:
				state = State.IDLE
				timer = 0.0
				arm_timer = 0.0
				super_spin = false
				spin_angle = 0.0
				hit_boss = false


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
	out.put_double(spin_angle)
	var flags := (
		(1 if super_spin else 0)
		| (2 if hit_boss else 0)
		| (4 if aim_snapped else 0)
		| (8 if release_held else 0)
	)
	out.put_u8(flags)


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
	super_spin = false
	spin_angle = 0.0
	hit_boss = false
	aim_snapped = false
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


func _step_whirling(
	human: HumanSim,
	rope: RopeSim,
	grid: SolidGrid,
	release_tap: bool,
	boss: BossSim,
	pests: PestSim,
	dt: float
) -> void:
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
	var raw_heading := aim_heading()
	var targets := targets_of(boss, pests)
	var snap := aim_snap(raw_heading, human.position, targets)
	aim_snapped = snap != Vector2.ZERO
	var aimed := snap if aim_snapped else raw_heading
	var player_release := turns_done >= MIN_RELEASE_TURNS and release_tap
	if player_release or turns_done >= turn_budget or timer >= WHIRL_TIMEOUT:
		var frac := clampf((omega - OMEGA_START) / (OMEGA_MAX - OMEGA_START), 0.0, 1.0)
		super_spin = turns_done >= SUPER_TURNS
		spin_angle = 0.0
		hit_boss = false
		var top_speed := SUPER_FLING_MAX if super_spin else FLING_MAX
		fling_vel = Vector3(aimed.x, 0.0, aimed.y) * lerpf(FLING_MIN, top_speed, frac)
		human.facing = Vector3(aimed.x, 0.0, aimed.y)
		rope.whirl = false
		rope.free_slip = FREE_SLIP_TIME
		aim_snapped = false
		state = State.FLUNG
		timer = 0.0


func _step_flung(
	human: HumanSim, grid: SolidGrid, boss: BossSim, pests: PestSim, pair: int, dt: float
) -> void:
	human.paused = true
	if super_spin:
		spin_angle += SUPER_SPIN_RATE * spin_dir * dt
	var want := human.position + fling_vel * dt
	human.position = want
	var hit_pest := false
	if super_spin and pests != null:
		var pt := pests.hit_by_spin(human.position, SUPER_HIT_RADIUS, pair)
		if pt.is_finite():
			hit_pest = true
			_bounce_away(human.position, pt)
	human.collide(grid)
	var push := Vector2(human.position.x - want.x, human.position.z - want.z)
	if not hit_pest and push.length_squared() > 1e-6:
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
			super_spin = false
			state = State.COOLDOWN
			timer = 0.0
			return
		if into < 0.0:
			v -= n * into
		v *= 0.5
		fling_vel = Vector3(v.x, 0.0, v.y)
	if super_spin and not hit_boss and boss != null:
		var bt := boss.spin_target()
		if bt.is_finite() and boss.hit_by_spin(human.position, SUPER_HIT_RADIUS):
			hit_boss = true
			_bounce_away(human.position, bt)
	if fling_vel.length_squared() > 1e-6:
		human.facing = fling_vel.normalized()
	var damp := SUPER_FLING_DAMP if super_spin else FLING_DAMP
	fling_vel *= SimMath.exp(-damp * dt)
	timer += dt
	if fling_vel.length() < FLING_STOP_SPEED or timer >= FLING_MAX_TIME:
		fling_vel = Vector3.ZERO
		human.paused = false
		state = State.COOLDOWN
		timer = 0.0


func _bounce_away(from: Vector3, target: Vector3) -> void:
	var d := Vector2(from.x - target.x, from.z - target.z)
	var away := (
		d.normalized()
		if d.length_squared() > 1e-4
		else -Vector2(fling_vel.x, fling_vel.z).normalized()
	)
	var spd := maxf(FLING_MIN, fling_vel.length() * BOSS_BOUNCE)
	fling_vel = Vector3(away.x, 0.0, away.y) * spd
