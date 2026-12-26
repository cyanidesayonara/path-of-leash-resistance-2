class_name PilonaSim
extends RefCounted
## The rising bollards of the old town (docs/specs/pilones.md), after PoLR 1's
## Gòtic: sunk in the paving until the light strobes amber, then up, a row of
## posts to walk into and to wind a leash round, and down again. By the clock,
## whoever stands there. Whoever is over one as it comes up is tripped by it.

enum Phase { DOWN, STROBE, RISE, UP, SINK }

const KIND := "pilona"
## What a sim may move: these posts, and the statue El Gat gets up from.
const MOVED: Array[String] = [KIND, GatSim.STATUE]
const DOWN_TIME := 7.5  # s, nothing in the way
const STROBE_TIME := 1.6  # s: the warning
const RISE_TIME := 0.35  # s
const UP_TIME := 9.0  # s, time enough to be wound round one
const SINK_TIME := 0.9  # s
const CYCLE := DOWN_TIME + STROBE_TIME + RISE_TIME + UP_TIME + SINK_TIME
const ROUND := int(CYCLE * SimClock.HZ + 0.5)  # ticks
const SHINS := 0.12  # m past the post's side: this near, it takes them
const THROWN := 1.4  # m they stagger off it

## The row's posts, copies of the layout's: these move.
var posts: Array[Solid] = []
## Where each one's foot stands when it is up.
var feet: Array[Vector3] = []
## Per pair: times tripped, a crack each.
var hits := PackedInt32Array()
var tick := 0
var _grid: SolidGrid
var _rope: RopeObstacles
var _in_grid := PackedInt32Array()
var _in_rope := PackedInt32Array()


## The layout's solids, those of MOVED among them as copies: the
## layout is shared with the view and the next session.
static func own(solids: Array[Solid]) -> Array[Solid]:
	if not solids.any(func(s: Solid) -> bool: return s.kind.id in MOVED):
		return solids
	var out: Array[Solid] = []
	for s in solids:
		if s.kind.id in MOVED:
			out.append(Solid.make(s.id, s.kind, s.district, s.center, s.half, s.yaw))
		else:
			out.append(s)
	return out


static func none_in(solids: Array[Solid]) -> bool:
	return not solids.any(func(s: Solid) -> bool: return s.kind.id == KIND)


func _init(solids: Array[Solid], grid: SolidGrid, rope: RopeObstacles, pairs: int) -> void:
	_grid = grid
	_rope = rope
	hits.resize(pairs)
	for i in solids.size():
		var s := solids[i]
		if s.kind.id != KIND:
			continue
		posts.append(s)
		feet.append(Vector3(s.center.x, s.bottom(), s.center.z))
		_in_grid.append(i)
		_in_rope.append(rope.center.find(Vector2(s.center.x, s.center.z)))
	_stand()


func time() -> float:
	return (tick % ROUND) * SimClock.DT


func phase() -> Phase:
	var t := time()
	for k: Phase in [Phase.DOWN, Phase.STROBE, Phase.RISE, Phase.UP]:
		t -= _length(k)
		if t < 0.0:
			return k
	return Phase.SINK


## How far through the present phase it is, 0 to 1.
func share() -> float:
	var t := time()
	var now := phase()
	for k: Phase in [Phase.DOWN, Phase.STROBE, Phase.RISE, Phase.UP]:
		if k == now:
			break
		t -= _length(k)
	return clampf(t / _length(now), 0.0, 1.0)


## How far up they stand, 0 flush with the paving to 1.
func up() -> float:
	match phase():
		Phase.RISE:
			return share()
		Phase.UP:
			return 1.0
		Phase.SINK:
			return 1.0 - share()
	return 0.0


## Seconds until they come up; 0 while they are.
func until_rise() -> float:
	return maxf(DOWN_TIME + STROBE_TIME - time(), 0.0)


## Seconds until the way is clear again; 0 while it is.
func until_clear() -> float:
	return CYCLE - time() if time() >= DOWN_TIME + STROBE_TIME else 0.0


func step(world: SimWorld) -> void:
	var before := phase()
	tick += 1
	var now := phase()
	if now == Phase.RISE and before == Phase.STROBE:
		for i in world.humans.size():
			_trip(world, i)
	if now != before or now == Phase.RISE or now == Phase.SINK:
		_stand()


func write_state(out: StreamPeerBuffer) -> void:
	out.put_32(tick)
	for k in hits:
		out.put_32(k)


## Puts every post where the clock says, for bodies and for the leash.
func _stand() -> void:
	var high := up()
	for k in posts.size():
		var s := posts[k]
		s.center.y = feet[k].y + s.half.y * (2.0 * high - 1.0)
		_grid.top[_in_grid[k]] = s.top()
		_grid.bottom[_in_grid[k]] = s.bottom()
		_rope.top[_in_rope[k]] = s.top()
		_rope.bottom[_in_rope[k]] = s.bottom()


func _trip(world: SimWorld, i: int) -> void:
	var h := world.humans[i]
	for k in posts.size():
		var off := Vector3(h.position.x - feet[k].x, 0.0, h.position.z - feet[k].z)
		if off.length() > posts[k].radius() + SHINS or absf(h.position.y - feet[k].y) > 0.5:
			continue
		hits[i] += 1
		var way := off.normalized() if off.length() > 0.01 else -h.facing
		world.autopilots[i].stumble_to(h, h.position + way * THROWN)
		return


static func _length(p: Phase) -> float:
	match p:
		Phase.DOWN:
			return DOWN_TIME
		Phase.STROBE:
			return STROBE_TIME
		Phase.RISE:
			return RISE_TIME
		Phase.UP:
			return UP_TIME
	return SINK_TIME
