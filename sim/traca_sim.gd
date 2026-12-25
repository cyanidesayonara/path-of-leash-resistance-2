class_name TracaSim
extends RefCounted
## A traca: a string of firecrackers hung across the street from balcony to
## balcony (docs/specs/badalona.md), after PoLR 1's. A human who comes near
## lights the fuse; it fizzes, then the bangs run along the string. A human
## under it while it pops drops back and the phone takes a knock. Held back
## until the smoke clears, they never notice: that is the dog's save.

enum State { HUNG, FUSE, POP, SPENT }

const WEST := "traca_west"
const EAST := "traca_east"
const NOTICE := 5.6  # m from the string, a human this near lights it
const FUSE_TIME := 2.2  # s it fizzes first: the warning
const POP_TIME := 2.0  # s the bangs take to cross the street
const REACH := 1.5  # m from the string while it pops
const REST := 20.0  # s until a neighbor has hung another
const REHANG_CLEAR := 9.0  # m, and only with nobody this near

var from := Vector3.ZERO
var to := Vector3.ZERO
var state: State = State.HUNG
var state_t := 0.0  # s in this state
## Per pair, how often it has gone off over their human: a crack each.
var knocks := PackedInt32Array()
## Strings that went off with nobody under them, having been lit.
var saves := 0
var _knocked := false


func _init(ends: Array[Vector3], pairs: int) -> void:
	from = ends[0]
	to = ends[1]
	knocks.resize(pairs)


## The string's two ends, or nothing where a layout has none. Not a numbered
## route: nobody walks it, so no audit should either.
static func ends_of(layout: Layout) -> Array[Vector3]:
	var ends: Array[Vector3] = []
	if layout.anchors.has(WEST) and layout.anchors.has(EAST):
		ends = [layout.anchors[WEST], layout.anchors[EAST]]
	return ends


func lit() -> bool:
	return state == State.FUSE or state == State.POP


## How far through its present state it is, 0 to 1.
func share() -> float:
	match state:
		State.FUSE:
			return minf(state_t / FUSE_TIME, 1.0)
		State.POP:
			return minf(state_t / POP_TIME, 1.0)
		State.SPENT:
			return minf(state_t / REST, 1.0)
	return 0.0


## On the ground, from `p` to the nearest point under the string.
func gap(p: Vector3) -> float:
	var way := Vector2(to.x - from.x, to.z - from.z)
	var off := Vector2(p.x - from.x, p.z - from.z)
	var along := clampf(off.dot(way) / way.length_squared(), 0.0, 1.0)
	return (off - way * along).length()


func step(world: SimWorld, dt: float) -> void:
	state_t += dt
	match state:
		State.HUNG:
			if _nearest(world) < NOTICE:
				_enter(State.FUSE)
		State.FUSE:
			if state_t >= FUSE_TIME:
				_knocked = false
				_enter(State.POP)
		State.POP:
			for i in world.humans.size():
				if not _knocked and gap(world.humans[i].position) < REACH:
					_startle(world, i)
			if state_t >= POP_TIME:
				saves += 0 if _knocked else 1
				_enter(State.SPENT)
		State.SPENT:
			if state_t >= REST and _nearest(world) > REHANG_CLEAR:
				_enter(State.HUNG)


func write_state(out: StreamPeerBuffer) -> void:
	out.put_u8(state)
	out.put_double(state_t)
	out.put_32(saves)
	out.put_u8(1 if _knocked else 0)
	for k in knocks:
		out.put_32(k)


## They start back from the noise, the way they came.
func _startle(world: SimWorld, i: int) -> void:
	_knocked = true
	knocks[i] += 1
	var h := world.humans[i]
	var back := -h.facing
	world.autopilots[i].stumble_to(h, h.position + Vector3(back.x, 0.0, back.z) * REACH * 2.0)


func _nearest(world: SimWorld) -> float:
	var best := INF
	for h in world.humans:
		best = minf(best, gap(h.position))
	return best


func _enter(s: State) -> void:
	state = s
	state_t = 0.0
