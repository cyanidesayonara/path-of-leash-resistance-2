class_name TugSim
extends RefCounted
## Tug of war, plant grip, pole shield/pulley, magnetic-owner guard, and the
## leash conversation with eased yank (docs/specs/tug.md). One per pair.

enum Conv { CALM, WAIT, WARN, YANK, GRACE }

const LEASH_K := 32.0  # 1/s^2 on overshoot (length - rest)
const TENSION_CAP := 23.5  # m/s^2 (PoLR 1 1600 px/s^2 at 68 px = 1 m)
const DOG_MASS := 1.0
const DOG_PULL_MULT := 2.0  # dog resists harder when holding move input
const PLANT_GRIP := 14.0  # mass multiplier while holding Plant
const HUMAN_MASS := 4.0
const YANK_HUMAN_MASS := 12.0  # braced mass during YANK
const SHIELD_PER_CONTACT := 0.3
const PULLEY_PER_TURN := 0.4
const PULLEY_MAX_TURNS := 3.0
const DOG_PULL_DAMP := 6.0  # 1/s, damping on leash-induced dog drag
const HUMAN_PULL_DAMP := 12.0  # 1/s
const SLIDE_DAMP := 0.8  # 1/s, on wet soles
const PATIENCE_HARD := 13.2  # m/s^2 (900 px/s^2)
const PATIENCE_DRAIN := 0.14  # 1/s
const PATIENCE_REFILL := 0.18  # 1/s
const WAIT_PATIENCE := 0.95
const WARN_PATIENCE := 0.45
const WAIT_MAX := 4.0  # s
const CORRECT_WARN := 0.8  # s
const YANK_TIME := 0.4  # s
const YANK_SHORTEN := 0.65  # reel multiplier at peak yank
const CORRECT_GRACE := 8.0  # s
const POLE_AVOID_PAD := 0.35  # m beyond pole + human radii
const POLE_INTO_DOT := 0.35
const WAIT_RELEASE_MULT := 0.85  # hysteresis leaving WAIT

var state: Conv = Conv.CALM
var patience := 1.0
var state_timer := 0.0
var tension := 0.0
var base_rest := RopeSim.REST
var dog_mass := DOG_MASS
var human_mass := HUMAN_MASS
var dog_pull_vel := Vector3.ZERO
## How much their soles slide, 0 to 1 (SweeperSim): sliding, nothing but the
## leash stops them and there is nothing to talk about.
var slip := 0.0
## Braced human mass during a scold (HumanMoodSim); 0 when not scolding.
var scold_mass := 0.0
## Slack leash rest multiplier during GOOD_DOG / HERO_SAVE (HumanMoodSim).
var slack_mult := 1.0


func reset(rest := RopeSim.REST) -> void:
	state = Conv.CALM
	patience = 1.0
	state_timer = 0.0
	tension = 0.0
	base_rest = rest
	dog_mass = DOG_MASS
	human_mass = HUMAN_MASS
	dog_pull_vel = Vector3.ZERO
	scold_mass = 0.0
	slack_mult = 1.0


static func pole_shield(contacts: int) -> float:
	return 1.0 / (1.0 + SHIELD_PER_CONTACT * float(maxi(contacts, 0)))


static func pulley_mult(static_winding: float) -> float:
	return 1.0 + PULLEY_PER_TURN * minf(absf(static_winding), PULLEY_MAX_TURNS)


## Magnetic-owner guard: when a pull directs the human straight into a pole
## they are coiled around, rotate the pull tangentially in the unwinding
## direction so they step around the pole instead of sticking to its back.
static func round_pole_dir(
	dir: Vector3, human_pos: Vector3, obs: RopeObstacles, pole_id: int, coil: float
) -> Vector3:
	if pole_id < 0 or pole_id >= obs.size() or not obs.is_pole(pole_id):
		return dir
	var flat_dir := Vector2(dir.x, dir.z)
	if flat_dir.length_squared() < 1e-8:
		return dir
	flat_dir = flat_dir.normalized()
	var c := obs.center[pole_id]
	var to_pole := Vector2(c.x - human_pos.x, c.y - human_pos.z)
	var dist := to_pole.length()
	var reach := obs.radius[pole_id] + HumanSim.RADIUS + POLE_AVOID_PAD
	if dist < 1e-4 or dist > reach:
		return dir
	var pole_n := to_pole / dist
	if flat_dir.dot(pole_n) <= POLE_INTO_DOT:
		return dir
	var tangent := Vector2(-pole_n.y, pole_n.x)
	if absf(coil) < 1e-4:
		if tangent.dot(flat_dir) < 0.0:
			tangent = -tangent
	elif coil < 0.0:
		tangent = -tangent
	return Vector3(tangent.x, 0.0, tangent.y)


func step(
	dog: DogSim,
	human: HumanSim,
	rope: RopeSim,
	intent: InputFrame,
	obs: RopeObstacles,
	grid: SolidGrid,
	dt: float,
	fallen := false
) -> void:
	if state != Conv.YANK and scold_mass <= 0.0:
		base_rest = rope.rest
	var eff_rest := rope.rest * slack_mult
	var over := maxf(0.0, rope.length - eff_rest)
	tension = minf(over * LEASH_K, TENSION_CAP)
	if slip > 0.0:
		_say_nothing(rope)
	elif scold_mass > 0.0:
		if state != Conv.GRACE:
			state = Conv.CALM
			state_timer = 0.0
	else:
		_step_conversation(dog, human, rope, dt)
	if state == Conv.YANK:
		over = maxf(0.0, rope.length - rope.rest)
		tension = minf(over * LEASH_K, TENSION_CAP)
	dog_mass = _mass_of(dog, intent)
	var base_human := HUMAN_MASS * (HumanAutopilot.FALLEN_MASS_MULT if fallen else 1.0)
	if state == Conv.YANK:
		human_mass = YANK_HUMAN_MASS
	elif scold_mass > 0.0:
		human_mass = maxf(base_human, scold_mass)
	else:
		human_mass = base_human
	if tension > 0.0:
		var inv_d := 1.0 / dog_mass
		var inv_h := 1.0 / human_mass
		var dog_share := inv_d / (inv_d + inv_h)
		var human_share := 1.0 - dog_share
		var e := rope.ends()
		var dog_dir := Vector3(e[0].x, 0.0, e[0].z)
		if dog_dir.length_squared() > 1e-8:
			dog_dir = dog_dir.normalized()
		var human_dir := Vector3(e[1].x, 0.0, e[1].z)
		if human_dir.length_squared() > 1e-8:
			human_dir = human_dir.normalized()
		if rope.nearest_pole >= 0:
			human_dir = round_pole_dir(
				human_dir, human.position, obs, rope.nearest_pole, rope.nearest_pole_coil
			)
		if dog.planted:
			dog_pull_vel = Vector3.ZERO
		else:
			dog_pull_vel += dog_dir * (tension * dog_share * dt)
		var pull_h := (
			tension * human_share * pole_shield(rope.contacts) * pulley_mult(rope.static_winding)
		)
		human.velocity += human_dir * (pull_h * dt)
	if dog.planted:
		dog_pull_vel = Vector3.ZERO
	elif tension > 0.0 or dog_pull_vel.length_squared() > 1e-6:
		dog_pull_vel *= SimMath.exp(-DOG_PULL_DAMP * dt)
		dog.position += dog_pull_vel * dt
		dog.collide(grid)
	else:
		dog_pull_vel = Vector3.ZERO
	if tension > 0.0 or human.velocity.length_squared() > 1e-6:
		human.velocity *= SimMath.exp(-lerpf(HUMAN_PULL_DAMP, SLIDE_DAMP, slip) * dt)
		human.position += human.velocity * dt
		human.collide(grid)
	else:
		human.velocity = Vector3.ZERO


## Your human is off the ground in someone else's grip (GullSim): no
## conversation, only how hard each end is to move.
func hang(dog: DogSim, intent: InputFrame) -> void:
	if state == Conv.YANK:
		reset(base_rest)
	state = Conv.CALM
	dog_mass = _mass_of(dog, intent)
	human_mass = HUMAN_MASS
	dog_pull_vel = Vector3.ZERO


## A light dog is light when she stands or plants. Running, she pulls as
## hard as any: at 0.45 of Millie's pull Tito could not close a lap of a pole.
static func _mass_of(dog: DogSim, intent: InputFrame) -> float:
	if dog.planted:
		return dog.heft * DOG_MASS * PLANT_GRIP
	if intent.move.length_squared() > 0.01:
		return DOG_MASS * DOG_PULL_MULT
	return dog.heft * DOG_MASS


func write_state(out: StreamPeerBuffer) -> void:
	out.put_u8(state)
	out.put_double(patience)
	out.put_double(state_timer)
	out.put_double(tension)
	out.put_double(base_rest)
	out.put_double(dog_mass)
	out.put_double(human_mass)
	out.put_double(dog_pull_vel.x)
	out.put_double(dog_pull_vel.z)
	if slip > 0.0:
		out.put_double(slip)
	if scold_mass > 0.0:
		out.put_double(scold_mass)
	if slack_mult != 1.0:
		out.put_double(slack_mult)


func _say_nothing(rope: RopeSim) -> void:
	rope.rest = base_rest
	state = Conv.CALM
	patience = 1.0
	state_timer = 0.0


func _step_conversation(dog: DogSim, human: HumanSim, rope: RopeSim, dt: float) -> void:
	if slack_mult > 1.0:
		if state != Conv.CALM and state != Conv.GRACE:
			if state == Conv.YANK:
				rope.rest = base_rest
			state = Conv.CALM
			state_timer = 0.0
		human.paused = false
		patience = minf(1.0, patience + PATIENCE_REFILL * dt)
		return
	var hard := tension >= PATIENCE_HARD
	match state:
		Conv.CALM:
			human.paused = false
			if hard:
				patience = maxf(0.0, patience - PATIENCE_DRAIN * dt)
				if patience < WAIT_PATIENCE:
					state = Conv.WAIT
					state_timer = 0.0
			else:
				patience = minf(1.0, patience + PATIENCE_REFILL * dt)
		Conv.WAIT:
			human.paused = true
			var holding := dog.planted or tension >= PATIENCE_HARD * WAIT_RELEASE_MULT
			if not holding or rope.stretch <= 1.0:
				state = Conv.CALM
				state_timer = 0.0
				human.paused = false
			else:
				state_timer += dt
				patience = maxf(0.0, patience - PATIENCE_DRAIN * dt)
				if patience <= WARN_PATIENCE or state_timer >= WAIT_MAX:
					state = Conv.WARN
					state_timer = 0.0
		Conv.WARN:
			human.paused = true
			var holding := dog.planted or tension >= PATIENCE_HARD * 0.5
			if not holding or rope.stretch <= 1.0:
				state = Conv.CALM
				state_timer = 0.0
				human.paused = false
			else:
				state_timer += dt
				if state_timer >= CORRECT_WARN:
					state = Conv.YANK
					state_timer = 0.0
		Conv.YANK:
			human.paused = true
			state_timer += dt
			var u := clampf(state_timer / YANK_TIME, 0.0, 1.0)
			rope.rest = base_rest * (1.0 - (1.0 - YANK_SHORTEN) * SimMath.sin(PI * u))
			if state_timer >= YANK_TIME:
				rope.rest = base_rest
				patience = 1.0
				state = Conv.GRACE
				state_timer = 0.0
				human.paused = false
		Conv.GRACE:
			human.paused = false
			patience = 1.0
			state_timer += dt
			if state_timer >= CORRECT_GRACE:
				state = Conv.CALM
				state_timer = 0.0
