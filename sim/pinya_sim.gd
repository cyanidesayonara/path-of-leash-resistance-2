class_name PinyaSim
extends RefCounted
## The castell under the cathedral of Tarragona (docs/specs/tarragona.md), after
## PoLR 1's walk 47: a colla rehearses by the clock, whoever comes. When the
## gralla calls they run in from every side and close the pinya, and a human
## who dawdles on their ground is swept up in it, both hands wanted and the
## phone in one of them. Then the tower goes up. A dog among all those legs
## comes out in the colla's spotted kerchief.

enum Phase { REST, CALL, CLOSE, CLIMB, CROWN, DOWN, OPEN }

const AT := "pinya_0"
const REST_TIME := 8.0  # s, they stand about in twos and threes
const CALL_TIME := 2.0  # s the gralla plays and the drum rolls: the warning
const CLOSE_TIME := 1.5  # s they run in
const CLIMB_TIME := 3.6  # s
const CROWN_TIME := 1.8  # s, the enxaneta's hand is up
const DOWN_TIME := 2.2  # s
const OPEN_TIME := 1.9  # s they stroll off again
const TIMES: Array[float] = [
	REST_TIME, CALL_TIME, CLOSE_TIME, CLIMB_TIME, CROWN_TIME, DOWN_TIME, OPEN_TIME
]
const CYCLE := 21.0  # s
const ROUND := int(CYCLE * SimClock.HZ + 0.5)  # ticks
const REACH := 6.4  # m from the middle: the ground they run in over
const CORE := 2.7  # m, the pinya once it has closed
const AROUND := 11.5  # m, the square and the lane beside it, wall to wall
const PAST := 8.0  # m between where a human came into that and left it: past them
const BACK_OFF := 2.6  # m they are handed out of it
const KERCHIEF := 24.0  # s she wears it
const BUMP_SPEED := 2.5  # m/s, a dog this fast among the legs sways the tower
const SWAY := 1.4  # s

var middle := Vector3.ZERO
## Per pair: times swept up, a crack each, and how long the dog still wears
## the kerchief, s.
var hits := PackedInt32Array()
var kerchief := PackedFloat32Array()
## Times a human got past them and was not swept up.
var clean := 0
## s of sway left in the tower.
var sway := 0.0
var tick := 0
var _hit := false
## Per pair: whether the human is about there, and where they came in.
var _on := PackedByteArray()
var _came := PackedVector2Array()


func _init(p_middle: Vector3, pairs: int) -> void:
	middle = p_middle
	hits.resize(pairs)
	kerchief.resize(pairs)
	_on.resize(pairs)
	_came.resize(pairs)


## Where the tower stands: one spot, or none where a layout has no colla.
static func spot_of(layout: Layout) -> Array[Vector3]:
	if layout.anchors.has(AT):
		return [layout.anchors[AT]]
	return []


## Seconds into its round.
func time() -> float:
	return (tick % ROUND) * SimClock.DT


func phase() -> Phase:
	var t := time()
	for k in TIMES.size():
		if t < TIMES[k]:
			return k as Phase
		t -= TIMES[k]
	return Phase.OPEN


## How far through the present phase it is, 0 to 1.
func share() -> float:
	var t := time()
	for k in TIMES.size():
		if t < TIMES[k]:
			return t / TIMES[k]
		t -= TIMES[k]
	return 1.0


## Whether the pinya stands packed round the tower's foot.
func standing() -> bool:
	return phase() in [Phase.CLIMB, Phase.CROWN, Phase.DOWN]


## How high the tower stands, 0 to 1.
func height() -> float:
	match phase():
		Phase.CLIMB:
			return share()
		Phase.CROWN:
			return 1.0
		Phase.DOWN:
			return 1.0 - share()
	return 0.0


## Seconds until they next run in; 0 while they do.
func until_close() -> float:
	var t := time()
	if t < REST_TIME + CALL_TIME:
		return REST_TIME + CALL_TIME - t
	if t < REST_TIME + CALL_TIME + CLOSE_TIME:
		return 0.0
	return CYCLE - t + REST_TIME + CALL_TIME


## How far outside their ground `p` is, m; 0 on it.
func gap(p: Vector3) -> float:
	return maxf(_off(p) - REACH, 0.0)


func step(world: SimWorld) -> void:
	tick += 1
	var now := phase()
	sway = maxf(sway - SimClock.DT, 0.0)
	for i in kerchief.size():
		kerchief[i] = maxf(kerchief[i] - SimClock.DT, 0.0)
	if now == Phase.CALL:
		_hit = false
	for i in world.humans.size():
		_pass(i, world.humans[i].position)
	var running := now == Phase.CLOSE
	if not running and not standing():
		return
	for i in world.dogs.size():
		var d := world.dogs[i]
		if _off(d.position) > CORE:
			continue
		kerchief[i] = KERCHIEF
		if not running and Vector2(d.velocity.x, d.velocity.z).length() > BUMP_SPEED:
			sway = SWAY
	for i in world.humans.size():
		var off := _off(world.humans[i].position)
		if not _hit and off < (REACH if running else CORE):
			_swept_up(world, i)


func write_state(out: StreamPeerBuffer) -> void:
	out.put_32(tick)
	out.put_32(clean)
	out.put_double(sway)
	out.put_u8(1 if _hit else 0)
	for i in _on.size():
		out.put_u8(_on[i])
		out.put_double(_came[i].x)
		out.put_double(_came[i].y)
	for k in hits:
		out.put_32(k)
	for s in kerchief:
		out.put_double(s)


## Follows a human past: in at one side of the square and out at another, never
## swept up between.
func _pass(i: int, p: Vector3) -> void:
	var here := Vector2(p.x, p.z)
	var on := _off(p) < AROUND
	if on and _on[i] == 0:
		_came[i] = here
	elif not on and _on[i] == 1 and here.distance_to(_came[i]) > PAST:
		clean += 1
	if on and _on[i] == 0:
		_on[i] = 1
	elif not on:
		_on[i] = 0


## Passed out over the edge of it, hands first.
func _swept_up(world: SimWorld, i: int) -> void:
	_hit = true
	hits[i] += 1
	_on[i] = 2  # this time past no longer counts
	var h := world.humans[i]
	var out := Vector3(h.position.x - middle.x, 0.0, h.position.z - middle.z)
	out = out.normalized() if out.length_squared() > 1e-6 else Vector3.FORWARD
	world.autopilots[i].stumble_to(h, h.position + out * BACK_OFF)


func _off(p: Vector3) -> float:
	return Vector2(p.x - middle.x, p.z - middle.z).length()
