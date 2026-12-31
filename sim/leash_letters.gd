class_name LeashLettersSim
extends RefCounted
## Floating L-E-A-S-H letters placed along fun leash-trick lines (backlog 90).
## Either the dog or a whirling/flung human can scoop a letter up. Completing
## all letters awards the L-E-A-S-H combo trick and satisfies MissionGoal.Kind.LETTERS.

const KIND := "letter"
const ORDER: Array[String] = ["L", "E", "A", "S", "H"]
const REACH := 1.05  # m XZ pickup radius
const HEIGHT_REACH := 1.4  # m Y tolerance (stairs, awnings, mid-whirl)

var spots: Array[Vector3] = []
var glyphs: Array[String] = []
## Per letter: 0 uncollected, else 1 + the pair index who grabbed it.
var taken := PackedByteArray()
## Total letters collected across all pairs.
var found := 0
## Per pair: how many letters that pair collected.
var by_pair := PackedInt32Array()
## True once every letter in the layout is collected; who finished it.
var completed := false
var completed_by := -1


func _init(layout: Layout, pairs: int) -> void:
	var ids: Array[String] = []
	for id: String in layout.anchor_kinds:
		if layout.anchor_kinds[id] == KIND:
			ids.append(id)
	ids.sort()
	# Place L, E, A, S, H in spelling order first, then any extras alphabetically.
	for want in ORDER:
		for id in ids:
			if str(layout.anchor_labels.get(id, "")).to_upper() == want:
				spots.append(layout.anchor(id))
				glyphs.append(want)
	for id in ids:
		var lbl := str(layout.anchor_labels.get(id, "")).to_upper()
		if not ORDER.has(lbl):
			spots.append(layout.anchor(id))
			glyphs.append(lbl if lbl != "" else "L")
	taken.resize(spots.size())
	by_pair.resize(pairs)


static func has_in(layout: Layout) -> bool:
	for k: String in layout.anchor_kinds.values():
		if k == KIND:
			return true
	return false


func step(dogs: Array[DogSim], humans: Array[HumanSim]) -> void:
	for k in spots.size():
		if taken[k] != 0:
			continue
		var p := spots[k]
		var who := _grabbed_by(p, dogs, humans)
		if who >= 0:
			taken[k] = 1 + who
			found += 1
			if who < by_pair.size():
				by_pair[who] += 1
			if not completed and found >= spots.size():
				completed = true
				completed_by = who


## Nearest uncollected letter to `from`, or Vector3.INF if all collected.
func next_uncollected(from: Vector3) -> Vector3:
	var best := Vector3.INF
	var best_d := INF
	for k in spots.size():
		if taken[k] != 0:
			continue
		var d := from.distance_to(spots[k])
		if d < best_d:
			best_d = d
			best = spots[k]
	return best


func write_state(out: StreamPeerBuffer) -> void:
	out.put_data(taken)
	out.put_32(found)
	out.put_u8(1 if completed else 0)
	out.put_32(completed_by)
	for n in by_pair:
		out.put_32(n)


static func _grabbed_by(p: Vector3, dogs: Array[DogSim], humans: Array[HumanSim]) -> int:
	var r2 := REACH * REACH
	for i in dogs.size():
		var d := dogs[i].position - p
		if absf(d.y) <= HEIGHT_REACH and d.x * d.x + d.z * d.z <= r2:
			return i
	for i in humans.size():
		var h := humans[i].position - p
		if absf(h.y) <= HEIGHT_REACH and h.x * h.x + h.z * h.z <= r2:
			return i
	return -1
