class_name BuryScene
extends StreetScene
## A father asleep on the sand and a child with a plan
## (docs/specs/street-scenes.md): each heap of sand a dog digs lands on him,
## until there is only a head and ten toes.

enum Phase { ASLEEP, COVERED, AWAKE }

const HEAP := "sand_heap"  # the kind of each, a spot to dig
const ROUND := 4.0  # m from him, whose they are
const WAKES := 1.2  # s after the last of it

## The heaps, as DogBusiness has them.
var heaps: Array[int] = []
## Those on him by now, in the order they were dug.
var on_him: Array[int] = []


func begin(world: SimWorld) -> void:
	for k in world.business.spots.size():
		var s := world.business.spots[k]
		if s.kind.id == HEAP and flat(s.center, at) < ROUND:
			heaps.append(k)


func step(world: SimWorld) -> void:
	match phase:
		Phase.ASLEEP:
			for k in heaps:
				var who := -1 if k in on_him else digger(world.business, k)
				if who < 0:
					continue
				on_him.append(k)
				t = 0.0
				if on_him.size() == heaps.size():
					win(who)
					enter(Phase.COVERED)
		Phase.COVERED when t >= WAKES:
			enter(Phase.AWAKE)


func write_state(out: StreamPeerBuffer) -> void:
	super(out)
	for k in on_him:
		out.put_32(k)


## The pair whose dog dug heap `k`, or -1.
static func digger(b: DogBusiness, k: int) -> int:
	for i in b.done.size():
		if b.done[i][k] & DogBusiness.Act.DIG != 0:
			return i
	return -1
