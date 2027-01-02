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
const BUMP_CD := TWIRL_TIME  # s, so that one twirl cracks a phone once
const COURT := 2.9  # m between him and La Geganta
const COURT_SPEED := 2.2  # m/s, how fast she steps back to his side
const BAND := 3  # two pipes and a drum, on his other side
const BAND_ASIDE := 2.5  # m from him
const BAND_FILE := 1.2  # m from one to the next
const PLAYER := Vector2(0.24, 1.6)  # m, how wide and tall one of them is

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
## La Geganta, who courts him through the Festa Major: at his side, spinning the
## other way. NAN on any other day.
var partner := Vector3(NAN, NAN, NAN)
var partner_yaw := 0.0
## The players, one behind the other; none on a day without her.
var band: Array[Vector3] = []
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


## Gives him his partner, for the festival.
func court() -> void:
	partner = _her_place()
	partner_yaw = yaw
	band.clear()
	for i in BAND:
		band.append(_band_place(i))


func paired() -> bool:
	return not is_nan(partner.x)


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
			partner_yaw -= TWIRL_OMEGA * dt
			timer -= dt
			_check_twirl_bump(dogs, humans)
			if timer <= 0.0:
				state = State.WALK
				timer = TWIRL_EVERY
	_check_rosette(dogs)
	_check_wrap(ropes)


func append_bodies(out: Array[Vector4]) -> void:
	out.append(Vector4(pos.x, pos.y + HEIGHT, pos.z, RADIUS))
	if paired():
		out.append(Vector4(partner.x, partner.y + HEIGHT, partner.z, RADIUS))
	for at in band:
		out.append(Vector4(at.x, at.y + PLAYER.y, at.z, PLAYER.x))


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
	if paired():
		out.put_double(partner.x)
		out.put_double(partner.z)
		out.put_double(partner_yaw)
	for at in band:
		out.put_double(at.x)
		out.put_double(at.z)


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
	if paired():
		partner = partner.move_toward(_her_place(), COURT_SPEED * dt)
		partner_yaw = yaw
	for i in band.size():
		band[i] = band[i].move_toward(_band_place(i), COURT_SPEED * dt)


## Beside him, or along the street if she dances there.
func _drop_rosette() -> void:
	rosette_active = true
	if paired():
		rosette_pos = pos + _street() * ROSETTE_DROP_DIST * dir
		return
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
		if _skirt_gap(dogs[i].position) <= SKIRT_RADIUS + DogSim.RADIUS:
			bumps += 1
			last_bump_pair = i
			_bump_cd = BUMP_CD
			return
	for i in humans.size():
		if _skirt_gap(humans[i].position) <= SKIRT_RADIUS + HumanSim.RADIUS:
			bumps += 1
			last_bump_pair = i
			_bump_cd = BUMP_CD
			return


func _check_wrap(ropes: Array[RopeSim]) -> void:
	if _wrap_cd > 0.0:
		return
	for rope in ropes:
		var turns := absf(MissionSim.turns_round(rope, pos))
		if paired():
			turns = maxf(turns, absf(MissionSim.turns_round(rope, partner)))
		if turns >= WRAP_TURNS:
			wraps += 1
			_wrap_cd = WRAP_CD
			if not rosette_active:
				_drop_rosette()
			return


## Her place beside him: always the same side of the street, so that they turn
## round without walking through one another.
func _her_place() -> Vector3:
	var way := _street()
	return pos + Vector3(-way.z, 0.0, way.x) * COURT


## The band's `i`th place, on the side of him she is not.
func _band_place(i: int) -> Vector3:
	var way := _street()
	return pos + Vector3(way.z, 0.0, -way.x) * BAND_ASIDE + way * (i - 0.5 * (BAND - 1)) * BAND_FILE


## Which way the street under him runs, the same coming and going.
func _street() -> Vector3:
	if route.size() < 2:
		return Vector3.FORWARD
	var from := clampi(mini(seg, seg + dir), 0, route.size() - 2)
	var a := route[from]
	var b := route[from + 1]
	return Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()


## From `at` to the nearer of the two, m along the ground.
func _skirt_gap(at: Vector3) -> float:
	var gap := Vector2(at.x - pos.x, at.z - pos.z).length()
	if paired():
		gap = minf(gap, Vector2(at.x - partner.x, at.z - partner.z).length())
	return gap
