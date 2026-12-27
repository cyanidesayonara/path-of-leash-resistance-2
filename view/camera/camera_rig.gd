class_name CameraRig
extends RefCounted
## Pure camera logic (docs/specs/camera.md): modes by situation (follow,
## street, over the shoulder, side-on; surveillance is SurveillanceRig's),
## weighted framing with look-ahead and hazard pull, pole/whirl/fling
## modes, occlusion order, and co-op split state.
## No Node3D dependencies so all six scenario tests run headless.

enum Mode { FOLLOW, SHOULDER, STREET, SIDE, SURVEILLANCE }

const FOV_DEG := 58.0
const DOG_WEIGHT := 1.0
const HUMAN_WEIGHT := 0.7
const ROPE_MID_WEIGHT := 0.5
const POLE_WEIGHT := 1.5
const HAZARD_WEIGHT := 0.3
const HAZARD_RANGE := 18.0  # m
const HAZARD_TTC := 2.5  # s
const LOOKAHEAD_TIME := 0.35  # s
const LOOKAHEAD_CAP := 2.0  # m
const LOOKAHEAD_HALF_LIFE := 0.2  # s
const DEAD_ZONE := 0.6  # m
const PIVOT_HALF_LIFE := 0.18  # s
const SPRINT_HALF_LIFE := 0.12  # s
const FOLLOW_PITCH_MIN := 24.0  # deg
const FOLLOW_PITCH_MAX := 46.0  # deg
const FOLLOW_DIST_MIN := 7.2  # m
const FOLLOW_DIST_MAX := 13.0  # m
const STREET_PITCH_MIN := 55.0  # deg
const STREET_PITCH_MAX := 65.0  # deg
const STREET_DIST_MIN := 10.5  # m
const STREET_DIST_MAX := 16.0  # m
const SHOULDER_PITCH_MIN := 18.0  # deg
const SHOULDER_PITCH_MAX := 26.0  # deg
const SHOULDER_DIST_MIN := 5.5  # m
const SHOULDER_DIST_MAX := 7.8  # m
const SIDE_PITCH := 12.0  # deg
const SIDE_DIST_MIN := 9.0  # m
const SIDE_DIST_MAX := 13.5  # m
const POLE_PITCH := 62.0  # deg
const POLE_BLEND_TIME := 0.4  # s
const POLE_WRAP_MIN := 0.5  # turns
const FLING_DECAY_TIME := 1.5  # s
const AUTO_YAW_MIN_SPEED := 1.5  # m/s
const AUTO_YAW_CUTOFF_DEG := 75.0
const AUTO_YAW_MAX_DEG := 60.0  # deg/s
const AUTO_YAW_DEFAULT := 0.6
const YAW_SMOOTH_RATE := 6.0  # 1/s
const YAW_JERK_MAX := 24.0  # rad/s^3 (~1375 deg/s^3, under 2000 deg/s^3 spec cap)
const MANUAL_LOCK_TIME := 2.0  # s
const ARM_EASE_OUT_HALF_LIFE := 0.4  # s
const SPLIT_DIST := 22.0  # m
const SPLIT_HYST := 1.5  # m each side (3 m band)
const SPLIT_MIN_DWELL := 2.0  # s
const FRAME_PAD := 1.5  # m
## The arm goes over a solid whose top is this far below the camera's end
## (spec Occlusion, step 2); only one it cannot clear pushes it in (step 4).
const ARM_OVER_PAD := 0.4  # m: SpringArm3D sphere 0.3 plus margin 0.1
## The shared street camera keeps every dog this far inside the frame (NDC).
const COOP_FIT_NDC := 0.85
const COOP_FIT_STEP := 1.1  # distance factor per try
const COOP_FIT_TRIES := 12
## The aspect the co-op fit assumes; the narrowest the game runs at.
const COOP_FIT_ASPECT := 16.0 / 9.0

var mode: Mode = Mode.FOLLOW
var auto_center := AUTO_YAW_DEFAULT
var pivot := Vector3.ZERO
var position := Vector3.ZERO
var yaw := 0.0  # rad, 0 looks north (-z)
var pitch_deg := FOLLOW_PITCH_MIN
var distance := FOLLOW_DIST_MIN
var target_distance := FOLLOW_DIST_MIN
var arm_distance := FOLLOW_DIST_MIN
var fov_deg := FOV_DEG
var split := false
## The player's own zoom, turn and tilt (CameraHand).
var hand := CameraHand.new()

var _lookahead := Vector3.ZERO
var _yaw_vel := 0.0
var _yaw_acc := 0.0
var _manual_timer := 0.0
var _pole_blend := 0.0
var _last_pole := Vector3.ZERO
## Per pair: the flung human's extra framing weight, decaying after the fling.
var _fling_weights := PackedFloat32Array()
var _split_dwell := SPLIT_MIN_DWELL
## Last frame's target distance: the arm follows its growth at once and eases
## out only what an obstacle took (ARM_EASE_OUT_HALF_LIFE).
var _last_target := FOLLOW_DIST_MIN


static func parse_mode(text: String) -> Mode:
	match text.to_lower().strip_edges():
		"street":
			return Mode.STREET
		"shoulder", "ots", "over_the_shoulder":
			return Mode.SHOULDER
		"side", "side_on", "side-on":
			return Mode.SIDE
		"surveillance", "cctv":
			return Mode.SURVEILLANCE
		_:
			return Mode.FOLLOW


static func mode_name(m: Mode) -> String:
	match m:
		Mode.STREET:
			return "street"
		Mode.SHOULDER:
			return "shoulder"
		Mode.SIDE:
			return "side"
		Mode.SURVEILLANCE:
			return "surveillance"
		_:
			return "follow"


static func next_mode(m: Mode) -> Mode:
	return ((int(m) + 1) % Mode.size()) as Mode


func set_mode(m: Mode) -> void:
	mode = m
	if mode == Mode.SIDE:
		yaw = 0.0
		_yaw_vel = 0.0
		_yaw_acc = 0.0
	elif mode == Mode.STREET:
		_yaw_vel = 0.0
		_yaw_acc = 0.0


func snap_single(dog: Vector3, human: Vector3, rope_mid: Vector3) -> void:
	var wsum := DOG_WEIGHT + HUMAN_WEIGHT + ROPE_MID_WEIGHT
	pivot = (dog * DOG_WEIGHT + human * HUMAN_WEIGHT + rope_mid * ROPE_MID_WEIGHT) / wsum
	var rad := _group_radius(pivot, [dog, human, rope_mid])
	var t := _zoom_t(rad)
	pitch_deg = _mode_pitch(t)
	distance = _mode_dist(t)
	target_distance = distance
	arm_distance = distance
	_lookahead = Vector3.ZERO
	_yaw_vel = 0.0
	_yaw_acc = 0.0
	_update_position()


func snap_world(world: SimWorld) -> void:
	if world.dogs.is_empty():
		return
	_fling_weights.clear()
	var g := _world_group(world, [] as Array[Vector4])
	pivot = g["center"]
	var rad: float = g["radius"]
	var t := _zoom_t(rad)
	pitch_deg = _mode_pitch(t) if mode == Mode.SIDE else hand.pitch(_mode_pitch(t))
	target_distance = _mode_dist(t) * (1.0 if mode == Mode.SIDE else hand.zoom)
	if world.dogs.size() > 1 and mode == Mode.STREET:
		target_distance = _fit_dogs(
			world, maxf(target_distance, _needed_dist(rad)), pitch_deg, COOP_FIT_NDC
		)
	arm_distance = target_distance
	_lookahead = Vector3.ZERO
	_yaw_vel = 0.0
	_yaw_acc = 0.0
	_pole_blend = 0.0
	_fling_weights.clear()
	_last_target = target_distance
	_resolve_arm(world.solids, 10.0)
	distance = arm_distance
	_update_position()


## Advances the camera one render frame against the sim world.
## `hazards` entries are Vector4(x, y, z, ttc_seconds).
func step_world(world: SimWorld, dt: float, hazards: Array[Vector4] = []) -> void:
	if world.dogs.is_empty() or dt <= 0.0:
		return
	_manual_timer = maxf(0.0, _manual_timer - dt)
	_take_hand()
	_update_split(world, dt)
	var pole_info := _detect_pole_mode(world)
	var in_pole: bool = pole_info["active"]
	var whirling: bool = pole_info["whirling"]
	var blend_step := dt / POLE_BLEND_TIME
	_pole_blend = clampf(_pole_blend + (blend_step if in_pole else -blend_step), 0.0, 1.0)
	_step_fling_weights(world, dt)
	# Every pair alike (ARCHITECTURE rule 3): the mean of the dogs' velocities.
	var vel := Vector3.ZERO
	var sprinting := false
	for d in world.dogs:
		vel += d.velocity
		sprinting = sprinting or d.velocity.length() > DogSim.SPEED * 1.1
	vel /= maxf(1.0, float(world.dogs.size()))
	var raw_la := Vector3(vel.x, 0.0, vel.z) * LOOKAHEAD_TIME
	if raw_la.length() > LOOKAHEAD_CAP:
		raw_la = raw_la.normalized() * LOOKAHEAD_CAP
	_lookahead = _lookahead.lerp(raw_la, _hl(LOOKAHEAD_HALF_LIFE, dt))
	var g := _world_group(world, hazards)
	var want_pivot: Vector3 = g["center"] + _lookahead * (1.0 - _pole_blend)
	var want_radius: float = g["radius"]
	var base_w: float = g["wsum"]
	if in_pole:
		_last_pole = pole_info["pole"]
	if _pole_blend > 0.0:
		want_pivot = want_pivot.lerp(
			(want_pivot * base_w + _last_pole * POLE_WEIGHT) / (base_w + POLE_WEIGHT), _pole_blend
		)
		var reel: float = pole_info["reel"]
		want_radius = lerpf(want_radius, maxf(want_radius, reel + FRAME_PAD), _pole_blend)
	# Dead zone on XZ; smooth ground height vertically.
	var diff_xz := Vector2(want_pivot.x - pivot.x, want_pivot.z - pivot.z)
	var move_target := Vector3(pivot.x, want_pivot.y, pivot.z)
	if diff_xz.length() > DEAD_ZONE:
		var excess := diff_xz - diff_xz.normalized() * DEAD_ZONE
		move_target.x = pivot.x + excess.x
		move_target.z = pivot.z + excess.y
	var hl := SPRINT_HALF_LIFE if sprinting else PIVOT_HALF_LIFE
	pivot = pivot.lerp(move_target, _hl(hl, dt))
	_step_yaw(world, dt, in_pole or whirling)
	var t := _zoom_t(want_radius)
	var base_pitch := _mode_pitch(t)
	var want_pitch := lerpf(base_pitch, POLE_PITCH, _pole_blend)
	if mode != Mode.SIDE:
		want_pitch = hand.pitch(want_pitch)
	var want_dist := _mode_dist(t) * (1.0 if mode == Mode.SIDE else hand.zoom)
	var coop := world.dogs.size() > 1 and mode == Mode.STREET
	if coop:
		want_dist = _fit_dogs(
			world, maxf(want_dist, _needed_dist(want_radius)), want_pitch, COOP_FIT_NDC
		)
	var k := _hl(PIVOT_HALF_LIFE, dt)
	pitch_deg = lerpf(pitch_deg, want_pitch, k)
	target_distance = lerpf(target_distance, want_dist, k)
	if coop:
		# The smoothed zoom may trail, but never so far that a dog leaves.
		target_distance = _fit_dogs(world, target_distance, pitch_deg, 1.0)
	_resolve_arm(world.solids, dt)
	distance = arm_distance
	_update_position()


## Seven visibility sample points (docs/specs/camera.md, Occlusion):
## dog head & body, human head & torso, and 3 points along the rope.
static func sample_points(dog: DogSim, human: HumanSim, rope: RopeSim) -> Array[Vector3]:
	var pts: Array[Vector3] = [
		dog.position + Vector3(0.0, 0.45, 0.0),
		dog.position + Vector3(0.0, 0.25, 0.0),
		human.position + Vector3(0.0, 1.55, 0.0),
		human.position + Vector3(0.0, 0.95, 0.0),
	]
	if rope.points.size() >= RopeSim.N:
		pts.append(rope.points[floori(RopeSim.N * 0.25)])
		pts.append(rope.points[floori(RopeSim.N * 0.5)])
		pts.append(rope.points[floori(RopeSim.N * 0.75)])
	return pts


## True if any non-fadeable solid blocks the line of sight from `from` to `to`.
## Fadeable solids (buildings, awnings, poles with camera_fade) dither away.
static func occluded_by_solid(from: Vector3, to: Vector3, solids: Array[Solid]) -> bool:
	for s in solids:
		if s.kind.shape == KindRecord.Shape.GROUND or s.kind.camera_fade:
			continue
		if not s.kind.is_solid():
			continue
		if _segment_hits_solid(from, to, s) < 1.0:
			return true
	return false


## What the camera points at: the pivot, or over it (CameraLook).
func look_point() -> Vector3:
	return CameraLook.over(pivot, position) if mode == Mode.FOLLOW else pivot


## Projects a world point into NDC (x, y in [-1, 1] when on screen; z = depth).
func project_ndc(world_pos: Vector3, aspect: float) -> Vector3:
	var fwd := (look_point() - position).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	if right == Vector3.ZERO:
		right = Vector3.RIGHT
	var up := right.cross(fwd).normalized()
	var rel := world_pos - position
	var depth := rel.dot(fwd)
	if depth <= 0.05:
		return Vector3(0.0, 0.0, depth)
	var half := depth * tan(deg_to_rad(fov_deg * 0.5))
	return Vector3(rel.dot(right) / (half * aspect), rel.dot(up) / half, depth)


func on_screen(world_pos: Vector3, aspect: float, margin := 1.0) -> bool:
	var p := project_ndc(world_pos, aspect)
	return p.z > 0.1 and absf(p.x) <= margin and absf(p.y) <= margin


func _step_yaw(world: SimWorld, dt: float, frozen: bool) -> void:
	var want_vel := 0.0
	if mode == Mode.SIDE:
		yaw = 0.0
		_yaw_vel = 0.0
		_yaw_acc = 0.0
		return
	if mode == Mode.STREET:
		_yaw_vel = 0.0
		_yaw_acc = 0.0
		return
	var allow_auto := (
		(mode == Mode.FOLLOW or mode == Mode.SHOULDER)
		and world.dogs.size() == 1
		and not frozen
		and _manual_timer <= 0.0
		and auto_center > 0.0
	)
	if allow_auto:
		var v := world.dogs[0].velocity
		var flat := Vector2(v.x, v.z)
		var spd := flat.length()
		if spd > AUTO_YAW_MIN_SPEED:
			var dir := flat / spd
			var target_yaw := atan2(-dir.x, -dir.y)
			var ang := wrapf(target_yaw - yaw, -PI, PI)
			if absf(ang) < deg_to_rad(AUTO_YAW_CUTOFF_DEG):
				var c := cos(ang)
				var cap := deg_to_rad(AUTO_YAW_MAX_DEG) * auto_center
				want_vel = clampf(ang * 1.6 * c * c, -cap, cap)
	var want_acc := (want_vel - _yaw_vel) * YAW_SMOOTH_RATE
	_yaw_acc = move_toward(_yaw_acc, want_acc, YAW_JERK_MAX * dt)
	_yaw_vel += _yaw_acc * dt
	var max_v := deg_to_rad(AUTO_YAW_MAX_DEG) * maxf(auto_center, 0.1)
	_yaw_vel = clampf(_yaw_vel, -max_v, max_v)
	yaw = wrapf(yaw + _yaw_vel * dt, -PI, PI)


## The player's turn (CameraHand); any touch holds off the recentre for
## MANUAL_LOCK_TIME. The side-on camera keeps its fixed yaw.
func _take_hand() -> void:
	var turn := hand.take_yaw()
	if hand.take_touched():
		_manual_timer = MANUAL_LOCK_TIME
	if mode != Mode.SIDE:
		yaw = wrapf(yaw + turn, -PI, PI)


## Pulls the arm in for a solid it cannot go over. A bollard, bench or bin
## next to the pivot crosses the arm's first meter but hides nothing the
## camera above it needs: pulling in to 1.5 m for one lost the dog off screen
## for up to 1.8 s (found by the soak, docs/specs/soak.md).
func _resolve_arm(solids: Array[Solid], dt: float) -> void:
	var dir := _arm_dir()
	var want := target_distance
	var blocked := want
	var from := pivot
	var to := pivot + dir * want
	for s in solids:
		if s.kind.shape == KindRecord.Shape.GROUND or s.kind.camera_fade:
			continue
		if not s.kind.is_solid():
			continue
		if s.center.y + s.half.y + ARM_OVER_PAD <= to.y:
			continue
		var frac := _segment_hits_solid(from, to, s)
		if frac < 1.0:
			blocked = minf(blocked, maxf(1.5, want * frac - 0.3))
	var grow := maxf(0.0, target_distance - _last_target)
	_last_target = target_distance
	if blocked < arm_distance:
		arm_distance = blocked  # pull in instantly
	else:
		arm_distance = minf(
			blocked, lerpf(arm_distance + grow, blocked, _hl(ARM_EASE_OUT_HALF_LIFE, dt))
		)


func _update_split(world: SimWorld, dt: float) -> void:
	_split_dwell += dt
	if world.dogs.size() < 2:
		split = false
		return
	var d := (
		Vector2(
			world.dogs[0].position.x - world.dogs[1].position.x,
			world.dogs[0].position.z - world.dogs[1].position.z
		)
		. length()
	)
	if _split_dwell < SPLIT_MIN_DWELL:
		return
	if not split and d > SPLIT_DIST + SPLIT_HYST:
		split = true
		_split_dwell = 0.0
	elif split and d < SPLIT_DIST - SPLIT_HYST:
		split = false
		_split_dwell = 0.0


## Pole mode for the first pair whirling, else the first wound round a pole;
## whirling and flung if any pair is. Every pair counts alike.
func _detect_pole_mode(world: SimWorld) -> Dictionary:
	var out := {
		"active": false,
		"whirling": false,
		"flung": false,
		"pole": Vector3.ZERO,
		"reel": RopeSim.REST
	}
	var pick := -1
	var pick_pole := -1
	var pick_whirl := false
	for i in mini(world.ropes.size(), world.whirls.size()):
		var r := world.ropes[i]
		var wh := world.whirls[i]
		var whirling := wh.state == WhirlSim.State.WHIRLING
		out["whirling"] = out["whirling"] or whirling
		out["flung"] = out["flung"] or wh.state == WhirlSim.State.FLUNG
		var wraps := maxf(absf(r.static_winding), absf(r.nearest_pole_coil) / TAU)
		var pole_id := wh.pole_id if whirling else r.nearest_pole
		if pole_id < 0 or pole_id >= world.rope_obstacles.size():
			continue
		if not (whirling or wraps > POLE_WRAP_MIN):
			continue
		if pick < 0 or (whirling and not pick_whirl):
			pick = i
			pick_pole = pole_id
			pick_whirl = whirling
	if pick >= 0:
		var c := world.rope_obstacles.center[pick_pole]
		out["active"] = true
		out["pole"] = Vector3(c.x, world.dogs[pick].footing().y, c.y)
		out["reel"] = world.ropes[pick].rest
	return out


## A flung human gets extra framing weight that decays over FLING_DECAY_TIME.
func _step_fling_weights(world: SimWorld, dt: float) -> void:
	_fling_weights.resize(world.whirls.size())
	for i in world.whirls.size():
		if world.whirls[i].state == WhirlSim.State.FLUNG:
			_fling_weights[i] = 1.0
		else:
			_fling_weights[i] = maxf(0.0, _fling_weights[i] - dt / FLING_DECAY_TIME)


func _world_group(world: SimWorld, hazards: Array[Vector4]) -> Dictionary:
	var sum := Vector3.ZERO
	var wsum := 0.0
	var pts: Array[Vector3] = []
	for i in world.dogs.size():
		var d := world.dogs[i].footing()
		sum += d * DOG_WEIGHT
		wsum += DOG_WEIGHT
		pts.append(d)
		if i < world.humans.size():
			var h := world.humans[i].position
			var hw := HUMAN_WEIGHT + (2.0 * _fling_weights[i] if i < _fling_weights.size() else 0.0)
			sum += h * hw
			wsum += hw
			pts.append(h)
		if i < world.ropes.size() and world.ropes[i].points.size() >= RopeSim.N:
			var mid := world.ropes[i].points[floori(RopeSim.N * 0.5)]
			sum += mid * ROPE_MID_WEIGHT
			wsum += ROPE_MID_WEIGHT
			pts.append(mid)
	for hz in hazards:
		var hp := Vector3(hz.x, hz.y, hz.z)
		if hz.w <= HAZARD_TTC and _nearest_dog(world, hp) <= HAZARD_RANGE:
			sum += hp * HAZARD_WEIGHT
			wsum += HAZARD_WEIGHT
			pts.append(hp)
	var center := sum / maxf(wsum, 1e-4)
	return {"center": center, "radius": _group_radius(center, pts), "wsum": maxf(wsum, 1e-4)}


static func _group_radius(center: Vector3, pts: Array[Vector3]) -> float:
	var r := 1.0
	for p in pts:
		r = maxf(r, Vector2(p.x - center.x, p.z - center.z).length())
	return r


## The shortest distance from `start` up, in COOP_FIT_STEP steps, at which
## every dog projects inside `ndc`. A ground circle round the group
## is not the frame: tilted 55-65 degrees, the near half of the street drops
## off the bottom of the screen (found by the soak, docs/specs/soak.md).
func _fit_dogs(world: SimWorld, start: float, pitch: float, ndc: float) -> float:
	var p := deg_to_rad(pitch)
	var cp := cos(p)
	var dir := Vector3(sin(yaw) * cp, sin(p), cos(yaw) * cp)
	var fwd := -dir
	var right := fwd.cross(Vector3.UP).normalized()
	var up := right.cross(fwd).normalized()
	var tan_half := tan(deg_to_rad(fov_deg * 0.5))
	var dist := start
	for _k in COOP_FIT_TRIES:
		var cam := pivot + dir * dist
		var fits := true
		for d in world.dogs:
			var rel := d.position - cam
			var depth := rel.dot(fwd)
			if depth <= 0.1:
				fits = false
				break
			var ny := rel.dot(up) / (depth * tan_half)
			var nx := rel.dot(right) / (depth * tan_half * COOP_FIT_ASPECT)
			if absf(nx) > ndc or absf(ny) > ndc:
				fits = false
				break
		if fits:
			return dist
		dist *= COOP_FIT_STEP
	return dist


func _needed_dist(radius: float) -> float:
	return (radius + FRAME_PAD) / tan(deg_to_rad(fov_deg * 0.5))


func _zoom_t(radius: float) -> float:
	var needed := _needed_dist(radius)
	return clampf((needed - FOLLOW_DIST_MIN) / (FOLLOW_DIST_MAX - FOLLOW_DIST_MIN), 0.0, 1.0)


func _mode_pitch(t: float) -> float:
	match mode:
		Mode.STREET:
			return lerpf(STREET_PITCH_MIN, STREET_PITCH_MAX, t)
		Mode.SHOULDER:
			return lerpf(SHOULDER_PITCH_MIN, SHOULDER_PITCH_MAX, t)
		Mode.SIDE:
			return SIDE_PITCH
		_:
			return lerpf(FOLLOW_PITCH_MIN, FOLLOW_PITCH_MAX, t)


func _mode_dist(t: float) -> float:
	match mode:
		Mode.STREET:
			return lerpf(STREET_DIST_MIN, STREET_DIST_MAX, t)
		Mode.SHOULDER:
			return lerpf(SHOULDER_DIST_MIN, SHOULDER_DIST_MAX, t)
		Mode.SIDE:
			return lerpf(SIDE_DIST_MIN, SIDE_DIST_MAX, t)
		_:
			return lerpf(FOLLOW_DIST_MIN, FOLLOW_DIST_MAX, t)


func _arm_dir() -> Vector3:
	var p := deg_to_rad(pitch_deg)
	var cp := cos(p)
	return Vector3(sin(yaw) * cp, sin(p), cos(yaw) * cp)


func _update_position() -> void:
	position = pivot + _arm_dir() * arm_distance


static func _hl(half_life: float, dt: float) -> float:
	return 1.0 - pow(0.5, dt / maxf(half_life, 1e-4))


## Ray-box intersection fraction in [0, 1] for segment from -> to against solid s
## (returns 1.0 on miss).
static func _segment_hits_solid(from: Vector3, to: Vector3, s: Solid) -> float:
	var inv := Basis(Vector3.UP, -s.yaw)
	var a := inv * (from - s.center)
	var b := inv * (to - s.center)
	var d := b - a
	var tmin := 0.0
	var tmax := 1.0
	for axis in 3:
		var o := a[axis]
		var dir := d[axis]
		var h := s.half[axis]
		if absf(dir) < 1e-6:
			if o < -h or o > h:
				return 1.0
		else:
			var t1 := (-h - o) / dir
			var t2 := (h - o) / dir
			if t1 > t2:
				var tmp := t1
				t1 = t2
				t2 = tmp
			tmin = maxf(tmin, t1)
			tmax = minf(tmax, t2)
			if tmin > tmax:
				return 1.0
	return tmin if tmin >= 0.0 and tmin <= 1.0 else 1.0


func _nearest_dog(world: SimWorld, p: Vector3) -> float:
	var best := INF
	for d in world.dogs:
		best = minf(best, p.distance_to(d.position))
	return best
