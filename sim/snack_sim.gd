class_name SnackSim
extends RefCounted
## Food dropped in the street (docs/specs/street-life.md, Things to eat): a dog
## that gets her nose to it eats it, once, and it is a trick in her pair's
## combo (ComboSim). Steps after the dogs move; in the hash.

## The anchor kind; its label is which food (FOODS).
const KIND := "snack"
const FOODS: Array[String] = ["kebab", "croissant", "pizza", "churros", "sandwich", "croquettes"]
## How near the dog's centre comes to get her mouth to it.
const REACH := 0.45  # m
## Food on another floor than hers is out of reach.
const FLOOR := 0.5  # m

var spots: Array[Vector3] = []
var foods: Array[String] = []
## Per spot: 0 while it lies there, else 1 + the dog who had it.
var eaten := PackedByteArray()
## Per dog: how many she has had.
var had := PackedInt32Array()


func _init(layout: Layout, dogs: int) -> void:
	var ids: Array[String] = []
	for id: String in layout.anchor_kinds:
		if layout.anchor_kinds[id] == KIND:
			ids.append(id)
	ids.sort()
	for id in ids:
		spots.append(layout.anchor(id))
		foods.append(layout.anchor_labels[id])
	eaten.resize(spots.size())
	had.resize(dogs)


func step(dogs: Array[DogSim]) -> void:
	for k in spots.size():
		if eaten[k] != 0:
			continue
		for i in dogs.size():
			var d := dogs[i].position - spots[k]
			if absf(d.y) < FLOOR and d.x * d.x + d.z * d.z < REACH * REACH:
				eaten[k] = 1 + i
				had[i] += 1
				break


func write_state(out: StreamPeerBuffer) -> void:
	out.put_data(eaten)
	for n in had:
		out.put_32(n)
