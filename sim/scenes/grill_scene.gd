class_name GrillScene
extends StreetScene
## A cook and his sardines (docs/specs/street-scenes.md): he turns his back to
## talk, looks round, and looks. Her nose at the grill behind his back long
## enough and she has one; seen there, she starts over.

enum Phase { BUSY, TURN, LOOK, SHOO, COUNT }

const BUSY := Vector2(1.8, 3.6)  # s with his back turned
const TURN := 0.7  # s, looking round: her warning
const LOOK := 2.0  # s
const SHOO := 3.0  # s he minds it, having seen her
const COUNT := 6.0  # s of counting them, one short
const NOSE := 1.25  # m from the middle of the grill
const TAKE := 0.6  # s to get one off it
const SEEN := 2.2  # m

var caught := 0
## Per pair, how far she is with it, s.
var taking := PackedFloat64Array()
var _busy := BUSY.x


func begin(world: SimWorld) -> void:
	taking.resize(world.dogs.size())


func step(world: SimWorld) -> void:
	match phase:
		Phase.BUSY when t >= _busy:
			enter(Phase.TURN)
		Phase.TURN when t >= TURN:
			enter(Phase.LOOK)
		Phase.LOOK when dog_by(world, at, SEEN) >= 0:
			_shout(world, dog_by(world, at, SEEN))
		Phase.LOOK when t >= LOOK:
			_turn_away()
		Phase.SHOO when t >= SHOO:
			_turn_away()
		Phase.COUNT when t >= COUNT:
			_turn_away()
	var unseen := phase == Phase.BUSY or phase == Phase.TURN
	for i in taking.size():
		var there := unseen and flat(world.dogs[i].position, at) <= NOSE
		taking[i] = taking[i] + SimClock.DT if there else 0.0
		if taking[i] >= TAKE:
			win(i)
			taking.fill(0.0)
			enter(Phase.COUNT)
			return


func write_state(out: StreamPeerBuffer) -> void:
	super(out)
	out.put_32(caught)
	out.put_double(_busy)
	for s in taking:
		out.put_double(s)


## Whether a dog there now would be seen, or is about to be.
func minds() -> bool:
	return phase != Phase.BUSY


func _turn_away() -> void:
	_busy = rng.range_float(BUSY.x, BUSY.y)
	enter(Phase.BUSY)


func _shout(world: SimWorld, i: int) -> void:
	caught += 1
	taking.fill(0.0)
	enter(Phase.SHOO)
	if i < world.autopilots.size():
		world.autopilots[i].look_up()
