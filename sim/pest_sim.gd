class_name PestSim
extends RefCounted
## Street pests (docs/specs/street-pests.md): pickpockets who creep behind a
## distracted human for their phone, and unfriendly dogs who guard corners and
## alleys. Pure deterministic rules on SimMath only.

enum Kind { PICKPOCKET, UNFRIENDLY_DOG }
enum State { IDLE, STALK, WARN, ACT, FLEE, TRIPPED, TIED, KO, COOLDOWN }

const PICK_RADIUS := 0.28  # m
const PICK_TALL := 1.65  # m
const PICK_NOTICE := 6.5  # m, distracted human detection radius
const PICK_TETHER := 11.5  # m from home before giving up
const PICK_STALK_SPEED := 2.05  # m/s creep behind distracted human
const PICK_WARN_DIST := 1.35  # m, enters WARN telegraph
const PICK_WARN_TIME := 0.85  # s before swipe
const PICK_SWIPE_REACH := 2.0  # m max reach when swipe fires
const PICK_ACT_TIME := 0.30  # s swipe beat before fleeing
const PICK_FLEE_SPEED := 3.8  # m/s
const PICK_FLEE_TIME := 3.0  # s
const PICK_SHOVE_SPEED := 3.5  # m/s dog sprint shove during WARN
const PICK_SHOVE_REACH := 0.90  # m dog body reach to shove
const PICK_LURCH := 2.2  # m/s human stumble on swipe
const PICK_BEHIND := 0.70  # m behind target human while creeping

const DOG_RADIUS := 0.32  # m
const DOG_TALL := 0.62  # m
const DOG_TETHER := 6.0  # m guard radius around home
const DOG_NOTICE := 4.8  # m player dog detection radius
const DOG_WARN_TIME := 0.90  # s growl telegraph
const DOG_LOCK_TIME := 0.25  # s final locked lunge line
const DOG_LUNGE_SPEED := 6.4  # m/s
const DOG_LUNGE_DIST := 4.8  # m max lunge distance
const DOG_HIT_REACH := 0.72  # m hit radius on player dog
const DOG_KNOCK := 1.6  # m push back on player dog hit
const DOG_FLEE_SPEED := 4.2  # m/s
const DOG_FLEE_TIME := 2.2  # s
const DOG_WRAP_TURNS := 0.75  # RopeWrap.about turns to tie unfriendly dog
const DOG_WRAP_REACH := 1.25  # m wrap radius around unfriendly dog

const BARK_REACH := Barking.PEST + 0.1  # m, with room for the step both move in
const PEP_BARK_REACH := 8.0  # m Pep bark reach on pests
const TAUT_STRETCH := 0.92  # rope.stretch threshold for taut leash trip
const TAUT_HEIGHT := 0.80  # m max rope height above pest feet
const TAUT_PAD := 0.22  # m extra horizontal touch clearance
const TRIP_TIME := 3.0  # s
const TIE_TIME := 4.0  # s
const KO_TIME := 5.0  # s
const COOLDOWN_TIME := 7.0  # s
const RETURN_SPEED := 2.0  # m/s back toward home
const FLOOR_DIFF := 1.5  # m vertical window to notice or interact
const SPIN_Y_WINDOW := 1.8  # m vertical window for Super Whirl hit
const SPIN_BODY_RADIUS := 0.35  # m extra body radius for Super Whirl hit

var ids: Array[String] = []
var kinds := PackedByteArray()
var homes: Array[Vector3] = []
var pos: Array[Vector3] = []
var facing: Array[Vector3] = []
var state := PackedByteArray()
var timer := PackedFloat64Array()
var target_pair := PackedInt32Array()
var lunge_dir: Array[Vector3] = []
var lunge_run := PackedFloat64Array()
var lunge_hit := PackedByteArray()
var flee_dir: Array[Vector3] = []
var hits := PackedInt32Array()  # phone cracks from pickpocket swipes
var dog_hits := PackedInt32Array()  # unfriendly dog lunges that hit a player dog
var saves := PackedInt32Array()  # Heroic Saves (pickpocket countered in STALK/WARN)
var trips := PackedInt32Array()  # taut leash trips + leash wrap/ties + shoves
var dodges := PackedInt32Array()  # pole dodges (unfriendly dog dazed on solid)
var scares := PackedInt32Array()  # bark scares
var kos := PackedInt32Array()  # Aimed Super Whirl KOs
var cleared_pickpockets := 0
var cleared_dogs := 0
var cleared_kos := 0
var pending_saves := PackedInt32Array()

var _woofs := PackedInt32Array()


func _init(spawns: Array[Dictionary], pairs: int) -> void:
	for s in spawns:
		var sid: String = s["id"]
		var skind: int = s["kind"]
		ids.append(sid)
		kinds.append(skind)
		var at: Vector3 = s["pos"]
		homes.append(at)
		pos.append(at)
		var yaw: float = s.get("yaw", 0.0)
		facing.append(Vector3(SimMath.sin(yaw), 0.0, SimMath.cos(yaw)))
		state.append(State.IDLE)
		timer.append(0.0)
		target_pair.append(-1)
		lunge_dir.append(Vector3.FORWARD)
		lunge_run.append(0.0)
		lunge_hit.append(0)
		flee_dir.append(Vector3.BACK)
	for arr: PackedInt32Array in [hits, dog_hits, saves, trips, dodges, scares, kos, _woofs]:
		arr.resize(pairs)


## Extracts pickpocket and pest_dog anchors from `layout`, sorted by id.
static func spawns_of(layout: Layout) -> Array[Dictionary]:
	var keys: Array[String] = []
	for id: String in layout.anchor_kinds:
		var k := layout.anchor_kinds[id]
		if k == "pickpocket" or k == "pest_dog":
			keys.append(id)
	keys.sort()
	var out: Array[Dictionary] = []
	for id in keys:
		var k := Kind.PICKPOCKET if layout.anchor_kinds[id] == "pickpocket" else Kind.UNFRIENDLY_DOG
		out.append(
			{"id": id, "kind": k, "pos": layout.anchors[id], "yaw": layout.anchor_yaws.get(id, 0.0)}
		)
	return out


func size() -> int:
	return kinds.size()


func is_live(i: int) -> bool:
	return state[i] <= State.ACT


## True when any live pest stands within `reach` of `at`.
func has_live_near(at: Vector3, reach: float) -> bool:
	for i in kinds.size():
		if is_live(i) and absf(pos[i].y - at.y) < FLOOR_DIFF and _flat(pos[i], at) <= reach:
			return true
	return false


## Where the live pests are that a goal with this `what` counts ("" for all).
func spin_targets(what := "") -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in kinds.size():
		if is_live(i) and what != ("dog" if kinds[i] == Kind.PICKPOCKET else "pickpocket"):
			out.append(pos[i])
	return out


## Mission goal tally: "" (any), "pickpocket", "dog", or "ko".
func tally(what := "") -> int:
	match what:
		"pickpocket":
			return cleared_pickpockets
		"dog":
			return cleared_dogs
		"ko":
			return cleared_kos
	return cleared_pickpockets + cleared_dogs


## Remaining lunge line on the ground for unfriendly dog `i` during WARN/ACT.
func lunge_line(i: int) -> Vector3:
	if kinds[i] != Kind.UNFRIENDLY_DOG or (state[i] != State.WARN and state[i] != State.ACT):
		return Vector3.ZERO
	var left := (
		DOG_LUNGE_DIST if state[i] == State.WARN else maxf(DOG_LUNGE_DIST - lunge_run[i], 0.0)
	)
	return lunge_dir[i] * left


## True while unfriendly dog `i` has locked its lunge line (final 0.25 s of WARN).
func is_lunge_locked(i: int) -> bool:
	return kinds[i] == Kind.UNFRIENDLY_DOG and state[i] == State.WARN and timer[i] <= DOG_LOCK_TIME


## Hit by a Super Whirl spinning human (WhirlSim._step_flung). Returns the KO'd
## pest's position so the human bounces cleanly, or Vector3.INF if none hit.
func hit_by_spin(from: Vector3, reach: float = WhirlSim.SUPER_HIT_RADIUS, pair := 0) -> Vector3:
	var best := -1
	var best_d := INF
	for i in kinds.size():
		if not is_live(i) or absf(from.y - pos[i].y) > SPIN_Y_WINDOW:
			continue
		var d := _flat(from, pos[i])
		if d <= reach + SPIN_BODY_RADIUS and d < best_d:
			best_d = d
			best = i
	if best < 0:
		return Vector3.INF
	var was_threat := (
		kinds[best] == Kind.PICKPOCKET and (state[best] == State.STALK or state[best] == State.WARN)
	)
	var tp := target_pair[best]
	_down(best, State.KO, KO_TIME)
	if pair >= 0 and pair < kos.size():
		kos[pair] += 1
	cleared_kos += 1
	if kinds[best] == Kind.PICKPOCKET:
		cleared_pickpockets += 1
	else:
		cleared_dogs += 1
	if was_threat:
		if pair >= 0 and pair < saves.size():
			saves[pair] += 1
		if tp >= 0:
			pending_saves.append(tp)
	return pos[best]


## Flushes any Heroic Saves queued by spin KOs into the human autopilots.
func flush_saves(autopilots: Array[HumanAutopilot]) -> void:
	for tp in pending_saves:
		if tp >= 0 and tp < autopilots.size():
			autopilots[tp].trigger_hero_save()
	pending_saves.clear()


func step(world: SimWorld, dt: float) -> void:
	var barked := _poll_barks(world)
	for i in kinds.size():
		var is_pick := kinds[i] == Kind.PICKPOCKET
		var rad := PICK_RADIUS if is_pick else DOG_RADIUS
		var tall := PICK_TALL if is_pick else DOG_TALL
		match state[i]:
			State.FLEE:
				var spd := PICK_FLEE_SPEED if is_pick else DOG_FLEE_SPEED
				_move_pest(world, i, pos[i] + flee_dir[i] * (spd * dt), spd * dt, rad, tall)
				facing[i] = flee_dir[i]
				timer[i] -= dt
				if timer[i] <= 0.0:
					_down(i, State.COOLDOWN, COOLDOWN_TIME)
			State.TRIPPED, State.TIED, State.KO:
				timer[i] -= dt
				if timer[i] <= 0.0:
					_down(i, State.COOLDOWN, COOLDOWN_TIME)
			State.COOLDOWN:
				_walk_home(world, i, rad, tall, dt)
				timer[i] -= dt
				if timer[i] <= 0.0:
					state[i] = State.IDLE
					timer[i] = 0.0
			_:
				if is_pick:
					_step_pickpocket(world, i, barked, dt)
				else:
					_step_dog(world, i, barked, dt)


func append_bodies(out: Array[Vector4]) -> void:
	for i in kinds.size():
		if state[i] == State.TRIPPED or state[i] == State.TIED or state[i] == State.KO:
			continue
		var tall := PICK_TALL if kinds[i] == Kind.PICKPOCKET else DOG_TALL
		var rad := PICK_RADIUS if kinds[i] == Kind.PICKPOCKET else DOG_RADIUS
		out.append(Vector4(pos[i].x, pos[i].y + tall, pos[i].z, rad))


func for_camera() -> Array[Vector4]:
	var out: Array[Vector4] = []
	for i in kinds.size():
		if state[i] == State.STALK:
			out.append(Vector4(pos[i].x, pos[i].y + 0.8, pos[i].z, 1.2))
		elif state[i] == State.WARN or state[i] == State.ACT:
			out.append(Vector4(pos[i].x, pos[i].y + 0.8, pos[i].z, maxf(timer[i], 0.3)))
	return out


func write_state(out: StreamPeerBuffer) -> void:
	out.put_32(kinds.size())
	for i in kinds.size():
		out.put_u8(kinds[i])
		out.put_u8(state[i])
		out.put_double(timer[i])
		out.put_32(target_pair[i])
		for v: Vector3 in [pos[i], facing[i], lunge_dir[i], flee_dir[i]]:
			out.put_double(v.x)
			out.put_double(v.y)
			out.put_double(v.z)
		out.put_double(lunge_run[i])
		out.put_u8(lunge_hit[i])
	for arr: PackedInt32Array in [hits, dog_hits, saves, trips, dodges, scares, kos, _woofs]:
		for n in arr:
			out.put_32(n)
	for n: int in [cleared_pickpockets, cleared_dogs, cleared_kos]:
		out.put_32(n)


func _step_pickpocket(world: SimWorld, i: int, barked: PackedInt32Array, dt: float) -> void:
	match state[i]:
		State.IDLE:
			_walk_home(world, i, PICK_RADIUS, PICK_TALL, dt)
			var b := _bark_by(world, i, barked)
			if b >= 0:
				_scare_pickpocket(world, i, b, false)
				return
			var p := _notice_human(world, i)
			if p >= 0:
				state[i] = State.STALK
				target_pair[i] = p
				timer[i] = 0.0
		State.STALK:
			if _counter_pickpocket(world, i, barked, false):
				return
			var p := target_pair[i]
			if not _valid_human_target(world, i, p):
				_down(i, State.COOLDOWN, COOLDOWN_TIME)
				return
			var h := world.humans[p]
			var goal := h.position - _unit_flat(h.facing) * PICK_BEHIND
			_move_pest(world, i, goal, PICK_STALK_SPEED * dt, PICK_RADIUS, PICK_TALL)
			_face_toward(i, h.position)
			if _flat(pos[i], h.position) <= PICK_WARN_DIST:
				state[i] = State.WARN
				timer[i] = PICK_WARN_TIME
		State.WARN:
			if _counter_pickpocket(world, i, barked, true):
				return
			var p := target_pair[i]
			if p < 0 or p >= world.humans.size() or world.autopilots[p].is_looking():
				var at := world.humans[p].position if p >= 0 and p < world.humans.size() else pos[i]
				_flee_from(i, at, PICK_FLEE_TIME)
				return
			var h := world.humans[p]
			_face_toward(i, h.position)
			if _flat(pos[i], h.position) > PICK_WARN_DIST * 0.85:
				_move_pest(
					world, i, h.position, PICK_STALK_SPEED * 0.45 * dt, PICK_RADIUS, PICK_TALL
				)
			timer[i] -= dt
			if timer[i] <= 0.0:
				if _flat(pos[i], h.position) <= PICK_SWIPE_REACH:
					hits[p] += 1
					var away := _unit_flat(h.position - pos[i])
					world.autopilots[p].stumble_to(h, h.position + away * PICK_LURCH, PICK_LURCH)
					state[i] = State.ACT
					timer[i] = PICK_ACT_TIME
				else:
					_flee_from(i, h.position, PICK_FLEE_TIME)
		State.ACT:
			timer[i] -= dt
			if timer[i] <= 0.0:
				var p := target_pair[i]
				var at := world.humans[p].position if p >= 0 and p < world.humans.size() else pos[i]
				_flee_from(i, at, PICK_FLEE_TIME)


func _counter_pickpocket(
	world: SimWorld, i: int, barked: PackedInt32Array, allow_shove: bool
) -> bool:
	var b := _bark_by(world, i, barked)
	if b >= 0:
		_scare_pickpocket(world, i, b, true)
		return true
	var r := _taut_leash_hit(world, i, PICK_RADIUS)
	if r >= 0:
		trips[r] += 1
		cleared_pickpockets += 1
		_hero_save(world, i, r)
		_down(i, State.TRIPPED, TRIP_TIME)
		return true
	if allow_shove:
		for d in world.dogs.size():
			var dog := world.dogs[d]
			var spd := Vector2(dog.velocity.x, dog.velocity.z).length()
			if spd >= PICK_SHOVE_SPEED and _flat(dog.position, pos[i]) <= PICK_SHOVE_REACH:
				trips[d] += 1
				cleared_pickpockets += 1
				_hero_save(world, i, d)
				_down(i, State.TRIPPED, TRIP_TIME)
				return true
	return false


func _scare_pickpocket(world: SimWorld, i: int, dog_i: int, heroic: bool) -> void:
	scares[dog_i] += 1
	cleared_pickpockets += 1
	if heroic:
		_hero_save(world, i, dog_i)
	_flee_from(i, world.dogs[dog_i].position, PICK_FLEE_TIME)


func _hero_save(world: SimWorld, i: int, saver: int) -> void:
	if saver >= 0 and saver < saves.size():
		saves[saver] += 1
	var tp := target_pair[i]
	if tp >= 0 and tp < world.autopilots.size():
		world.autopilots[tp].trigger_hero_save()


func _step_dog(world: SimWorld, i: int, barked: PackedInt32Array, dt: float) -> void:
	match state[i]:
		State.IDLE:
			_walk_home(world, i, DOG_RADIUS, DOG_TALL, dt)
			if _counter_dog(world, i, barked):
				return
			var d := _notice_dog(world, i)
			if d >= 0:
				state[i] = State.WARN
				target_pair[i] = d
				timer[i] = DOG_WARN_TIME
				_aim_lunge(i, world.dogs[d].position)
		State.WARN:
			if _counter_dog(world, i, barked):
				return
			var d := target_pair[i]
			if d >= 0 and d < world.dogs.size() and timer[i] > DOG_LOCK_TIME:
				_aim_lunge(i, world.dogs[d].position)
			timer[i] -= dt
			if timer[i] <= 0.0:
				state[i] = State.ACT
				lunge_run[i] = 0.0
				lunge_hit[i] = 0
		State.ACT:
			_step_dog_lunge(world, i, dt)


func _counter_dog(world: SimWorld, i: int, barked: PackedInt32Array) -> bool:
	var b := _bark_by(world, i, barked)
	if b >= 0:
		scares[b] += 1
		cleared_dogs += 1
		_flee_from(i, world.dogs[b].position, DOG_FLEE_TIME)
		return true
	var w := _wrapped_or_tripped_dog(world, i)
	if w >= 0:
		trips[w] += 1
		cleared_dogs += 1
		_down(i, State.TIED, TIE_TIME)
		return true
	return false


func _step_dog_lunge(world: SimWorld, i: int, dt: float) -> void:
	var step_dist := DOG_LUNGE_SPEED * dt
	var want := pos[i] + lunge_dir[i] * step_dist
	var fixed := Collide.push_out_near(world.solid_grid, want, DOG_RADIUS, DOG_TALL)
	fixed.y = Collide.floor_near(world.solid_grid, fixed, pos[i].y)
	pos[i] = fixed
	facing[i] = lunge_dir[i]
	lunge_run[i] += step_dist
	var w := _wrapped_or_tripped_dog(world, i)
	if w >= 0:
		trips[w] += 1
		cleared_dogs += 1
		_down(i, State.TIED, TIE_TIME)
		return
	if _flat(fixed, want) > step_dist * 0.45:
		var tp := target_pair[i]
		if tp >= 0 and tp < dodges.size():
			dodges[tp] += 1
		cleared_dogs += 1
		_down(i, State.TRIPPED, TRIP_TIME)
		return
	for d in world.dogs.size():
		if lunge_hit[i] == 0 and _flat(world.dogs[d].position, pos[i]) < DOG_HIT_REACH:
			lunge_hit[i] = 1
			dog_hits[d] += 1
			var dog := world.dogs[d]
			dog.position += lunge_dir[i] * DOG_KNOCK
			dog.velocity = Vector3.ZERO
			dog.collide(world.solid_grid)
	if lunge_run[i] >= DOG_LUNGE_DIST:
		_down(i, State.COOLDOWN, COOLDOWN_TIME)


func _wrapped_or_tripped_dog(world: SimWorld, i: int) -> int:
	var c := Vector2(pos[i].x, pos[i].z)
	for r in world.ropes.size():
		var turns := RopeWrap.about(world.ropes[r].points, c, DOG_WRAP_REACH, pos[i].y - 0.1)
		if absf(turns) >= DOG_WRAP_TURNS:
			return r
	return _taut_leash_hit(world, i, DOG_RADIUS)


func _taut_leash_hit(world: SimWorld, i: int, radius: float) -> int:
	var p2 := Vector2(pos[i].x, pos[i].z)
	var hit_r := radius + TAUT_PAD
	for r in world.ropes.size():
		var rope := world.ropes[r]
		if rope.stretch < TAUT_STRETCH:
			continue
		var pts := rope.points
		for k in pts.size():
			if pts[k].y - pos[i].y >= TAUT_HEIGHT:
				continue
			if Vector2(pts[k].x, pts[k].z).distance_to(p2) <= hit_r:
				return r
			if k + 1 < pts.size() and pts[k + 1].y - pos[i].y < TAUT_HEIGHT:
				var a := Vector2(pts[k].x, pts[k].z)
				var b := Vector2(pts[k + 1].x, pts[k + 1].z)
				if Geometry2D.get_closest_point_to_segment(p2, a, b).distance_to(p2) <= hit_r:
					return r
	return -1


func _notice_human(world: SimWorld, i: int) -> int:
	var best := -1
	var best_d := PICK_NOTICE
	for p in world.humans.size():
		if _valid_human_target(world, i, p):
			var d := _flat(world.humans[p].position, pos[i])
			if d < best_d:
				best_d = d
				best = p
	return best


func _valid_human_target(world: SimWorld, i: int, p: int) -> bool:
	if p < 0 or p >= world.humans.size():
		return false
	var h := world.humans[p]
	if absf(h.position.y - pos[i].y) >= FLOOR_DIFF or _flat(h.position, homes[i]) > PICK_TETHER:
		return false
	if (
		p < world.autopilots.size()
		and (world.autopilots[p].is_looking() or world.autopilots[p].is_fallen())
	):
		return false
	if p < world.whirls.size() and world.whirls[p].is_active():
		return false
	return _flat(h.position, pos[i]) <= PICK_NOTICE + 2.5


func _notice_dog(world: SimWorld, i: int) -> int:
	var best := -1
	var best_d := DOG_NOTICE
	for d in world.dogs.size():
		var at := world.dogs[d].position
		if absf(at.y - pos[i].y) >= FLOOR_DIFF or _flat(at, homes[i]) > DOG_TETHER:
			continue
		var dist := _flat(at, pos[i])
		if dist < best_d:
			best_d = dist
			best = d
	return best


func _aim_lunge(i: int, target: Vector3) -> void:
	lunge_dir[i] = _unit_flat(target - pos[i])
	facing[i] = lunge_dir[i]


func _down(i: int, st: State, dur: float) -> void:
	state[i] = st
	timer[i] = dur
	target_pair[i] = -1


func _flee_from(i: int, from: Vector3, dur: float) -> void:
	var away := Vector3(pos[i].x - from.x, 0.0, pos[i].z - from.z)
	flee_dir[i] = away.normalized() if away.length_squared() > 1e-4 else -facing[i]
	facing[i] = flee_dir[i]
	_down(i, State.FLEE, dur)


func _walk_home(world: SimWorld, i: int, radius: float, tall: float, dt: float) -> void:
	if _flat(pos[i], homes[i]) > 0.15:
		_face_toward(i, homes[i])
		_move_pest(world, i, homes[i], RETURN_SPEED * dt, radius, tall)


func _move_pest(
	world: SimWorld, i: int, goal: Vector3, step_dist: float, radius: float, tall: float
) -> void:
	var next := pos[i].move_toward(Vector3(goal.x, pos[i].y, goal.z), step_dist)
	next = Collide.push_out_near(world.solid_grid, next, radius, tall)
	next.y = Collide.floor_near(world.solid_grid, next, pos[i].y)
	pos[i] = next


func _face_toward(i: int, at: Vector3) -> void:
	var d := Vector3(at.x - pos[i].x, 0.0, at.z - pos[i].z)
	if d.length_squared() > 1e-6:
		facing[i] = d.normalized()


func _poll_barks(world: SimWorld) -> PackedInt32Array:
	var fresh := PackedInt32Array()
	for d in world.dogs.size():
		var w := world.dogs[d].woofs
		if d < _woofs.size() and w != _woofs[d]:
			fresh.append(d)
			_woofs[d] = w
	return fresh


func _bark_by(world: SimWorld, i: int, barked: PackedInt32Array) -> int:
	for d in barked:
		var dog := world.dogs[d]
		var reach := PEP_BARK_REACH if dog.barks else BARK_REACH
		if absf(dog.position.y - pos[i].y) < FLOOR_DIFF and _flat(dog.position, pos[i]) <= reach:
			return d
	return -1


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _unit_flat(v: Vector3) -> Vector3:
	var f := Vector3(v.x, 0.0, v.z)
	return f.normalized() if f.length_squared() > 1e-6 else Vector3.FORWARD
