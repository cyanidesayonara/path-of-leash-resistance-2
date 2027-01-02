class_name PhotoScene
extends StreetScene
## A couple and a phone on a tripod (docs/specs/street-scenes.md): they take
## their places, it counts, it goes off, they look at it. A dog in front of it
## or behind them at the flash is in the picture for good.

enum Phase { PLACES, COUNT, LOOK }

const PLACES := 2.0  # s
const BEEPS := 3
const COUNT := 3.0  # s
const LOOK := 3.0  # s
const CLOSE := 0.5  # m, nearer the phone than this is under it
const BEHIND := 2.5  # m past them, still in it
const SLOPE := 0.34  # m to either side for each m off: its angle
const SIDE := 0.25  # m more, for the breadth of a dog

var taken := 0
## The pair in the last one, -1 for nobody, and whether the human was too.
var bomber := -1
var human_too := false


func step(world: SimWorld) -> void:
	match phase:
		Phase.PLACES when t >= PLACES:
			enter(Phase.COUNT)
		Phase.COUNT when t >= COUNT:
			_flash(world)
		Phase.LOOK when t >= LOOK:
			enter(Phase.PLACES)


func write_state(out: StreamPeerBuffer) -> void:
	super(out)
	out.put_32(taken)
	out.put_32(bomber)


## Whether `p` is in the picture.
func in_it(p: Vector3) -> bool:
	var lens := places["phone"]
	var way := Vector2(at.x - lens.x, at.z - lens.z)
	var off := Vector2(p.x - lens.x, p.z - lens.z)
	var along := off.dot(way.normalized())
	if along < CLOSE or along > way.length() + BEHIND:
		return false
	return absf(off.cross(way.normalized())) <= SIDE + SLOPE * along


func _flash(world: SimWorld) -> void:
	taken += 1
	bomber = -1
	human_too = false
	for i in world.dogs.size():
		if in_it(world.dogs[i].position):
			bomber = i
			human_too = i < world.humans.size() and in_it(world.humans[i].position)
			win(i)
			break
	enter(Phase.LOOK)
