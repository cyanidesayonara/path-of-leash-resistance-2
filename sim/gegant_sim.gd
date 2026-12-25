class_name GegantSim
extends RefCounted
## El Gegant, the Festa de Gràcia festival giant (backlog 35,
## docs/specs/festa-de-gracia.md): patrols the plaza, telegraphs 0.8 s before
## twirling, drops rosettes to snatch, and lets the player wrap its legs.

enum State { WALK, WARN, TWIRL }

const WALK_SPEED := 1.4  # m/s
const TWIRL_EVERY := 5.0  # s between twirls
const TWIRL_WARN := 0.8  # s telegraph
const TWIRL_TIME := 2.4  # s
const TWIRL_OMEGA := 5.0  # rad/s
const RADIUS := 0.65  # m leg/body cylinder for rope wrapping
const HEIGHT := 3.8  # m
const SKIRT_RADIUS := 1.15  # m hit radius during TWIRL
const ROSETTE_DROP_DIST := 2.2  # m away from gegant
const SNATCH_RADIUS := 1.1  # m
const WRAP_TURNS := 0.75
const WRAP_CD := 3.0  # s
const BUMP_CD := 2.0  # s

var route: Array[Vector3] = []
var pos := Vector3.ZERO
var yaw := 0.0
var seg := 0
var dir := 1
var state: State = State.WALK
var timer := TWIRL_EVERY
var rosette_active := false
var rosette_pos := Vector3.ZERO
var rosettes := 0
var wraps := 0
var bumps := 0
## The pair whose dog or human bumped the skirt last (ComboSim, MissionSim).
var last_bump_pair := 0
var _wrap_cd := 0.0
var _bump_cd := 0.0


static func route_of(layout: Layout) -> Array[Vector3]:
	if layout.anchor_kinds.get("gegant_0", "") != "gegant":
		return []
	var pts := layout.route("gegant")
	return pts if pts.size() >= 2 else []


func _init(pts: Array[Vector3]) -> void:
	route = pts
	pos = pts[0] if not pts.is_empty() else Vector3.ZERO


func step(dogs: Array[DogSim], humans: Array[HumanSim], ropes: Array[RopeSim], dt: float) -> void:
	_wrap_cd = maxf(0.0, _wrap_cd - dt)
	_bump_cd = maxf(0.0, _bump_cd - dt)
	match state:
		State.WALK:
			_walk(dt)
			timer -= dt
			if timer <= 0.0:
				state = State.WARN
				timer = TWIRL_WARN
		State.WARN:
			timer -= dt
			if timer <= 0.0:
				state = State.TWIRL
				timer = TWIRL_TIME
				_drop_rosette()
		State.TWIRL:
			yaw += TWIRL_OMEGA * dt
			timer -= dt
			_check_twirl_bump(dogs, humans)
			if timer <= 0.0:
				state = State.WALK
				timer = TWIRL_EVERY
	_check_rosette(dogs)
	_check_wrap(ropes)


func append_bodies(out: Array[Vector4]) -> void:
	out.append(Vector4(pos.x, pos.y + HEIGHT, pos.z, RADIUS))


func write_state(out: StreamPeerBuffer) -> void:
	out.put_u8(state)
	out.put_32(seg)
	out.put_32(dir)
	out.put_double(pos.x)
	out.put_double(pos.z)
	out.put_double(yaw)
	out.put_double(timer)
	out.put_u8(1 if rosette_active else 0)
	out.put_double(rosette_pos.x)
	out.put_double(rosette_pos.z)
	out.put_32(rosettes)
	out.put_32(wraps)
	out.put_32(bumps)
	out.put_32(last_bump_pair)


func _walk(dt: float) -> void:
	if route.size() < 2:
		return
	var target_idx := seg + dir
	if target_idx < 0 or target_idx >= route.size():
		dir = -dir
		target_idx = clampi(seg + dir, 0, route.size() - 1)
	var target := route[target_idx]
	var to := Vector3(target.x - pos.x, 0.0, target.z - pos.z)
	var dist := to.length()
	var step_d := WALK_SPEED * dt
	if dist <= step_d:
		pos = target
		seg = target_idx
		if seg <= 0:
			dir = 1
		elif seg >= route.size() - 1:
			dir = -1
	else:
		var f := to / dist
		pos += f * step_d
		yaw = SimMath.atan2(f.x, f.z)


func _drop_rosette() -> void:
	rosette_active = true
	var ox := SimMath.cos(yaw) * ROSETTE_DROP_DIST
	var oz := SimMath.sin(yaw) * ROSETTE_DROP_DIST
	rosette_pos = Vector3(pos.x + ox, pos.y, pos.z + oz)


func _check_rosette(dogs: Array[DogSim]) -> void:
	if not rosette_active:
		return
	for d in dogs:
		var flat := Vector2(d.position.x - rosette_pos.x, d.position.z - rosette_pos.z)
		if flat.length() <= SNATCH_RADIUS:
			rosette_active = false
			rosettes += 1
			return


func _check_twirl_bump(dogs: Array[DogSim], humans: Array[HumanSim]) -> void:
	if _bump_cd > 0.0:
		return
	for i in dogs.size():
		var flat := Vector2(dogs[i].position.x - pos.x, dogs[i].position.z - pos.z)
		if flat.length() <= SKIRT_RADIUS + DogSim.RADIUS:
			bumps += 1
			last_bump_pair = i
			_bump_cd = BUMP_CD
			return
	for i in humans.size():
		var flat := Vector2(humans[i].position.x - pos.x, humans[i].position.z - pos.z)
		if flat.length() <= SKIRT_RADIUS + HumanSim.RADIUS:
			bumps += 1
			last_bump_pair = i
			_bump_cd = BUMP_CD
			return


func _check_wrap(ropes: Array[RopeSim]) -> void:
	if _wrap_cd > 0.0:
		return
	for rope in ropes:
		if absf(MissionSim.turns_round(rope, pos)) >= WRAP_TURNS:
			wraps += 1
			_wrap_cd = WRAP_CD
			if not rosette_active:
				_drop_rosette()
			return
