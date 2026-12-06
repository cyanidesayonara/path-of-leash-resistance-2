class_name SimWorld
extends RefCounted
## The whole simulation: pure data stepped at a fixed rate. Owns every pair
## and every per-system RNG. The view reads it; nothing writes to it except
## step() with the tick's inputs (ARCHITECTURE.md rules 2 and 3).

## Each pair after the first starts this far from the layout's spawns.
const PAIR_OFFSET := Vector3(1.5, 0.0, 0.0)
## Pairs at most (two-pair couch co-op, ROADMAP M2).
const MAX_PAIRS := 2

var tick := 0
var world_seed := 0
var dogs: Array[DogSim] = []
var humans: Array[HumanSim] = []
## One per human: ropes[i] joins dogs[i] to humans[i].
var ropes: Array[RopeSim] = []
var tugs: Array[TugSim] = []
var whirls: Array[WhirlSim] = []
var rng_crowd: SimRng
## What bodies collide with; empty without a layout.
var solids: Array[Solid] = []
var rope_obstacles := RopeObstacles.new()
var _bodies: Array[Vector4] = []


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
	rope_obstacles = RopeObstacles.from_solids(solids)
	var route := layout.route("route")
	for i in players:
		dogs[i].position = layout.anchor("spawn_dog") + PAIR_OFFSET * i
		var h := HumanSim.new()
		var wanted: Array[Vector3] = []
		for p in route:
			wanted.append(p + PAIR_OFFSET * i)
		h.start(layout.anchor("spawn_human") + PAIR_OFFSET * i, wanted)
		humans.append(h)
		var rope := RopeSim.new()
		rope.reset(dogs[i].collar(), h.hand())
		ropes.append(rope)
		tugs.append(TugSim.new())
		whirls.append(WhirlSim.new())


## One fixed step. `inputs[i]` is player i's intent for this tick.
func step(inputs: Array[InputFrame]) -> void:
	for i in dogs.size():
		dogs[i].step(inputs[i], SimClock.DT)
		dogs[i].collide(solids)
	for h in humans:
		h.step(SimClock.DT, solids)
	_fill_bodies()
	for i in ropes.size():
		_step_rope(i, inputs[i])
	tick += 1


## Upright body cylinders Vector4(x, top_y, z, radius) for rope clearance:
## dogs first (index matches pair i), then humans.
func _fill_bodies() -> void:
	_bodies.clear()
	for d in dogs:
		_bodies.append(
			Vector4(
				d.position.x, d.position.y + DogSim.HEIGHT, d.position.z, RopeSim.DOG_BODY_RADIUS
			)
		)
	for h in humans:
		_bodies.append(
			Vector4(
				h.position.x,
				h.position.y + HumanSim.HEIGHT,
				h.position.z,
				RopeSim.HUMAN_BODY_RADIUS
			)
		)


## The rope follows both ends, whirl or tug runs, then the stretch cap holds
## both ends within reach using effective masses.
func _step_rope(i: int, intent: InputFrame) -> void:
	var dog := dogs[i]
	var human := humans[i]
	var rope := ropes[i]
	var tug := tugs[i]
	var whirl := whirls[i]
	rope.step(dog.collar(), human.hand(), rope_obstacles, _bodies, i)
	whirl.step(human, rope, tug, rope_obstacles, solids, SimClock.DT)
	if not whirl.is_active():
		tug.step(dog, human, rope, intent, rope_obstacles, solids, SimClock.DT)
	var d_mass := tug.dog_mass if not whirl.is_active() else TugSim.DOG_MASS
	var h_mass := (
		tug.human_mass
		if not whirl.is_active()
		else (1e6 if whirl.state == WhirlSim.State.WHIRLING else TugSim.YANK_HUMAN_MASS)
	)
	var fix := rope.cap(d_mass, h_mass)
	if fix[0] == Vector3.ZERO and fix[1] == Vector3.ZERO:
		return
	# On the ground plane (RopeSim.cap): bodies stand on their own floors.
	dog.position += fix[0]
	dog.collide(solids)
	if whirl.state != WhirlSim.State.WHIRLING:
		human.position += fix[1]
		human.collide(solids)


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
	for r in ropes:
		r.write_state(buf)
	for t in tugs:
		t.write_state(buf)
	for w in whirls:
		w.write_state(buf)
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(buf.data_array)
	return ctx.finish().hex_encode()
