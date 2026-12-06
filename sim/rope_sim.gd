class_name RopeSim
extends RefCounted
## The leash (docs/specs/rope.md): a verlet chain whose points the obstacles
## physically hold, so the rope the player sees is the constraint. Ported
## from the walk's leash.ts (PoLR 1 entities/leash.gd in metres), constants
## unchanged; the walk tuned them at our 120 Hz. Wrapping works on XZ;
## Height adds gravity, the floor and the tops of things (backlog 15).

const N := 24
const REST := 5.0  # m, the reel
const ITERATIONS := 11
const DAMPING := 0.94  # velocity kept per step
const CLEARANCE := 0.035  # m the rope keeps off a surface
## A rope obstacle this close to the dog-hand line (beyond its surface)
## gives the rope its whole reel to wrap with; farther, slack becomes sag.
const POLE_CLEARANCE := 0.8  # m
const BEND_MIN := 1.55  # segments between points two apart
const BEND_K := 0.6
const BEND_NEAR := 1.0  # m: no bending this close to an obstacle
const K_STRETCHED := 0.9
const K_COMPRESSED := 0.05
## Above this stretch a segment may cross a pole (coils slip off).
const SIDE_LOCK_STRETCH := 1.35
const PUSH_CAP_K := 3.0
const PUSH_CAP_ADD := 0.05  # m
const POLE_SLIP_MIN := 0.15
const POLE_SLIP_RAMP := 0.8
const SNAG_SLIP_MIN := 0.35
const STRETCH_CAP := 1.15
const TAUT_START := 1.0
const TAUT_END := 1.05
const TAUT_DAMP := 0.1
const CONTACT_FRICTION := 0.5
const END_SEGMENTS := 8  # human_end_winding's reach
const TANGENT_RUN := 3  # segments an end tangent looks along
const COIL_NEAR := 0.3  # m: a point this close to a contact's obstacle continues its coil
const POLE_WINDING_REACH := 0.65  # m beyond a pole's radius
const POLE_WINDING_MIN := 0.05  # rad
const BROADPHASE_PAD := 1.0  # m
const GRAVITY := 9.81  # m/s^2
## Vertical velocity kept per step: a falling rope, not a feather (0.94 would
## cap the fall at 1.4 m/s).
const DAMPING_Y := 0.98
## Free chord mode rests the rope at this much more than the chord: its sag.
const FREE_SLACK := 1.04
## Horizontal velocity a point resting on the floor loses per step.
const GROUND_FRICTION := 0.3
## An obstacle whose top is this far below the rope's lower end is not near
## its line: free chord mode keeps the sag over it.
const NEAR_DROP := 0.5  # m
## The stretch cap moves bodies on the ground plane; a steep end needs a
## longer move to take out its overshoot, up to this many times longer.
const CAP_STEEP_MAX := 4.0

var points := PackedVector3Array()
## Each point's position a step ago (its velocity).
var prev := PackedVector3Array()
## The obstacle each point touches this step, or -1.
var touch := PackedInt32Array()
## 1 where a point rests on the floor this step (never an obstacle contact).
var grounded := PackedByteArray()
var rest := REST
## Seconds left in which nothing grips the rope (after a fling, backlog 17).
var free_slip := 0.0
## Set while the human whirls round a pole (backlog 17).
var whirl := false
var length := 0.0
var stretch := 1.0
var taut := 0.0
var winding := 0.0  # turns, signed
var human_end_winding := 0.0  # rad over the last END_SEGMENTS
var contacts := 0  # distinct obstacles touched
var static_winding := 0.0  # turns round touched obstacles
var nearest_pole := -1  # the contact nearest the hand, if a pole
var nearest_pole_coil := 0.0  # rad wound round it

## Last step's resting positions, for which side of a pole each segment was.
var _last := PackedVector3Array()
var _obs: RopeObstacles
var _near := PackedInt32Array()
## This step's near obstacles split by shape; poles with their centres and
## the distance the rope keeps from their axis, read in the inner loops.
var _pole_ids := PackedInt32Array()
var _pole_c := PackedVector2Array()
var _pole_r := PackedFloat64Array()
## Heights a near pole or box acts below: its top plus the clearance.
var _pole_top := PackedFloat64Array()
var _box_top := PackedFloat64Array()
var _box_bottom := PackedFloat64Array()
var _ground := PackedInt32Array()
## Each point's floor plus the clearance, looked up once a step.
var _floor := PackedFloat64Array()
## This step only: 1 where a point was lifted, onto its floor or a top, so it
## never keeps the lift as upward speed; 1 where it rests on a top.
var _lifted := PackedByteArray()
var _on_top := PackedByteArray()
var _box_ids := PackedInt32Array()
## Near boxes' centres and bounding half sizes, for a cheap early out.
var _box_c := PackedVector2Array()
var _box_e := PackedVector2Array()


## A straight rope from the dog to the hand (start, re-clip).
func reset(dog: Vector3, hand: Vector3) -> void:
	points.resize(N)
	for i in N:
		points[i] = dog.lerp(hand, float(i) / (N - 1))
	prev = points.duplicate()
	_last = points.duplicate()
	touch.resize(N)
	touch.fill(-1)
	grounded.resize(N)
	grounded.fill(0)
	_obs = null
	_measure()


## dog is her collar (DogSim.collar()), hand the human's (HumanSim.hand()).
func step(dog: Vector3, hand: Vector3, obstacles: RopeObstacles) -> void:
	_obs = obstacles
	var d := dog
	var h := hand
	var lo := _lo(d, h)
	var hi := _hi(d, h)
	_near = obstacles.near(lo, hi, BROADPHASE_PAD)
	_ground = obstacles.near_ground(lo, hi, BROADPHASE_PAD)
	_split_near()
	var chord := d.distance_to(h)
	var free := not whirl and contacts == 0 and free_slip <= 0.0 and not _near_line(d, h)
	var seg := (minf(rest, chord * FREE_SLACK) if free else rest) / (N - 1)
	if free_slip > 0.0:
		free_slip -= SimClock.DT
	_last = points.duplicate()
	var fall := GRAVITY * SimClock.DT * SimClock.DT
	_lifted.resize(N)
	_lifted.fill(0)
	_on_top.resize(N)
	_on_top.fill(0)
	for i in range(1, N - 1):
		var p := points[i]
		var v := p - prev[i]
		v = Vector3(v.x * DAMPING, v.y * DAMPING_Y - fall, v.z * DAMPING)
		prev[i] = p
		points[i] = p + v
		touch[i] = -1
		grounded[i] = 0
	_find_floors()
	for it in ITERATIONS:
		points[0] = d
		points[N - 1] = h
		if it == 0:
			_bend(seg)
		_distance(seg)
		_push_points()
		_push_segments()
	_measure_length()
	_stick_slip()
	_measure()


## How much of a contact point's move round a pole it keeps.
static func pole_slip(p_stretch: float) -> float:
	return clampf(POLE_SLIP_MIN + (p_stretch - 1.0) * POLE_SLIP_RAMP, POLE_SLIP_MIN, 1.0)


## How much of a contact point's move along a snag box it keeps.
static func snag_slip(p_stretch: float) -> float:
	var t := clampf((p_stretch - 1.0) / (STRETCH_CAP - 1.0), 0.0, 1.0)
	return SNAG_SLIP_MIN + (1.0 - SNAG_SLIP_MIN) * t


## Unit directions along the rope at each end: [from the dog, from the hand].
## One segment only when the rope touches something right at that end.
func ends() -> Array[Vector3]:
	return [_tangent(0, 1), _tangent(N - 1, -1)]


## Moves that bring the rope back to STRETCH_CAP times its reel, split by
## inverse mass: [for the dog, for the hand]. Zero when within it.
func cap(dog_mass: float, human_mass: float) -> Array[Vector3]:
	var over := length - rest * STRETCH_CAP
	if over <= 0.0:
		return [Vector3.ZERO, Vector3.ZERO]
	var e := ends()
	var inv_d := 1.0 / dog_mass
	var inv_h := 1.0 / human_mass
	var share := inv_d / (inv_d + inv_h)
	return [_cap_move(e[0], over * share), _cap_move(e[1], over * (1.0 - share))]


## A move on the ground plane along the end tangent t that shortens the rope
## by about `by`: the flat part scaled by 1 / |t.xz|^2, at most CAP_STEEP_MAX.
static func _cap_move(t: Vector3, by: float) -> Vector3:
	var flat := Vector3(t.x, 0.0, t.z)
	var h2 := maxf(flat.length_squared(), 1.0 / CAP_STEEP_MAX)
	return flat * (by / h2)


func write_state(out: StreamPeerBuffer) -> void:
	for i in N:
		out.put_double(points[i].x)
		out.put_double(points[i].y)
		out.put_double(points[i].z)
		out.put_double(prev[i].x)
		out.put_double(prev[i].y)
		out.put_double(prev[i].z)
		out.put_32(touch[i])
		out.put_u8(grounded[i])
	out.put_double(rest)
	out.put_double(free_slip)
	out.put_u8(1 if whirl else 0)


func _split_near() -> void:
	_pole_ids.clear()
	_pole_c.clear()
	_pole_r.clear()
	_pole_top.clear()
	_box_top.clear()
	_box_bottom.clear()
	_box_ids.clear()
	_box_c.clear()
	_box_e.clear()
	for o in _near:
		if _obs.is_pole(o):
			_pole_ids.append(o)
			_pole_c.append(_obs.center[o])
			_pole_r.append(_obs.radius[o] + CLEARANCE)
			_pole_top.append(_obs.top[o] + CLEARANCE)
		else:
			_box_ids.append(o)
			_box_top.append(_obs.top[o] + CLEARANCE)
			_box_bottom.append(_obs.bottom[o] - CLEARANCE)
			_box_c.append(_obs.center[o])
			_box_e.append(_obs.extent[o])


func _near_line(d: Vector3, h: Vector3) -> bool:
	var a := Vector2(d.x, d.z)
	var b := Vector2(h.x, h.z)
	var low := minf(d.y, h.y) - NEAR_DROP
	for o in _near:
		if _obs.top[o] < low:
			continue
		if _obs.segment_distance(o, a, b) < POLE_CLEARANCE:
			return true
	return false


func _near_obstacle(p: Vector3, pad: float) -> bool:
	var q := Vector2(p.x, p.z)
	for k in _pole_ids.size():
		var reach := _pole_r[k] - CLEARANCE + pad
		if q.distance_squared_to(_pole_c[k]) < reach * reach:
			return true
	for k in _box_ids.size():
		var rel := q - _box_c[k]
		var e := _box_e[k]
		if absf(rel.x) >= e.x + pad or absf(rel.y) >= e.y + pad:
			continue
		if _obs.distance(_box_ids[k], q) < pad:
			return true
	return false


## Points two apart stay at least BEND_MIN segments apart, except near an
## obstacle, so the rope can hug a pole.
func _bend(seg: float) -> void:
	var min_d := BEND_MIN * seg
	for i in N - 2:
		if _near_obstacle(points[i + 1], BEND_NEAR):
			continue
		var a := points[i]
		var c := points[i + 2]
		var dv := c - a
		var dist := maxf(dv.length(), 1e-5)
		if dist < min_d:
			var corr := dv * ((min_d - dist) / dist * 0.5 * BEND_K)
			if i > 0:
				points[i] = a - corr
			if i + 2 < N - 1:
				points[i + 2] = c + corr


## Stiff when stretched, soft when compressed, so slack drapes.
func _distance(seg: float) -> void:
	for i in N - 1:
		var a := points[i]
		var b := points[i + 1]
		var dv := b - a
		var dist := maxf(dv.length(), 1e-5)
		var diff := dist - seg
		var wa := 0.0 if i == 0 else 1.0
		var wb := 0.0 if i + 1 == N - 1 else 1.0
		var ws := wa + wb
		if ws == 0.0:
			continue
		var corr := dv * (diff / dist * (K_STRETCHED if diff > 0.0 else K_COMPRESSED))
		if diff < 0.0:
			corr.y = 0.0  # slack buckles; it never holds itself up against gravity
		points[i] = a + corr * (wa / ws)
		points[i + 1] = b - corr * (wb / ws)


## The floor under each point where this step's move put it. Once a step,
## not every iteration: a point moves millimetres within one, and floors only
## change at a kerb.
func _find_floors() -> void:
	_floor.resize(N)
	for i in range(1, N - 1):
		var p := points[i]
		_floor[i] = _obs.floor_at(_ground, Vector2(p.x, p.z)) + CLEARANCE


## Each interior point out of the poles and boxes it is below the top of,
## the shorter way (sideways, or up onto the top), then onto its floor.
func _push_points() -> void:
	var np := _pole_ids.size()
	for i in range(1, N - 1):
		var p := points[i]
		var q := Vector2(p.x, p.z)
		var y := p.y
		var hit := -1
		for k in np:
			var top := _pole_top[k]
			if y >= top:
				continue
			var d := q - _pole_c[k]
			var want := _pole_r[k]
			var d2 := d.length_squared()
			if d2 < want * want:
				var span := sqrt(d2)
				if top - y < want - span:
					y = top
					_on_top[i] = 1
					_lifted[i] = 1
				else:
					q = _pole_c[k] + (d / span if span > 1e-5 else Vector2.RIGHT) * want
				hit = _pole_ids[k]
		for k in _box_ids.size():
			var top := _box_top[k]
			if y >= top or y <= _box_bottom[k]:
				continue
			var rel := q - _box_c[k]
			var e := _box_e[k]
			if absf(rel.x) >= e.x + CLEARANCE or absf(rel.y) >= e.y + CLEARANCE:
				continue
			var fixed := _obs.push_out(_box_ids[k], q, CLEARANCE)
			if fixed != q:
				if top - y < fixed.distance_to(q):
					y = top
					_on_top[i] = 1
					_lifted[i] = 1
				else:
					q = fixed
				hit = _box_ids[k]
		grounded[i] = 0
		if y <= _floor[i]:
			y = _floor[i]
			grounded[i] = 1
			_lifted[i] = 1
		if hit >= 0:
			touch[i] = hit
		if hit >= 0 or y != p.y:
			points[i] = Vector3(q.x, y, q.y)


## Vertices are 0.22 m apart and a bollard 0.2 m across, so a fast pull can
## carry a whole segment across a pole in one step. Push each segment back
## to the side of the pole it was on last step.
func _push_segments() -> void:
	var np := _pole_ids.size()
	if np == 0:
		return
	var lock := not whirl and free_slip <= 0.0 and stretch <= SIDE_LOCK_STRETCH
	for i in N - 1:
		var a := points[i]
		var b := points[i + 1]
		var e := Vector2(b.x - a.x, b.z - a.z)
		var span := e.length()
		if span < 1e-5:
			continue
		var n := Vector2(-e.y, e.x) / span
		var la := _last[i]
		var pe := Vector2(_last[i + 1].x - la.x, _last[i + 1].z - la.z)
		var plen2 := pe.length_squared()
		for k in np:
			var c := _pole_c[k]
			var min_d := _pole_r[k]
			var rel := Vector2(c.x - a.x, c.y - a.z)
			var t := rel.dot(e) / (span * span)
			if t <= 0.0 or t >= 1.0:
				continue  # the point pass handles the ends
			if lerpf(a.y, b.y, t) >= _pole_top[k]:
				continue  # crossing above its top
			var s := rel.dot(n)
			if absf(s) > min_d + span:
				continue
			var side := signf(s) if s != 0.0 else 1.0
			if lock and plen2 > 1e-10:
				var prel := Vector2(c.x - la.x, c.y - la.z)
				var pt := prel.dot(pe) / plen2
				var ps := pe.cross(prel) / sqrt(plen2)
				# Trust last step's side only if the pole was alongside that segment too.
				if pt > -0.25 and pt < 1.25 and absf(ps) > 1e-4:
					side = signf(ps)
			if s * side >= min_d:
				continue
			var delta := s - side * min_d
			var wa := 0.0 if i == 0 else 1.0 - t
			var wb := 0.0 if i + 1 == N - 1 else t
			var den := wa * (1.0 - t) + wb * t
			if den < 0.05:
				continue  # both ends pinned, or nearly
			# Capped, so a segment pinned at one end never flings its free end.
			var push := (
				signf(delta) * minf(absf(delta / den), PUSH_CAP_K * absf(delta) + PUSH_CAP_ADD)
			)
			var move := Vector3(n.x, 0.0, n.y) * push
			if wa > 0.0:
				a += move * wa
				points[i] = a
				touch[i] = _pole_ids[k]
			if wb > 0.0:
				b += move * wb
				points[i + 1] = b
				touch[i + 1] = _pole_ids[k]


## A point touching an obstacle keeps only part of its move this step: round
## a pole by angle, along a box or over a top by distance, on the ground
## plane (its height is where the pushes put it). Touching points lose half
## their velocity; a taut rope touching nothing loses a little of its swing.
## A lifted point keeps none of the lift as upward speed.
func _stick_slip() -> void:
	var all_free := whirl or free_slip > 0.0
	var p_slip := pole_slip(stretch)
	var s_slip := snag_slip(stretch)
	for i in range(1, N - 1):
		var p := points[i]
		var o := touch[i]
		if o < 0:
			var v := (p - prev[i]) * (1.0 - TAUT_DAMP * taut)
			if grounded[i] == 1:
				v = Vector3(v.x * (1.0 - GROUND_FRICTION), v.y, v.z * (1.0 - GROUND_FRICTION))
			if _lifted[i] == 1:
				v.y = minf(v.y, 0.0)
			prev[i] = p - v
			continue
		var g := _obs.grip[o]
		var slip := 1.0
		if not all_free:
			slip = (
				p_slip
				if g == RopeObstacles.Grip.POLE
				else (s_slip if g == RopeObstacles.Grip.SNAG else 1.0)
			)
		if slip < 1.0:
			var q := prev[i]
			if g == RopeObstacles.Grip.POLE and _on_top[i] == 0:
				var c := _obs.center[o]
				var a0 := atan2(q.z - c.y, q.x - c.x)
				var a1 := atan2(p.z - c.y, p.x - c.x)
				var keep := a0 + wrapf(a1 - a0, -PI, PI) * slip
				var rad := Vector2(p.x - c.x, p.z - c.y).length()
				p = Vector3(c.x + cos(keep) * rad, p.y, c.y + sin(keep) * rad)
			else:
				p = Vector3(q.x + (p.x - q.x) * slip, p.y, q.z + (p.z - q.z) * slip)
			points[i] = p
		prev[i] += (p - prev[i]) * CONTACT_FRICTION
		if _lifted[i] == 1:
			prev[i].y = maxf(prev[i].y, p.y)


## Length, stretch and tautness: all stick-slip reads.
func _measure_length() -> void:
	var span := 0.0
	for i in N - 1:
		span += points[i].distance_to(points[i + 1])
	length = span
	stretch = span / rest
	taut = smoothstep(TAUT_START, TAUT_END, stretch)


func _measure() -> void:
	_measure_length()
	var wind := 0.0
	var end_wind := 0.0
	for i in range(1, N - 1):
		var turn := _turn(points[i - 1], points[i], points[i + 1])
		wind += turn
		if i >= N - 1 - END_SEGMENTS:
			end_wind += turn
	winding = wind / TAU
	human_end_winding = end_wind
	var seen: Dictionary[int, float] = {}
	for i in range(1, N - 1):
		var o := touch[i]
		if o < 0:
			continue
		var coil: float = seen.get(o, 0.0)
		var q := points[i + 1]
		var c := _obs.center[o]
		var q_near := (
			i + 1 < N - 1 and Vector2(q.x - c.x, q.z - c.y).length() < _obs.reach[o] + COIL_NEAR
		)
		if touch[i + 1] == o or q_near:
			var p := points[i]
			coil += wrapf(atan2(q.z - c.y, q.x - c.x) - atan2(p.z - c.y, p.x - c.x), -PI, PI)
		seen[o] = coil
	contacts = seen.size()
	var sw := 0.0
	for o: int in seen:
		sw += seen[o]
	static_winding = sw / TAU
	nearest_pole = -1
	nearest_pole_coil = 0.0
	for i in range(N - 2, 0, -1):
		var o := touch[i]
		if o >= 0:
			if _obs.is_pole(o):
				nearest_pole = o
				nearest_pole_coil = _pole_winding(o)
			break


## Total turning (rad) along interior points within reach of a pole.
func _pole_winding(o: int) -> float:
	var c := _obs.center[o]
	var reach := _obs.radius[o] + POLE_WINDING_REACH
	var total := 0.0
	for i in range(1, N - 1):
		var p := points[i]
		if Vector2(p.x - c.x, p.z - c.y).length() >= reach:
			continue
		total += _turn(points[i - 1], p, points[i + 1])
	return 0.0 if absf(total) < POLE_WINDING_MIN else total


func _tangent(end: int, dir: int) -> Vector3:
	var j := end + dir * TANGENT_RUN
	for k in range(1, TANGENT_RUN + 1):
		if touch[end + dir * k] >= 0:
			j = end + dir
			break
	var v := points[j] - points[end]
	if v.length() <= 1e-4:
		v = points[end + dir] - points[end]
	return v.normalized() if v.length() > 1e-9 else Vector3.ZERO


## Signed turn (rad) at b between segments a-b and b-c; 0 if either is tiny.
static func _turn(a: Vector3, b: Vector3, c: Vector3) -> float:
	var u := Vector2(b.x - a.x, b.z - a.z)
	var v := Vector2(c.x - b.x, c.z - b.z)
	if u.length() < 1e-4 or v.length() < 1e-4:
		return 0.0
	return wrapf(v.angle() - u.angle(), -PI, PI)


func _lo(d: Vector3, h: Vector3) -> Vector2:
	var lo := Vector2(minf(d.x, h.x), minf(d.z, h.z))
	for p in points:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.z))
	return lo


func _hi(d: Vector3, h: Vector3) -> Vector2:
	var hi := Vector2(maxf(d.x, h.x), maxf(d.z, h.z))
	for p in points:
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.z))
	return hi
