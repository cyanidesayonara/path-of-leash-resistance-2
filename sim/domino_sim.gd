class_name DominoSim
extends RefCounted
## The domino tables of Santa Coloma (docs/specs/santa-coloma.md), after PoLR
## 1's: somebody comes near, an elder holds up the winning tile ("Capicua!")
## and slams it down. A human within reach of the slam starts back and the
## phone takes a knock. Held off or hurried past, they never notice: that is
## the dog's save.

enum State { PLAYING, RAISED, SLAMMED }

const KIND := "domino_table"
const NOTICE := 5.0  # m from a table's middle, a human this near is played to
const REACH := 2.6  # m from its middle, the slam is felt
const RAISE_TIME := 3.0  # s the tile is held up: the warning
const REST := 9.0  # s of shuffling before the next one
const BACK := 2.4  # m they start back

## Each table's middle, on its ground.
var tables: Array[Vector3] = []
var state := PackedInt32Array()
var state_t := PackedFloat64Array()  # s in this state
## Per pair, how often a slam has caught their human: a crack each.
var knocks := PackedInt32Array()
## Slams held up for somebody that caught nobody.
var saves := 0


func _init(at: Array[Vector3], pairs: int) -> void:
	tables = at
	state.resize(at.size())
	state_t.resize(at.size())
	knocks.resize(pairs)


static func tables_of(layout: Layout) -> Array[Vector3]:
	var at: Array[Vector3] = []
	for s in layout.solids:
		if s.kind.id == KIND:
			at.append(Vector3(s.center.x, s.bottom(), s.center.z))
	return at


## How far through holding the tile up table `i` is, 0 to 1; 0 when it is not.
func raised(i: int) -> float:
	return minf(state_t[i] / RAISE_TIME, 1.0) if state[i] == State.RAISED else 0.0


## On the ground, from `p` to the middle of table `i`; INF from another level.
func gap(i: int, p: Vector3) -> float:
	var off := p - tables[i]
	return Vector2(off.x, off.z).length() if absf(off.y) < 1.0 else INF


func step(world: SimWorld, dt: float) -> void:
	for i in tables.size():
		state_t[i] += dt
		match state[i]:
			State.PLAYING:
				for h in world.humans:
					if gap(i, h.position) < NOTICE:
						_enter(i, State.RAISED)
						break
			State.RAISED:
				if state_t[i] >= RAISE_TIME:
					_slam(world, i)
					_enter(i, State.SLAMMED)
			State.SLAMMED:
				if state_t[i] >= REST:
					_enter(i, State.PLAYING)


func write_state(out: StreamPeerBuffer) -> void:
	out.put_32(saves)
	for i in tables.size():
		out.put_u8(state[i])
		out.put_double(state_t[i])
	for k in knocks:
		out.put_32(k)


## Whoever is in reach starts back from the table.
func _slam(world: SimWorld, i: int) -> void:
	var caught := false
	for h in world.humans.size():
		var human := world.humans[h]
		if gap(i, human.position) >= REACH:
			continue
		caught = true
		knocks[h] += 1
		var off := human.position - tables[i]
		var away := Vector3(off.x, 0.0, off.z)
		away = away.normalized() if away.length() > 0.01 else -human.facing
		world.autopilots[h].stumble_to(human, human.position + away * BACK)
	saves += 0 if caught else 1


func _enter(i: int, s: State) -> void:
	state[i] = s
	state_t[i] = 0.0
