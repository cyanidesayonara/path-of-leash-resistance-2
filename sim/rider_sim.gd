class_name RiderSim
extends RefCounted
## Who rides and runs through a barri (docs/specs/street-life.md, Passing through):
## bicycles, electric scooters, skaters and joggers, each round and round a loop of its
## own (tools/passing.py). They are no hazard (HazardSim): they stop for a dog, a human,
## a leash or anybody else in their way, and wait. Bodies the leash catches.
## The cars of the road go with them (CarSim).

enum Kind { BIKE, KICK, SKATE, JOG }

const NAMES := {"bike": Kind.BIKE, "kick": Kind.KICK, "skate": Kind.SKATE, "jog": Kind.JOG}
const SPEEDS: Dictionary[int, float] = {
	Kind.BIKE: 3.6, Kind.KICK: 3.9, Kind.SKATE: 3.3, Kind.JOG: 2.7
}  # m/s
const ROUND := 1.5  # m/s, round the end of a loop
const TURN := 1.3  # m, a piece shorter than this is part of one
const SPEED_UP := 1.4  # m/s^2
const BRAKES := 3.2  # m/s^2
const ROOM := 1.1  # m left to whoever they stop for
const SIDE := 0.75  # m to either side of them that has to be clear
const OTHERS_SIDE := 0.5  # m, for somebody passing
const LEASH_SIDE := 0.45  # m, for a leash
const LEASH_LOW := 1.5  # m over the ground: a leash higher up is ridden under
const LEVEL := 1.2  # m, up or down, is another floor
const NEAR := 14.0  # m from a dog or a human, farther off nobody has to look
const LOOKS := 4  # ticks from one look to the next
const RADIUS := 0.3  # m
const HEIGHT := 1.7  # m
const SPREAD := 0.618  # of a loop, from where one starts to where the next does

var kinds := PackedByteArray()
var routes: Array[PackedVector3Array] = []
var pos := PackedVector3Array()
var facing := PackedVector3Array()
var speed := PackedFloat64Array()
## The point of its loop each is past, and how far past.
var seg := PackedInt32Array()
var along := PackedFloat64Array()
## 1 while somebody is in the way.
var held := PackedByteArray()
var cars: CarSim  # null where none drive
var _ticks := 0


static func routes_of(layout: Layout) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for prefix in layout.route_names():
		if layout.anchor_kinds.get("%s_0" % prefix, "") != "ride":
			continue
		var what := prefix.trim_prefix("crowd_ride_").get_slice("_", 0)
		var loop := PackedVector3Array(layout.route(prefix))
		if loop.size() > 2 and NAMES.has(what):
			out.append({"kind": NAMES[what], "route": loop})
	return out


func _init(defs: Array[Dictionary], p_cars: CarSim = null) -> void:
	cars = p_cars
	for i in defs.size():
		var kind: int = defs[i]["kind"]
		var loop: PackedVector3Array = defs[i]["route"]
		kinds.append(kind)
		routes.append(loop)
		held.append(0)
		speed.append(SPEEDS[kind])
		seg.append(0)
		along.append(0.0)
		pos.append(loop[0])
		facing.append(Vector3.RIGHT)
		_go(i, fposmod(SPREAD * (i + 1), 1.0) * long(loop))


static func long(loop: PackedVector3Array) -> float:
	var sum := 0.0
	for i in loop.size():
		sum += loop[i].distance_to(loop[(i + 1) % loop.size()])
	return sum


func size() -> int:
	return kinds.size()


func step(world: SimWorld, dt: float) -> void:
	_ticks += 1
	for i in kinds.size():
		if (_ticks + i) % LOOKS == 0:
			held[i] = 1 if _in_the_way(world, i) else 0
		var most := _most(i) if held[i] == 0 else 0.0
		var by := SPEED_UP if speed[i] < most else BRAKES
		speed[i] = move_toward(speed[i], most, by * dt)
		if speed[i] > 0.0:
			_go(i, speed[i] * dt)
	if cars != null:
		cars.step(world, dt)


func append_bodies(out: Array[Vector4]) -> void:
	for p in pos:
		out.append(Vector4(p.x, p.y + HEIGHT, p.z, RADIUS))
	if cars != null:
		cars.append_bodies(out)


func write_state(out: StreamPeerBuffer) -> void:
	for i in kinds.size():
		out.put_32(seg[i])
		out.put_double(along[i])
		out.put_double(speed[i])
	if cars != null:
		cars.write_state(out)


## How fast it may go here: slowly round an end, and slowing for one.
func _most(i: int) -> float:
	var top := SPEEDS[kinds[i]]
	var loop := routes[i]
	var n := loop.size()
	var a := loop[seg[i]]
	var b := loop[(seg[i] + 1) % n]
	var span := a.distance_to(b)
	if span < TURN:
		return minf(top, ROUND)
	if b.distance_to(loop[(seg[i] + 2) % n]) >= TURN:
		return top
	return minf(top, sqrt(ROUND * ROUND + 2.0 * BRAKES * 0.6 * (span - along[i])))


func _go(i: int, by: float) -> void:
	var loop := routes[i]
	var n := loop.size()
	var at := along[i] + by
	var a := loop[seg[i]]
	var b := loop[(seg[i] + 1) % n]
	var span := a.distance_to(b)
	while at >= span:
		at -= span
		seg[i] = (seg[i] + 1) % n
		a = b
		b = loop[(seg[i] + 1) % n]
		span = a.distance_to(b)
	along[i] = at
	facing[i] = (b - a) / span
	pos[i] = a + facing[i] * at


func _in_the_way(world: SimWorld, i: int) -> bool:
	if not _anybody_near(world, pos[i]):
		return false
	var ahead := ROOM + speed[i] * speed[i] / (2.0 * BRAKES) + speed[i] * SimClock.DT * LOOKS
	for d in world.dogs:
		if _meets(i, d.position, ahead + DogSim.RADIUS, SIDE):
			return true
	for h in world.humans:
		if _meets(i, h.position, ahead + HumanSim.RADIUS, SIDE):
			return true
	return _leash_ahead(world, i, ahead) or _stranger_ahead(world, i, ahead)


static func _anybody_near(world: SimWorld, p: Vector3) -> bool:
	for d in world.dogs:
		if p.distance_squared_to(d.position) < NEAR * NEAR:
			return true
	for h in world.humans:
		if p.distance_squared_to(h.position) < NEAR * NEAR:
			return true
	return false


func _leash_ahead(world: SimWorld, i: int, ahead: float) -> bool:
	for rope in world.ropes:
		for p in rope.points:
			if p.y - pos[i].y < LEASH_LOW and _meets(i, p, ahead, LEASH_SIDE):
				return true
	return false


func _stranger_ahead(world: SimWorld, i: int, ahead: float) -> bool:
	if world.crowd != null:
		for p in world.crowd.pos:
			if _meets(i, p, ahead, OTHERS_SIDE):
				return true
	for k in i:
		if _meets(i, pos[k], ahead, OTHERS_SIDE):
			return true
	return false


func _meets(i: int, p: Vector3, ahead: float, side: float) -> bool:
	var dx := p.x - pos[i].x
	var dz := p.z - pos[i].z
	var f := facing[i]
	var on := dx * f.x + dz * f.z
	if on < 0.0 or on > ahead:
		return false
	return absf(dx * f.z - dz * f.x) < side and absf(p.y - pos[i].y) < LEVEL + 0.4
