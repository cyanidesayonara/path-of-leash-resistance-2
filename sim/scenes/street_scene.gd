class_name StreetScene
extends RefCounted
## One small scene in the street (docs/specs/street-scenes.md): people busy
## with something of their own, and one thing a dog can do to it. Each kind
## extends this with its phases; StreetScenes holds the ones a layout has.

## Where it is, and its named places (StreetScenes.NEEDS).
var at := Vector3.ZERO
var places: Dictionary[String, Vector3] = {}
## The phase it is in, the kind's own enum, and s since it began.
var phase := 0
var t := 0.0
## Times a dog did what it is for, and which pair's did last.
var wins := 0
var by := -1
## Per pair, the times theirs did (ComboSim).
var won := PackedInt32Array()
## Food she had out of it that was no help, per pair: a SNACK.
var ate := PackedInt32Array()
var rng: SimRng


func begin(_world: SimWorld) -> void:
	pass


func step(_world: SimWorld) -> void:
	pass


func write_state(out: StreamPeerBuffer) -> void:
	out.put_u8(phase)
	out.put_double(t)
	out.put_32(wins)
	out.put_32(by)
	out.put_64(rng.get_state())


func enter(p: int) -> void:
	phase = p
	t = 0.0


func win(pair: int) -> void:
	wins += 1
	by = pair
	won[pair] += 1


## The pair whose dog is nearest `p` and within `reach` of it, or -1.
static func dog_by(world: SimWorld, p: Vector3, reach: float) -> int:
	var best := -1
	var least := reach
	for i in world.dogs.size():
		var far := flat(world.dogs[i].position, p)
		if far <= least:
			best = i
			least = far
	return best


static func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
