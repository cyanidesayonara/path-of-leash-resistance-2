class_name HazardSim
extends RefCounted
## Moving traffic hazards on routes (docs/specs/hazards.md, backlog 27):
## scooters, bikes and delivery vans, fed to CameraRig's hazard pull, with
## hit detection (soft failure) and near-miss tracking (goal kind). A juggler
## on a unicycle (docs/specs/tibidabo.md) only knocks the phone.

enum Kind { SCOOTER, BIKE, VAN, UNICYCLE }

const PAUSE_TIME := 2.5  # s between route loops
const STAGGER := 1.8  # s initial offset per hazard index
const HIT_COOLDOWN := 1.5  # s per pair after a hit
const HIT_DY := 1.2  # m max vertical gap for a hit
const NEAR_MISS_MARGIN := 1.2  # m outside hit radius that counts as close
const BRAKES := 3.0  # m short of people stood round a dog
const CAMERA_TTC_MAX := 2.5  # s, matches CameraRig.HAZARD_TTC

var kinds := PackedInt32Array()
var routes: Array = []  # Array[Array[Vector3]]
var pos := PackedVector3Array()
var vel := PackedVector3Array()
var facing := PackedVector3Array()
var seg := PackedInt32Array()
var pause := PackedFloat64Array()
var hits := 0
var near_misses := 0
var last_hit_pair := -1
## Per pair, how often a unicycle has ridden into them: a crack each.
var knocks := PackedInt32Array()
## Per hazard, 1 while it waits for people in its lane (CrowdMinds).
var held := PackedByteArray()
var _pair_cd := PackedFloat64Array()
## Per hazard, 1 while currently inside a near-miss envelope (no hit yet).
var _close := PackedByteArray()
var _astray := PackedInt32Array()  # of the crowd, who stands in the road for a dog


static func speed_of(k: int) -> float:
	match k:
		Kind.BIKE:
			return 5.5
		Kind.VAN:
			return 6.0
		Kind.UNICYCLE:
			return 2.4
		_:
			return 7.5


static func radius_of(k: int) -> float:
	match k:
		Kind.BIKE:
			return 0.38
		Kind.VAN:
			return 1.05
		Kind.UNICYCLE:
			return 0.35
		_:
			return 0.45


static func height_of(k: int) -> float:
	match k:
		Kind.BIKE:
			return 1.1
		Kind.VAN:
			return 2.2
		Kind.UNICYCLE:
			return 2.3
		_:
			return 1.2


## Finds every route in `layout` whose _0 anchor has kind "hazard".
static func routes_of(layout: Layout) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for prefix in layout.route_names():
		var first_id := "%s_0" % prefix
		if layout.anchor_kinds.get(first_id, "") != "hazard":
			continue
		var pts := layout.route(prefix)
		if pts.size() < 2:
			continue
		var kind := Kind.SCOOTER
		if prefix.contains("unicycle"):
			kind = Kind.UNICYCLE
		elif prefix.contains("bike"):
			kind = Kind.BIKE
		elif prefix.contains("van"):
			kind = Kind.VAN
		out.append({"kind": kind, "route": pts})
	return out


func _init(defs: Array[Dictionary], players: int) -> void:
	var n := defs.size()
	kinds.resize(n)
	pos.resize(n)
	vel.resize(n)
	facing.resize(n)
	seg.resize(n)
	pause.resize(n)
	_close.resize(n)
	held.resize(n)
	_pair_cd.resize(players)
	knocks.resize(players)
	for i in n:
		var k: int = defs[i]["kind"]
		var rt: Array[Vector3] = defs[i]["route"]
		kinds[i] = k
		routes.append(rt)
		pos[i] = rt[0]
		vel[i] = Vector3.ZERO
		var to := rt[1] - rt[0]
		var flat := Vector3(to.x, 0.0, to.z)
		facing[i] = flat.normalized() if flat.length_squared() > 1e-6 else Vector3.RIGHT
		seg[i] = 0
		pause[i] = STAGGER * float(i)
		_close[i] = 0


func active(i: int) -> bool:
	return pause[i] <= 0.0


func step(dogs: Array[DogSim], humans: Array[HumanSim], dt: float, crowd: CrowdSim = null) -> void:
	for p in _pair_cd.size():
		_pair_cd[p] = maxf(0.0, _pair_cd[p] - dt)
	if crowd != null:
		_astray.clear()
		for k in crowd.size():
			if crowd.minds.in_the_way(k):
				_astray.append(k)
	for i in kinds.size():
		if pause[i] > 0.0:
			pause[i] -= dt
			vel[i] = Vector3.ZERO
			_close[i] = 0
			if pause[i] <= 0.0:
				var rt: Array[Vector3] = routes[i]
				pos[i] = rt[0]
				seg[i] = 0
			continue
		if crowd != null and _waits(i, dogs, humans, crowd):
			held[i] = 1
			vel[i] = Vector3.ZERO
			_close[i] = 0
			continue
		held[i] = 0
		_move_vehicle(i, dt)
		_check_contacts(i, dogs, humans)


## Somebody cooing over a dog is in vehicle i's lane; and once stopped for
## them it does not start again into the dog or a human.
func _waits(i: int, dogs: Array[DogSim], humans: Array[HumanSim], crowd: CrowdSim) -> bool:
	for k in _astray:
		if _ahead(i, crowd.pos[k], CrowdSim.HUMAN_RADIUS):
			return true
	if held[i] == 0:
		return false
	for d in dogs:
		if _ahead(i, d.position, DogSim.RADIUS):
			return true
	for h in humans:
		if _ahead(i, h.position, HumanSim.RADIUS):
			return true
	return false


func _ahead(i: int, p: Vector3, r: float) -> bool:
	if absf(p.y - pos[i].y) > HIT_DY:
		return false
	var to := Vector2(p.x - pos[i].x, p.z - pos[i].z)
	var on := Vector2(facing[i].x, facing[i].z)
	var wide := radius_of(kinds[i]) + r + 0.15
	var along := to.dot(on)
	return along > -wide and along < BRAKES + wide and absf(to.cross(on)) < wide


## Returns Vector4(x, y, z, ttc) for every active hazard closing within CAMERA_TTC_MAX.
func for_camera(dogs: Array[DogSim], humans: Array[HumanSim]) -> Array[Vector4]:
	var out: Array[Vector4] = []
	for i in kinds.size():
		if not active(i):
			continue
		var v := Vector2(vel[i].x, vel[i].z)
		var spd := v.length()
		if spd < 0.1:
			continue
		var dir := v / spd
		var best_ttc := INF
		var r := radius_of(kinds[i])
		for d in dogs:
			best_ttc = minf(best_ttc, _ttc(pos[i], dir, spd, r, d.position, DogSim.RADIUS))
		for h in humans:
			best_ttc = minf(best_ttc, _ttc(pos[i], dir, spd, r, h.position, HumanSim.RADIUS))
		if best_ttc <= CAMERA_TTC_MAX:
			var p := pos[i]
			out.append(Vector4(p.x, p.y + height_of(kinds[i]) * 0.5, p.z, best_ttc))
	return out


func write_state(out: StreamPeerBuffer) -> void:
	out.put_32(hits)
	out.put_32(near_misses)
	out.put_32(last_hit_pair)
	for p in _pair_cd:
		out.put_double(p)
	out.put_data(_close)
	for k in knocks:
		if k > 0:  # a world without a unicycle hashes as before
			out.put_32(k)
	for i in kinds.size():
		out.put_32(seg[i])
		out.put_double(pause[i])
		out.put_double(pos[i].x)
		out.put_double(pos[i].y)
		out.put_double(pos[i].z)
		out.put_double(vel[i].x)
		out.put_double(vel[i].z)
		if held[i] == 1:
			out.put_u8(1)


func _move_vehicle(i: int, dt: float) -> void:
	var rt: Array[Vector3] = routes[i]
	var spd := speed_of(kinds[i])
	var target := rt[seg[i] + 1]
	var to := Vector3(target.x - pos[i].x, target.y - pos[i].y, target.z - pos[i].z)
	var dist := to.length()
	var step_d := spd * dt
	if dist <= step_d:
		pos[i] = target
		seg[i] += 1
		if seg[i] >= rt.size() - 1:
			pause[i] = PAUSE_TIME
			vel[i] = Vector3.ZERO
			_close[i] = 0
		return
	var dir := to / dist
	facing[i] = Vector3(dir.x, 0.0, dir.z).normalized()
	vel[i] = dir * spd
	pos[i] += vel[i] * dt


func _check_contacts(i: int, dogs: Array[DogSim], humans: Array[HumanSim]) -> void:
	var r := radius_of(kinds[i])
	var p := pos[i]
	var any_close := false
	for k in dogs.size():
		var d := _dist_xz(p, dogs[k].position)
		if absf(p.y - dogs[k].position.y) > HIT_DY:
			continue
		if d <= r + DogSim.RADIUS:
			_record_hit(i, k)
			return
		if d <= r + DogSim.RADIUS + NEAR_MISS_MARGIN:
			any_close = true
	for k in humans.size():
		var d := _dist_xz(p, humans[k].position)
		if absf(p.y - humans[k].position.y) > HIT_DY:
			continue
		if d <= r + HumanSim.RADIUS:
			_record_hit(i, k)
			return
		if d <= r + HumanSim.RADIUS + NEAR_MISS_MARGIN:
			any_close = true
	if any_close:
		_close[i] = 1
	elif _close[i] == 1:
		_close[i] = 0
		near_misses += 1


func _record_hit(i: int, pair: int) -> void:
	_close[i] = 0
	if pair < _pair_cd.size() and _pair_cd[pair] > 0.0:
		return
	if kinds[i] == Kind.UNICYCLE and pair < knocks.size():
		knocks[pair] += 1
	else:
		hits += 1
		last_hit_pair = pair
	if pair < _pair_cd.size():
		_pair_cd[pair] = HIT_COOLDOWN


static func _dist_xz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _ttc(hp: Vector3, dir: Vector2, spd: float, hr: float, bp: Vector3, br: float) -> float:
	var rel := Vector2(bp.x - hp.x, bp.z - hp.z)
	var along := rel.dot(dir)
	if along < -hr:
		return INF
	var perp := (rel - dir * along).length()
	if perp > hr + br + NEAR_MISS_MARGIN * 2.0:
		return INF
	return maxf(0.0, along - hr - br) / spd
