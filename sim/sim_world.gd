class_name SimWorld
extends RefCounted
## The whole simulation: pure data stepped at a fixed rate. Owns every pair
## and every per-system RNG. The view reads it; nothing writes to it except
## step() with the tick's inputs (ARCHITECTURE.md rules 2 and 3).

## Each pair after the first starts this far from the layout's spawns.
const PAIR_OFFSET := Vector3(1.5, 0.0, 0.0)

var tick := 0
var world_seed := 0
var dogs: Array[DogSim] = []
var humans: Array[HumanSim] = []
var rng_crowd: SimRng
## What bodies collide with; empty without a layout.
var solids: Array[Solid] = []


## Without a layout the dogs stand at the origin on an empty plane and there
## are no humans (unit tests of the core). With one, each pair starts at the
## spawn_dog and spawn_human anchors and the human wants the route_* anchors.
func _init(seed_value: int, players: int, layout: Layout = null) -> void:
	world_seed = seed_value
	rng_crowd = SimRng.for_system(seed_value, "crowd")
	for i in players:
		dogs.append(DogSim.new())
	if layout == null:
		return
	solids = layout.solids
	var route := layout.route("route")
	for i in players:
		dogs[i].position = layout.anchor("spawn_dog") + PAIR_OFFSET * i
		var h := HumanSim.new()
		var wanted: Array[Vector3] = []
		for p in route:
			wanted.append(p + PAIR_OFFSET * i)
		h.start(layout.anchor("spawn_human") + PAIR_OFFSET * i, wanted)
		humans.append(h)


## One fixed step. `inputs[i]` is player i's intent for this tick.
func step(inputs: Array[InputFrame]) -> void:
	for i in dogs.size():
		dogs[i].step(inputs[i], SimClock.DT)
		dogs[i].collide(solids)
	for h in humans:
		h.step(SimClock.DT, solids)
	tick += 1


## SHA-256 over every piece of state in a fixed order. Equal hashes mean
## equal worlds: the basis of replays, snapshots and determinism tests.
func state_hash() -> String:
	var buf := StreamPeerBuffer.new()
	buf.put_64(tick)
	buf.put_64(rng_crowd.get_state())
	for d in dogs:
		d.write_state(buf)
	for h in humans:
		h.write_state(buf)
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(buf.data_array)
	return ctx.finish().hex_encode()
