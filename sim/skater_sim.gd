class_name SkaterSim
extends RefCounted
## The skater of Plaça dels Àngels (docs/specs/raval.md), after PoLR 1's: up
## and down one line across the square, whoever is on it. What a leash across
## the line does depends on how high it hangs there: on the ground they roll
## over it, low and off the ground they ollie it, at a person's height it takes
## them down and the human with them. So the dog sets the bar.

enum Phase { WAIT, RIDE, OLLIE, DOWN }

const FROM := "skate_from"
const TO := "skate_to"
const WAIT_TIME := 2.6  # s at either end
const CALL_TIME := 1.1  # s of it tapping the tail: the warning
const SPEED := 4.6  # m/s
const PUSH := 7.0  # m/s^2
const LEAD := 0.95  # m before a leash they pop
const FLAT := 0.13  # m, a leash this low is rolled over
const JUMP := 0.66  # m, the highest they clear
const HANG := 0.7  # s in the air
const RISE := 0.85  # m
const DOWN_TIME := 2.4  # s
const SLIDE := 1.2  # m on from where they fell
const BODY := 0.62  # m between their middle and a human's
const DOG_AHEAD := 1.1  # m, a dog in the way is jumped too
const KNOCK := 1.4  # m a human is carried along

var from := Vector3.ZERO
var to := Vector3.ZERO
var phase := Phase.WAIT
var timer := 0.0
## m along the line from `from`, which way along it, and m/s.
var along := 0.0
var way := 1.0
var speed := 0.0
## Leashes jumped, and falls, since the start.
var jumped := 0
var falls := 0
## Per pair, the knocks its human has taken from them.
var hits := PackedInt32Array()
var _span := 1.0
var _dir := Vector3.RIGHT


func _init(ends: Array[Vector3], pairs: int) -> void:
	from = ends[0]
	to = ends[1]
	var off := to - from
	_span = maxf(off.length(), 0.1)
	_dir = off / _span
	hits.resize(pairs)


## The two ends of the line, or nothing where a layout has none.
static func ends_of(layout: Layout) -> Array[Vector3]:
	var at: Array[Vector3] = []
	if layout.anchors.has(FROM) and layout.anchors.has(TO):
		at = [layout.anchors[FROM], layout.anchors[TO]]
	return at


func position() -> Vector3:
	return from + _dir * along


## The way they ride, or wait to.
func facing() -> Vector3:
	return _dir * way


## m off the ground.
func height() -> float:
	if phase != Phase.OLLIE:
		return 0.0
	var k := timer / HANG
	return RISE * 4.0 * k * (1.0 - k)


func calling() -> bool:
	return phase == Phase.WAIT and timer >= WAIT_TIME - CALL_TIME


## Whether they are on the move or about to be: a line to keep clear of.
func coming() -> bool:
	return phase == Phase.RIDE or phase == Phase.OLLIE or calling()


## m from `p` to the line, on the ground.
func gap(p: Vector3) -> float:
	var off := Vector3(p.x - from.x, 0.0, p.z - from.z)
	var k := clampf(off.dot(_dir), 0.0, _span)
	return (off - _dir * k).length()


func step(world: SimWorld) -> void:
	timer += SimClock.DT
	match phase:
		Phase.WAIT when timer >= WAIT_TIME:
			_enter(Phase.RIDE)
			speed = 0.0
		Phase.RIDE:
			_roll()
			_look_ahead(world)
			_bump(world)
		Phase.OLLIE:
			_roll()
			_bump(world)
			if phase == Phase.OLLIE and timer >= HANG:
				_enter(Phase.RIDE)
		Phase.DOWN:
			if timer < 0.5:
				along = clampf(along + way * SLIDE * 2.0 * SimClock.DT, 0.0, _span)
			elif timer >= DOWN_TIME:
				_enter(Phase.WAIT)
	if phase == Phase.RIDE and (along <= 0.0 if way < 0.0 else along >= _span):
		way = -way
		_enter(Phase.WAIT)


func write_state(out: StreamPeerBuffer) -> void:
	out.put_u8(phase)
	out.put_double(timer)
	out.put_double(along)
	out.put_double(way)
	out.put_double(speed)
	out.put_32(jumped)
	out.put_32(falls)
	for k in hits:
		out.put_32(k)


func _enter(p: Phase) -> void:
	phase = p
	timer = 0.0


func _roll() -> void:
	speed = minf(speed + PUSH * SimClock.DT, SPEED)
	along = clampf(along + way * speed * SimClock.DT, 0.0, _span)


## The leash or the dog coming up, and what they make of it.
func _look_ahead(world: SimWorld) -> void:
	for i in world.ropes.size():
		var got := _crossing(world.ropes[i].points)
		if got.x < 0.0 or got.y <= FLAT:
			continue
		if got.y <= JUMP:
			jumped += 1
			_enter(Phase.OLLIE)
			return
		if got.x < speed * SimClock.DT * 2.0:
			_take_down(world, i)
			return
	var at := position()
	for d in world.dogs:
		var off := Vector3(d.position.x - at.x, 0.0, d.position.z - at.z)
		var ahead := off.dot(facing())
		if ahead > 0.0 and ahead < DOG_AHEAD and (off - facing() * ahead).length() < 0.45:
			_enter(Phase.OLLIE)
			return


## The nearest place a leash lies across the next LEAD of the line: (m ahead,
## m over the ground), or (-1, 0) for none.
func _crossing(points: PackedVector3Array) -> Vector2:
	var at := position()
	var f := facing()
	var best := Vector2(-1.0, 0.0)
	for k in range(1, points.size()):
		var a := points[k - 1] - at
		var b := points[k] - at
		var side_a := a.x * f.z - a.z * f.x
		var side_b := b.x * f.z - b.z * f.x
		if (side_a > 0.0) == (side_b > 0.0):
			continue
		var share := side_a / (side_a - side_b)
		var p := a.lerp(b, share)
		var ahead := p.x * f.x + p.z * f.z
		if ahead < 0.0 or ahead > LEAD:
			continue
		if best.x < 0.0 or ahead < best.x:
			best = Vector2(ahead, p.y)
	return best


func _bump(world: SimWorld) -> void:
	var at := position()
	for i in world.humans.size():
		var h := world.humans[i].position
		if Vector2(h.x - at.x, h.z - at.z).length() < BODY:
			_take_down(world, i)
			return


## Down they go, and pair i's human is carried along by it.
func _take_down(world: SimWorld, i: int) -> void:
	falls += 1
	hits[i] += 1
	_enter(Phase.DOWN)
	speed = 0.0
	var h := world.humans[i]
	world.autopilots[i].stumble_to(h, h.position + facing() * KNOCK)
