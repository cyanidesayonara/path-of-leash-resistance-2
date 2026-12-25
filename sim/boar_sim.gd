class_name BoarSim
extends RefCounted
## The boars of Collserola (docs/specs/collserola.md): a sow and her four young
## nose to tail on a round between the bins and the oaks. Come too near and she
## stops, faces you and snorts; then she charges once, in a straight line. A
## bark calls it off, a taut leash across her line sits her down, and a step to
## the side is enough. A human she reaches is bowled over.

enum Phase { ROAM, SNORT, CHARGE, DAZED, BACK, FLEE }

const PREFIX := "boar_"
const YOUNG := 4
const FILE := 1.05  # m along the round from one to the next
const WALK := 0.9  # m/s
const WALK_TIME := 5.0  # s on the move, then they root about
const ROOT_TIME := 3.0  # s
const NOTICE := 4.6  # m
const SNORT_TIME := 1.4  # s: the warning
const AIM_TIME := 0.35  # s before she goes, when her line is set
const SPEED := 6.2  # m/s
const RUN := 9.0  # m, how far she charges
const WIDE := 0.75  # m from her middle: what she reaches, with their radius
const RADIUS := 0.42  # m, against walls and trees
const TALL := 0.8  # m
const DAZED_TIME := 2.6  # s
const BACK_SPEED := 2.4  # m/s
const FLEE_SPEED := 3.6  # m/s, along the round
const FLEE_TIME := 3.5  # s
const CALM_TIME := 7.0  # s before she minds anybody again
const BARK := 8.0  # m
const TAUT := 0.9  # of its length, for a leash to trip her
const CLEAR := 0.9  # m of leash by either end that does not
const THROWN := 2.4  # m

var phase := Phase.ROAM
var phase_ticks := 0
## The sow, and which way she looks.
var pos := Vector3.ZERO
var facing := Vector3.FORWARD
## How far along the round she is, m.
var along := 0.0
var length := 0.0
## Per pair: times bowled over, a crack each.
var hits := PackedInt32Array()
## Charges that came to nothing: barked off, tripped, stepped out of.
var seen_off := 0
var barked := 0
var tripped := 0
## The human she is after.
var prey := 0
var _round: Array[Vector3] = []
var _marks := PackedFloat64Array()
var _line := Vector3.ZERO
var _run := 0.0
var _calm := 0.0
var _hit := false
var _woofs := PackedInt32Array()


func _init(p_round: Array[Vector3], pairs: int) -> void:
	_round = p_round
	for k in _round.size():
		_marks.append(length)
		length += _round[k].distance_to(_round[(k + 1) % _round.size()])
	pos = at(0.0)
	facing = _way(0.0)
	hits.resize(pairs)
	_woofs.resize(pairs)


## The corners of their round, in order; empty where a layout has none.
static func round_of(layout: Layout) -> Array[Vector3]:
	var out: Array[Vector3] = []
	while layout.anchors.has(PREFIX + str(out.size())):
		out.append(layout.anchors[PREFIX + str(out.size())])
	if out.size() < 3:
		out.clear()
	return out


## The round, `s` metres along; it closes on itself.
func at(s: float) -> Vector3:
	var on := fposmod(s, length)
	var k := _leg(on)
	var a := _round[k]
	return a.move_toward(_round[(k + 1) % _round.size()], on - _marks[k])


## Where young one `k` stands: in file behind where the sow left the round.
func young(k: int) -> Vector3:
	return at(along - FILE * (k + 1))


func young_facing(k: int) -> Vector3:
	return _way(along - FILE * (k + 1))


## They stand and root about: the sow at the bins, the young where they are.
func rooting() -> bool:
	return (
		phase == Phase.ROAM and fmod(phase_ticks * SimClock.DT, WALK_TIME + ROOT_TIME) > WALK_TIME
	)


## Whether she has somebody in her eye, or is on her way.
func minds() -> bool:
	return phase in [Phase.SNORT, Phase.CHARGE]


static func length_of(p: Phase) -> float:
	match p:
		Phase.SNORT:
			return SNORT_TIME
		Phase.DAZED:
			return DAZED_TIME
		Phase.FLEE:
			return FLEE_TIME
	return INF


func share() -> float:
	return minf(phase_ticks * SimClock.DT / length_of(phase), 1.0)


## Her line, on the ground: from where she stands to where it ends.
func line() -> Vector3:
	return _line * maxf(RUN - _run, 0.0)


func step(world: SimWorld) -> void:
	phase_ticks += 1
	_calm = maxf(0.0, _calm - SimClock.DT)
	var heard := _barked(world)
	match phase:
		Phase.ROAM:
			if not rooting():
				along = fposmod(along + WALK * SimClock.DT, length)
			_keep_file()
			if _calm <= 0.0:
				_notice(world)
		Phase.SNORT:
			if phase_ticks * SimClock.DT < SNORT_TIME - AIM_TIME:
				_aim(world.humans[prey].position)
			if heard:
				barked += 1
				seen_off += 1
				_enter(Phase.FLEE)
			elif share() >= 1.0:
				_enter(Phase.CHARGE)
		Phase.CHARGE:
			_charge(world)
		Phase.DAZED:
			if share() >= 1.0:
				_enter(Phase.BACK)
		Phase.BACK:
			var home := at(along)
			facing = _turned(home - pos)
			pos = pos.move_toward(home, BACK_SPEED * SimClock.DT)
			if pos.distance_to(home) < 0.02:
				_calm = CALM_TIME
				_enter(Phase.ROAM)
		Phase.FLEE:
			along = fposmod(along + FLEE_SPEED * SimClock.DT, length)
			_keep_file()
			if share() >= 1.0:
				_calm = CALM_TIME
				_enter(Phase.ROAM)


func write_state(out: StreamPeerBuffer) -> void:
	out.put_u8(phase)
	out.put_32(phase_ticks)
	out.put_32(seen_off)
	out.put_32(barked)
	out.put_32(tripped)
	out.put_u8(prey)
	out.put_u8(1 if _hit else 0)
	for k in hits:
		out.put_32(k)
	for v: Vector3 in [pos, facing, _line]:
		out.put_double(v.x)
		out.put_double(v.y)
		out.put_double(v.z)
	for f: float in [along, _run, _calm]:
		out.put_double(f)


func _enter(p: Phase) -> void:
	phase = p
	phase_ticks = 0
	if p == Phase.CHARGE:
		_run = 0.0
		_hit = false


func _keep_file() -> void:
	pos = at(along)
	facing = _turned(_way(along))


func _notice(world: SimWorld) -> void:
	var near := NOTICE
	var who := -1
	for i in world.humans.size():
		for body: Vector3 in [world.humans[i].position, world.dogs[i].position]:
			var gap := _flat(body - pos).length()
			if gap < near and absf(body.y - pos.y) < 1.0:
				near = gap
				who = i
	if who >= 0:
		prey = who
		_aim(world.humans[who].position)
		_enter(Phase.SNORT)


func _aim(to: Vector3) -> void:
	var off := Vector3(to.x - pos.x, 0.0, to.z - pos.z)
	if off.length() > 0.05:
		_line = off.normalized()
	facing = _turned(_line)


func _charge(world: SimWorld) -> void:
	var from := pos
	var want := pos + _line * (SPEED * SimClock.DT)
	pos = Collide.push_out_near(world.solid_grid, want, RADIUS, TALL)
	pos.y = from.y
	_run += SPEED * SimClock.DT
	facing = _line
	for i in world.ropes.size():
		if _over_leash(world, i, from):
			tripped += 1
			seen_off += 0 if _hit else 1
			_enter(Phase.DAZED)
			return
	for i in world.humans.size():
		if not _hit and _flat(world.humans[i].position - pos).length() < WIDE:
			_bowl(world, i)
	var stopped := _flat(pos - want).length() > SPEED * SimClock.DT * 0.6
	if stopped or _run >= RUN:
		seen_off += 0 if _hit else 1
		_enter(Phase.DAZED if stopped else Phase.BACK)


## A leash pulled tight at the height of her shins.
func _over_leash(world: SimWorld, i: int, from: Vector3) -> bool:
	var rope := world.ropes[i]
	if rope.stretch < TAUT:
		return false
	var a := _flat(world.dogs[i].position)
	var b := _flat(world.humans[i].position)
	var hit: Variant = Geometry2D.segment_intersects_segment(
		_flat(from), _flat(pos) + _flat(_line) * RADIUS, a, b
	)
	if typeof(hit) != TYPE_VECTOR2:
		return false
	var where: Vector2 = hit
	return where.distance_to(a) > CLEAR and where.distance_to(b) > CLEAR


func _bowl(world: SimWorld, i: int) -> void:
	_hit = true
	hits[i] += 1
	var h := world.humans[i]
	var off := Vector3(h.position.x - pos.x, 0.0, h.position.z - pos.z)
	var side := off - _line * off.dot(_line)
	var way := side.normalized() if side.length() > 0.01 else Vector3(-_line.z, 0.0, _line.x)
	world.autopilots[i].stumble_to(h, h.position + (way + _line * 0.6).normalized() * THROWN)


func _barked(world: SimWorld) -> bool:
	var heard := false
	for i in world.dogs.size():
		var woofs := world.dogs[i].woofs
		if woofs != _woofs[i] and _flat(world.dogs[i].position - pos).length() < BARK:
			heard = true
		_woofs[i] = woofs
	return heard


func _leg(on: float) -> int:
	for k in range(_marks.size() - 1, 0, -1):
		if on >= _marks[k]:
			return k
	return 0


func _way(s: float) -> Vector3:
	var k := _leg(fposmod(s, length))
	return (_round[(k + 1) % _round.size()] - _round[k]).normalized()


## `to`, but no faster than she can turn.
func _turned(to: Vector3) -> Vector3:
	var flat := Vector3(to.x, 0.0, to.z)
	if flat.length() < 0.001:
		return facing
	var next := facing.lerp(flat.normalized(), 0.06)
	return next.normalized() if next.length() > 0.05 else flat.normalized()


static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)
