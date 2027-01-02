class_name HumanAutopilot
extends RefCounted
## Your human's telegraphed autopilot (docs/specs/human-autopilot.md, backlog 26):
## PoLR 1's autopilot events telegraphed 0.8 s ahead, walking into a lamppost
## unless steered, and hard falls that break the phone. One per human.

enum State { WALK, STOP, TURN, SELFIE, DASH, SIGNAL, CALL, STUMBLE, FALLEN }

const TELEGRAPH_TIME := 0.8  # s, PoLR 1 human.gd
const EVENT_FIRST := 4.0  # s, PoLR 1 event_timer
const EVENT_MIN := 3.5  # s, PoLR 1 _events
const EVENT_MAX := 6.5  # s
const STOP_MIN := 1.5  # s, PoLR 1 HState.STOPPED
const STOP_MAX := 2.8  # s
const TURN_TIME := 1.8  # s, PoLR 1 HState.DRIFT
const TURN_SPEED := 1.06  # m/s, PoLR 1 72 px/s at 68 px = 1 m
const TURN_ANGLE := deg_to_rad(35.0)
const POLE_LURE_RANGE := 5.0  # m ahead to drift toward a pole
const SELFIE_TIME := 2.2  # s, PoLR 1 HState.SELFIE
const SELFIE_SPEED := 0.32  # m/s, PoLR 1 22 px/s
const DASH_TIME := 1.2  # s, PoLR 1 HState.DASH
const DASH_SPEED := 2.0  # m/s
const SIGNAL_MIN := 2.6  # s, PoLR 1 HState.SIGNAL
const SIGNAL_MAX := 4.2  # s
const SIGNAL_WEAVE := 0.15  # m/s, PoLR 1 10 px/s
const SIGNAL_FREQ := 2.5  # rad/s, PoLR 1 sin(elapsed * 2.5)
const CALL_MIN := 16.0  # s, PoLR 1 HState.CALL (once per walk)
const CALL_MAX := 21.0  # s
const BUMP_MIN_TOP := 0.9  # m, poles tall enough to walk into
const BUMP_WARN_DIST := 1.35  # m, ~1.0 s ahead at walk speed
const BUMP_PAD := 0.08  # m
const BUMP_DOT := 0.5  # head-on threshold
const BUMP_MIN_PUSH := 0.002  # m blocked in one step
const BUMP_KNOCK := 1.2  # m/s stumble knockback
const BUMP_COOLDOWN := 2.5  # s
const STUMBLE_TIME := 0.8  # s, PoLR 1 STUMBLE
const HELD_LURCH := 2.0  # m/s, over their feet when the yank moves nothing
const HAUL_LURCH := 4.0  # the same, after a galloping dog
const STUMBLE_DAMP := 4.5  # 1/s
const DUST_TIME := 1.8  # s, wiping dirt off the phone
const LOOK_TIME := 2.5  # s, eyes up after a bark
const HERO_SAVE_TIME := 3.2  # s, eyes up grinning after a Heroic Save
const BARK_REST := 7.0  # s before another bark is worth looking up for
const SIDESTEP := 1.0  # m/s round a pole they have seen
const SEES := 2.2  # m
const FALL_TIME := 2.0  # s, PoLR 1 FALLEN
const HARD_FALL_SPEED := 1.2  # m/s solid impact (PR 44 playtest: reachable from plaza poles)
const FALLEN_MASS_MULT := 2.0  # PoLR 1 port-audit.md: HUMAN_MASS x2 fallen

var state: State = State.WALK
var pending: State = State.WALK
var telegraph_t := 0.0
var state_t := 0.0
var event_timer := EVENT_FIRST
var call_used := false
var bump_warn := false
var bump_cooldown := 0.0
var bumps := 0
var falls := 0
var hauled := false  # stumbling after a galloping dog, not off a bump
var dusted := false  # stopped for dirt (Digging), not for a text
## Counts down from BARK_REST; the first LOOK_TIME of it their eyes are up.
var heard := 0.0
## Counts down from HERO_SAVE_TIME after a Heroic Save against a pickpocket.
var look_t := 0.0
var heroic_saves := 0
var phone_broken := false
var enabled := true
## Look-up beats and campaign phone-away arc (docs/specs/human-mood.md).
var mood := HumanMoodSim.new()

var _move_dir := Vector3.FORWARD
var _weave_t := 0.0
var _events_fired := 0
var _rng: SimRng


func _init(p_rng: SimRng = null) -> void:
	_rng = p_rng if p_rng != null else SimRng.for_system(1, "human_0")


func reset() -> void:
	state = State.WALK
	pending = State.WALK
	telegraph_t = 0.0
	state_t = 0.0
	event_timer = EVENT_FIRST
	heard = 0.0
	look_t = 0.0
	bump_warn = false
	bump_cooldown = 0.0
	_move_dir = Vector3.FORWARD
	_weave_t = 0.0
	mood.reset()


func reset_all() -> void:
	reset()
	call_used = false
	bumps = 0
	falls = 0
	heroic_saves = 0
	phone_broken = false
	_events_fired = 0
	mood.reset_all()


## Heroic Save: the dog foiled a threat; updates look-up beat, pat/boost, and timer.
func trigger_hero_save(from: Vector3 = Vector3.ZERO) -> void:
	if state == State.FALLEN:
		return
	look_t = HERO_SAVE_TIME
	heroic_saves += 1
	cancel_telegraph()
	bump_warn = false
	if state != State.STUMBLE:
		state = State.WALK
		state_t = 0.0
	mood.trigger_hero_save(from)


func is_fallen() -> bool:
	return state == State.FALLEN


func is_telegraphing() -> bool:
	return telegraph_t > 0.0 and pending != State.WALK


func cancel_telegraph() -> void:
	pending = State.WALK
	telegraph_t = 0.0


## Starts the 0.8 s telegraph for a specific event.
func trigger_event(ev: State, human: HumanSim, obs: RopeObstacles) -> void:
	if ev == State.WALK or ev == State.STUMBLE or ev == State.FALLEN:
		return
	pending = ev
	telegraph_t = TELEGRAPH_TIME
	if ev == State.TURN or ev == State.DASH:
		_pick_off_route_dir(human, obs, ev)


## Enters FALLEN immediately (hard fling impact or hazard hit) and breaks the phone.
func trigger_fall(human: HumanSim) -> void:
	cancel_telegraph()
	bump_warn = false
	state = State.FALLEN
	state_t = FALL_TIME
	falls += 1
	phone_broken = true
	human.velocity = Vector3.ZERO


## They yanked and the dog did not come (DogSim.immovable), or she hit the end
## of the leash at a gallop: they stumble toward her. The phone survives it.
func stumble_to(human: HumanSim, at: Vector3, lurch := HELD_LURCH) -> void:
	var to := Vector3(at.x - human.position.x, 0.0, at.z - human.position.z)
	cancel_telegraph()
	bump_warn = false
	hauled = lurch > HELD_LURCH
	state = State.STUMBLE
	state_t = STUMBLE_TIME
	_move_dir = to.normalized() * lurch if to.length() > 1.0 else Vector3.ZERO


## Dirt in the face (Digging): they stop where they are and wipe the phone,
## and whatever they were about to do on it is forgotten.
func dust(human: HumanSim) -> void:
	if state in [State.FALLEN, State.STUMBLE] or is_dusted():
		return
	if human.stands() or human.route.is_empty():
		return
	cancel_telegraph()
	bump_warn = false
	dusted = true
	state = State.STOP
	state_t = DUST_TIME


func is_dusted() -> bool:
	return dusted and state == State.STOP


## A bark: whatever the phone wanted, they look up from it, and for a while
## they see where they are going. A second bark soon after is only noise.
func look_up() -> void:
	if state == State.FALLEN or state == State.STUMBLE or heard > 0.0:
		return
	heard = BARK_REST
	cancel_telegraph()
	bump_warn = false
	state = State.WALK
	state_t = 0.0


func is_looking() -> bool:
	if look_t > 0.0 and state != State.FALLEN:
		return true
	return heard > BARK_REST - LOOK_TIME and state == State.WALK


## Eyes up, round a pole in their way instead of into it.
func sidestep(human: HumanSim, obs: RopeObstacles, grid: SolidGrid, dt: float) -> void:
	if not is_looking() or human.stands():
		return
	var dir := _walk_dir(human)
	if not pole_ahead(human.position, dir, obs, SEES):
		return
	var flat := Vector2(dir.x, dir.z).normalized()
	var aside := Vector2(-flat.y, flat.x)
	var p := Vector2(human.position.x, human.position.z)
	var near := SEES
	var way := 1.0
	for o in obs.near(p, p + flat * SEES, HumanSim.RADIUS):
		var rel := obs.center[o] - p
		if meets(obs, o, human.position.y) and rel.dot(flat) > 0.0 and rel.length() < near:
			near = rel.length()
			way = -1.0 if rel.dot(aside) > 0.0 else 1.0
	human.position += Vector3(aside.x, 0.0, aside.y) * (way * SIDESTEP * dt)
	human.collide(grid)


## Steps autopilot for one tick. Returns true if autopilot handled the human's
## movement this tick (HumanSim.step should be skipped).
func step(human: HumanSim, obs: RopeObstacles, grid: SolidGrid, busy: bool, dt: float) -> bool:
	bump_cooldown = maxf(0.0, bump_cooldown - dt)
	heard = maxf(0.0, heard - dt)
	look_t = maxf(0.0, look_t - dt)
	if busy:
		cancel_telegraph()
		bump_warn = false
		if state != State.FALLEN:
			state = State.WALK
			state_t = 0.0
		return false
	if state == State.FALLEN or state == State.STUMBLE:
		_step_recover(human, grid, dt)
		return true
	if mood.human_paused():
		cancel_telegraph()
		bump_warn = false
		var look_to := Vector3(
			mood.focus.x - human.position.x, 0.0, mood.focus.z - human.position.z
		)
		if look_to.length_squared() > 1e-4:
			human.facing = look_to.normalized()
		return true
	if human.stands() or human.route.is_empty():
		cancel_telegraph()
		bump_warn = false
		if state != State.WALK:
			state = State.WALK
			state_t = 0.0
		return false
	if state != State.WALK:
		_step_active(human, obs, grid, dt)
		return true
	# In WALK: check impending lamppost ahead, and tick event/telegraph timers.
	bump_warn = pole_ahead(human.position, _walk_dir(human), obs)
	if enabled and not is_looking() and not mood.eyes_off_phone():
		_step_timers(human, obs, dt)
	return false


func _step_recover(human: HumanSim, grid: SolidGrid, dt: float) -> void:
	bump_warn = false
	state_t -= dt
	if state == State.STUMBLE:
		human.position += _move_dir * dt
		human.collide(grid, dt)
		_move_dir *= SimMath.exp(-STUMBLE_DAMP * dt)
	elif (
		human.fall_vel != 0.0
		or grid.has_slopes
		or (
			Collide.floor_near(grid, human.position, human.position.y)
			< human.position.y - Collide.STEP_UP
		)
	):
		human.collide(grid, dt)
	if state_t <= 0.0:
		state = State.WALK
		state_t = 0.0
		_move_dir = Vector3.ZERO


func _step_timers(human: HumanSim, obs: RopeObstacles, dt: float) -> void:
	if is_telegraphing():
		telegraph_t -= dt
		if telegraph_t <= 0.0:
			telegraph_t = 0.0
			_fire_pending(human, obs)
		return
	event_timer -= dt
	if event_timer <= 0.0:
		event_timer = _rng.range_float(EVENT_MIN, EVENT_MAX)
		trigger_event(_roll_event(), human, obs)


## Called right after HumanSim.step (while in WALK) to detect walking head-on
## into a lamppost or pole.
func check_bump(human: HumanSim, before: Vector3, obs: RopeObstacles, dt: float) -> void:
	if state != State.WALK or bump_cooldown > 0.0 or human.stands():
		return
	var dir := _walk_dir(human)
	_check_pole_bonk(human, before, dir, HumanSim.WALK_SPEED, obs, dt)


func write_state(out: StreamPeerBuffer) -> void:
	out.put_u8(state)
	out.put_u8(pending)
	out.put_double(telegraph_t)
	out.put_double(state_t)
	out.put_double(event_timer)
	out.put_u8(1 if call_used else 0)
	out.put_u8(1 if bump_warn else 0)
	out.put_double(bump_cooldown)
	out.put_32(bumps)
	out.put_32(falls)
	out.put_u8(1 if phone_broken else 0)
	out.put_u8(1 if enabled else 0)
	out.put_double(_move_dir.x)
	out.put_double(_move_dir.z)
	if hauled:
		out.put_u8(1)
	if is_dusted():
		out.put_u8(2)
	if heard > 0.0:
		out.put_double(heard)
	if look_t > 0.0 or heroic_saves > 0:
		out.put_double(look_t)
		out.put_32(heroic_saves)
	out.put_double(_weave_t)
	out.put_32(_events_fired)
	out.put_64(_rng.get_state())
	mood.write_state(out)


func _step_active(human: HumanSim, obs: RopeObstacles, grid: SolidGrid, dt: float) -> void:
	state_t -= dt
	match state:
		State.STOP, State.CALL:
			bump_warn = false
			if (
				human.fall_vel != 0.0
				or grid.has_slopes
				or (
					Collide.floor_near(grid, human.position, human.position.y)
					< human.position.y - Collide.STEP_UP
				)
			):
				human.collide(grid, dt)
		State.SELFIE:
			bump_warn = false
			var back := Vector3(-human.facing.x, 0.0, -human.facing.z)
			if back.length_squared() > 1e-6:
				_safe_step(human, grid, back.normalized() * (SELFIE_SPEED * dt), dt)
		State.SIGNAL:
			bump_warn = false
			_weave_t += dt
			var right := Vector3(-human.facing.z, 0.0, human.facing.x)
			if right.length_squared() > 1e-6:
				var sway := SimMath.sin(_weave_t * SIGNAL_FREQ) * SIGNAL_WEAVE
				_safe_step(human, grid, right.normalized() * (sway * dt), dt)
		State.TURN, State.DASH:
			var spd := TURN_SPEED if state == State.TURN else DASH_SPEED
			var dir := _move_dir.normalized() if _move_dir.length_squared() > 1e-6 else human.facing
			bump_warn = pole_ahead(human.position, dir, obs)
			var before := human.position
			human.facing = dir
			if _safe_step(human, grid, dir * (spd * dt), dt):
				if _check_pole_bonk(human, before, dir, spd, obs, dt):
					return
	if state_t <= 0.0:
		state = State.WALK
		state_t = 0.0
		bump_warn = false


static func _safe_step(human: HumanSim, grid: SolidGrid, delta: Vector3, dt: float) -> bool:
	var next_pos := Collide.push_out_near(
		grid, human.position + delta, HumanSim.RADIUS, HumanSim.HEIGHT
	)
	var floor_h := Collide.floor_near(grid, next_pos, human.position.y)
	var moved := floor_h >= human.position.y - Collide.STEP_UP
	if moved:
		human.position += delta
	human.collide(grid, dt)
	return moved


func _roll_event() -> State:
	var roll := _rng.next_float()
	if not call_used and _events_fired >= 2 and roll < 0.08:
		return State.CALL
	if roll < 0.28:
		return State.STOP
	if roll < 0.54:
		return State.TURN
	if roll < 0.72:
		return State.SELFIE
	if roll < 0.86:
		return State.DASH
	return State.SIGNAL


func _fire_pending(human: HumanSim, obs: RopeObstacles) -> void:
	var ev := pending
	pending = State.WALK
	state = ev
	dusted = false
	_weave_t = 0.0
	_events_fired += 1
	match ev:
		State.STOP:
			state_t = _rng.range_float(STOP_MIN, STOP_MAX)
		State.TURN:
			state_t = TURN_TIME
			if _move_dir.length_squared() < 1e-6:
				_pick_off_route_dir(human, obs, ev)
		State.SELFIE:
			state_t = SELFIE_TIME
		State.DASH:
			state_t = DASH_TIME
			if _move_dir.length_squared() < 1e-6:
				_pick_off_route_dir(human, obs, ev)
		State.SIGNAL:
			state_t = _rng.range_float(SIGNAL_MIN, SIGNAL_MAX)
		State.CALL:
			call_used = true
			state_t = _rng.range_float(CALL_MIN, CALL_MAX)


func _pick_off_route_dir(human: HumanSim, obs: RopeObstacles, ev: State) -> void:
	var fwd := _walk_dir(human)
	var flat := Vector2(fwd.x, fwd.z)
	if flat.length_squared() < 1e-6:
		flat = Vector2(1.0, 0.0)
	flat = flat.normalized()
	var side := 1.0 if _rng.next_float() < 0.5 else -1.0
	if ev == State.TURN:
		var lure := _pole_lure_side(human.position, flat, obs)
		if lure != 0.0:
			side = lure
	var ang := TURN_ANGLE * side if ev == State.TURN else _rng.range_float(-0.9, 0.9)
	var turned := SimMath.rotated(flat, ang)
	_move_dir = Vector3(turned.x, 0.0, turned.y).normalized()


## If a tall pole sits within POLE_LURE_RANGE ahead to one side, return +1 or -1
## toward it so TURN naturally drifts toward lampposts unless steered.
static func _pole_lure_side(pos: Vector3, fwd: Vector2, obs: RopeObstacles) -> float:
	var p := Vector2(pos.x, pos.z)
	var right := Vector2(-fwd.y, fwd.x)
	var best_d := POLE_LURE_RANGE
	var best_side := 0.0
	var span := Vector2(POLE_LURE_RANGE, POLE_LURE_RANGE)
	for o in obs.near(p - span, p + span, 0.5):
		if not meets(obs, o, pos.y):
			continue
		var rel := obs.center[o] - p
		var along := rel.dot(fwd)
		if along < 0.8 or along > best_d:
			continue
		var lat := rel.dot(right)
		if absf(lat) > 0.2 and absf(lat) < along * 0.9:
			best_d = along
			best_side = 1.0 if lat > 0.0 else -1.0
	return best_side


static func _walk_dir(human: HumanSim) -> Vector3:
	if not human.arrived and human.next < human.route.size():
		var target := human.heading_for()
		var to := Vector3(target.x - human.position.x, 0.0, target.z - human.position.z)
		if to.length_squared() > 1e-6:
			return to.normalized()
	return human.facing


## Whether obstacle `o` is a pole somebody standing at height `y` walks into:
## tall enough, and not on the floor above them.
static func meets(obs: RopeObstacles, o: int, y: float) -> bool:
	return obs.is_pole(o) and obs.top[o] >= y + BUMP_MIN_TOP and obs.bottom[o] < y + HumanSim.HEIGHT


static func pole_ahead(
	pos: Vector3, dir: Vector3, obs: RopeObstacles, far := BUMP_WARN_DIST
) -> bool:
	var flat := Vector2(dir.x, dir.z)
	if flat.length_squared() < 1e-6:
		return false
	flat = flat.normalized()
	var p := Vector2(pos.x, pos.z)
	var tip := p + flat * far
	for o in obs.near(p.min(tip), p.max(tip), HumanSim.RADIUS + BUMP_PAD):
		if not meets(obs, o, pos.y):
			continue
		var rel := obs.center[o] - p
		var along := rel.dot(flat)
		if along <= 0.0 or along > far:
			continue
		var perp := (rel - flat * along).length()
		if perp <= obs.radius[o] + HumanSim.RADIUS + BUMP_PAD:
			return true
	return false


func _check_pole_bonk(
	human: HumanSim, before: Vector3, dir: Vector3, speed: float, obs: RopeObstacles, dt: float
) -> bool:
	if bump_cooldown > 0.0:
		return false
	var flat := Vector2(dir.x, dir.z)
	if flat.length_squared() < 1e-6:
		return false
	flat = flat.normalized()
	var moved := Vector2(human.position.x - before.x, human.position.z - before.z)
	var wanted := speed * dt
	if wanted - moved.dot(flat) < BUMP_MIN_PUSH:
		return false
	var p := Vector2(human.position.x, human.position.z)
	var pad := HumanSim.RADIUS + 0.05
	for o in obs.near(p - Vector2(pad, pad), p + Vector2(pad, pad), 0.1):
		if not meets(obs, o, human.position.y):
			continue
		var to_pole := obs.center[o] - p
		var dist := to_pole.length()
		if dist < 1e-6 or dist > obs.radius[o] + HumanSim.RADIUS + 0.04:
			continue
		if flat.dot(to_pole / dist) < BUMP_DOT:
			continue
		var away := -to_pole / dist
		cancel_telegraph()
		bump_warn = false
		state = State.STUMBLE
		state_t = STUMBLE_TIME
		hauled = false
		bump_cooldown = BUMP_COOLDOWN
		bumps += 1
		_move_dir = Vector3(away.x, 0.0, away.y) * BUMP_KNOCK
		return true
	return false
