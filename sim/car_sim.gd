class_name CarSim
extends RefCounted
## The cars that drive through a barri (docs/specs/street-life.md, Cars): each along a
## line of `car` anchors, in from the haze and out into it again. No hazard (HazardSim):
## they brake for a dog, a human, a leash or anybody else in the road, and stand for as
## long as that takes. Solid to whoever walks into them, and the leash goes round them.

enum Body { SMALL, LONG, TAXI }

const SPEED := 7.5  # m/s
const CORNER := 3.4  # m/s, round a bend
const SPEED_UP := 1.9  # m/s^2
const BRAKES := 7.0  # m/s^2
const ROOM := 1.6  # m left before whoever it stops for
const LENGTH := 1.95  # m, half of one
const WIDE := 0.86  # m, half of one
const TALL := 1.5  # m
const SPINE := LENGTH - WIDE  # m, half the line its round sides keep from
const SIDE := 1.35  # m to either side of its middle that has to be clear
const STEPPING_OUT := 0.7  # s ahead it reads somebody's way into the road
const TOUCH := 0.35  # m round it, where a leash holds it
const BESIDE := 1.3  # m ahead of its middle: who is less is beside it, not before it
const NEAR := 24.0  # m from a dog or a human, farther off nobody has to look
const LEVEL := 1.4  # m, up or down, is another floor
const LOOKS := 8  # ticks from one look to the next
const GIVES_WAY := 8.0  # m before a bend into another line
const COMING := Vector2(-5.0, 20.0)  # m past that line's corner and before it, that are to be clear
const EVERY := 90.0  # m of road to a car
const OUT := 70.0  # m past the ends of the line, in the haze
const BEND := 0.97  # cosine: straighter than this is no bend
const TAXIS := 4  # one in so many

var routes: Array[PackedVector3Array] = []
var bodies := PackedByteArray()
var on := PackedByteArray()  # which route each is on
var pos := PackedVector3Array()
var facing := PackedVector3Array()
var speed := PackedFloat64Array()
## The point of its line each is past, and how far past.
var seg := PackedInt32Array()
var along := PackedFloat64Array()
## 1 while somebody or something is in its way.
var held := PackedByteArray()
## For each line, where its bend comes into another one; INF for one that gives way to none.
var _joins := PackedVector3Array()
var _ticks := 0


## The cars of `layout`, `full` of how many there usually are; null where none drive.
static func of(layout: Layout, full := 1.0) -> CarSim:
	var lines: Array[PackedVector3Array] = []
	for prefix in layout.route_names():
		if layout.anchor_kinds.get("%s_0" % prefix, "") == "car":
			var line := PackedVector3Array(layout.route(prefix))
			if line.size() > 1:
				lines.append(line)
	return CarSim.new(lines, full) if not lines.is_empty() else null


func _init(lines: Array[PackedVector3Array], full := 1.0) -> void:
	for r in lines.size():
		var line := lines[r].duplicate()
		var n := line.size()
		line[0] += (line[0] - line[1]).normalized() * OUT
		line[n - 1] += (line[n - 1] - line[n - 2]).normalized() * OUT
		routes.append(line)
		var span := long(line)
		var many := maxi(1, roundi(span / EVERY * full))
		for k in many:
			_add(r, (k + 0.37 * (r + 1)) / many * span)
	for r in lines.size():
		_joins.append(_join_of(r))


func size() -> int:
	return pos.size()


static func long(line: PackedVector3Array) -> float:
	var sum := 0.0
	for i in line.size() - 1:
		sum += line[i].distance_to(line[i + 1])
	return sum


## How far past the last of the barri it is, m.
func outside(i: int) -> float:
	var line := routes[on[i]]
	if seg[i] == 0:
		return maxf(0.0, OUT - along[i])
	if seg[i] < line.size() - 2:
		return 0.0
	return maxf(0.0, along[i] - (line[seg[i]].distance_to(line[seg[i] + 1]) - OUT))


func step(world: SimWorld, dt: float) -> void:
	_ticks += 1
	for i in pos.size():
		if (_ticks + i) % LOOKS == 0:
			held[i] = 1 if _has_to_stop(world, i) else 0
		var most := _most(i) if held[i] == 0 else 0.0
		speed[i] = move_toward(speed[i], most, (SPEED_UP if speed[i] < most else BRAKES) * dt)
		if speed[i] > 0.0:
			_go(i, speed[i] * dt)
		if outside(i) == 0.0:
			_keep_out(world, i)


func _keep_out(world: SimWorld, i: int) -> void:
	for d in world.dogs:
		if d.position.distance_squared_to(pos[i]) < LENGTH * LENGTH * 2.0:
			d.position = _kept_out(i, d.position, DogSim.RADIUS)
	for h in world.humans:
		if h.position.distance_squared_to(pos[i]) < LENGTH * LENGTH * 2.0:
			h.position = _kept_out(i, h.position, HumanSim.RADIUS)


func append_bodies(out: Array[Vector4]) -> void:
	for i in pos.size():
		for k in 3:
			var p := pos[i] + facing[i] * (SPINE * (k - 1))
			out.append(Vector4(p.x, p.y + TALL, p.z, WIDE))


func write_state(out: StreamPeerBuffer) -> void:
	for i in pos.size():
		out.put_32(seg[i])
		out.put_double(along[i])
		out.put_double(speed[i])


func _add(route: int, at: float) -> void:
	var i := pos.size()
	on.append(route)
	bodies.append(Body.TAXI if i % TAXIS == 1 else (i >> 1) % 2)
	seg.append(0)
	along.append(0.0)
	speed.append(SPEED)
	held.append(0)
	pos.append(routes[route][0])
	facing.append(Vector3.RIGHT)
	_go(i, fposmod(at, long(routes[route])))


func _go(i: int, by: float) -> void:
	var line := routes[on[i]]
	var at := along[i] + by
	var span := line[seg[i]].distance_to(line[seg[i] + 1])
	while at >= span:
		at -= span
		seg[i] = (seg[i] + 1) % (line.size() - 1)
		span = line[seg[i]].distance_to(line[seg[i] + 1])
	along[i] = at
	facing[i] = (line[seg[i] + 1] - line[seg[i]]) / span
	pos[i] = line[seg[i]] + facing[i] * at


## How fast it may go here: slowly round a bend, and slowing for one.
func _most(i: int) -> float:
	var line := routes[on[i]]
	if seg[i] + 2 >= line.size():
		return SPEED
	var next := (line[seg[i] + 2] - line[seg[i] + 1]).normalized()
	if facing[i].dot(next) > BEND:
		return SPEED
	var left := line[seg[i]].distance_to(line[seg[i] + 1]) - along[i]
	return minf(SPEED, sqrt(CORNER * CORNER + BRAKES * 0.7 * left))


func _has_to_stop(world: SimWorld, i: int) -> bool:
	var ahead := LENGTH + ROOM + speed[i] * speed[i] / (2.0 * BRAKES)
	ahead += speed[i] * SimClock.DT * LOOKS
	var here := pos[i]
	var far := (ahead + LENGTH) * (ahead + LENGTH) + SIDE * SIDE
	for k in pos.size():
		if k != i and here.distance_squared_to(pos[k]) < far and _follows(i, k, ahead + LENGTH):
			if i > k or not _follows(k, i, ahead + LENGTH):
				return true
	if _gives_way(i):
		return true
	return _anybody_near(world, pos[i]) and _somebody_on(world, i, ahead)


func _somebody_on(world: SimWorld, i: int, ahead: float) -> bool:
	for d in world.dogs:
		if _in_the_road(i, d.position, d.velocity, ahead):
			return true
	for h in world.humans:
		if _in_the_road(i, h.position, h.velocity, ahead):
			return true
	if world.crowd != null:
		for p in world.crowd.pos:
			if _before(i, p, ahead, SIDE):
				return true
	return _leash_on(world, i, ahead)


## Whether car `k` is before car `i`, or in the same place.
func _follows(i: int, k: int, ahead: float) -> bool:
	var at := _seen_from(i, pos[k])
	return at.x >= 0.0 and at.x < ahead and absf(at.y) < SIDE


## Whether it is at a bend into a line along which another one comes.
func _gives_way(i: int) -> bool:
	var join := _joins[on[i]]
	var line := routes[on[i]]
	if not is_finite(join.x) or seg[i] != 0:
		return false
	if line[0].distance_to(line[1]) - along[i] > GIVES_WAY:
		return false
	for k in pos.size():
		if on[k] != on[i]:
			var to := _seen_from(k, join)
			if to.x > COMING.x and to.x < COMING.y and absf(to.y) < SIDE:
				return true
	return false


## Where line `r` comes out of its bend, if that is on another line and its start is not.
func _join_of(r: int) -> Vector3:
	var line := routes[r]
	if line.size() > 2 and not _on_another(r, line[0]) and _on_another(r, line[line.size() - 2]):
		return line[line.size() - 2]
	return Vector3.INF


func _on_another(r: int, p: Vector3) -> bool:
	for k in routes.size():
		for n in routes[k].size() - 1 if k != r else 0:
			var near := Geometry3D.get_closest_point_to_segment(p, routes[k][n], routes[k][n + 1])
			if near.distance_to(p) < 0.1:
				return true
	return false


func _leash_on(world: SimWorld, i: int, ahead: float) -> bool:
	for rope in world.ropes:
		for p in rope.points:
			if p.y - pos[i].y < TALL:
				var at := _seen_from(i, p)
				if at.x > -LENGTH - TOUCH and at.x < ahead and absf(at.y) < WIDE + TOUCH:
					return true
	return false


func _in_the_road(i: int, p: Vector3, going: Vector3, ahead: float) -> bool:
	return _before(i, p, ahead, SIDE) or _before(i, p + going * STEPPING_OUT, ahead, SIDE)


func _before(i: int, p: Vector3, ahead: float, side: float) -> bool:
	var at := _seen_from(i, p)
	return at.x > BESIDE and at.x < ahead and absf(at.y) < side and absf(p.y - pos[i].y) < LEVEL


## `p` as m ahead of it and m to its side.
func _seen_from(i: int, p: Vector3) -> Vector2:
	var dx := p.x - pos[i].x
	var dz := p.z - pos[i].z
	var f := facing[i]
	return Vector2(dx * f.x + dz * f.z, dx * f.z - dz * f.x)


## `p`, or beside the car if that is in it.
func _kept_out(i: int, p: Vector3, radius: float) -> Vector3:
	var at := _seen_from(i, p)
	var clear := WIDE + radius
	if absf(at.y) >= clear or absf(at.x) >= LENGTH + radius or absf(p.y - pos[i].y) > LEVEL:
		return p
	var off := at - Vector2(clampf(at.x, -SPINE, SPINE), 0.0)
	var gap := off.length()
	if gap >= clear:
		return p
	var way := off / gap if gap > 1e-4 else Vector2(0.0, 1.0)
	var by := way * (clear - gap)
	var f := facing[i]
	return p + Vector3(f.x * by.x + f.z * by.y, 0.0, f.z * by.x - f.x * by.y)


static func _anybody_near(world: SimWorld, p: Vector3) -> bool:
	for d in world.dogs:
		if p.distance_squared_to(d.position) < NEAR * NEAR:
			return true
	for h in world.humans:
		if p.distance_squared_to(h.position) < NEAR * NEAR:
			return true
	return false
