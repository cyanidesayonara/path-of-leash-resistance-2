class_name Soak
extends RefCounted
## One soak run (docs/specs/soak.md): seeded random play on a layout with
## the game's promises checked every tick. A breach is kept once per
## invariant, with the seed and tick; `replay` holds every input, so a breach
## plays back. Used by tests/scenario/test_soak.gd (short) and tools/soak.gd
## (long).

enum Behavior { WANDER, CIRCLE, TUG, SIT }

const FLOOR_TOL := 0.05  # m
const SOLID_TOL := 0.05  # m
const BODY_TOL := 0.02  # m
const STRETCH_TOL := 0.05
## Ticks a rope may stay over the cap (0.1 s).
const OVERSTRETCH_TICKS := 12
const OFFSCREEN_MAX := 0.5  # s
const ASPECT := 16.0 / 9.0
const CAMERA_EVERY := 2  # ticks per drawn frame at 60 fps
const SWITCH_MIN := 0.3  # s
const SWITCH_MAX := 3.0  # s
const POLE_SEEK := 8.0  # m: circle only a pole this near
const CIRCLE_MIN := 0.6  # m beyond the pole's radius
const CIRCLE_MAX := 1.6
const NEAR_PAD := 0.5  # m, broadphase for the floor and solids checks
const COVERAGE: Array[String] = ["contact", "wrap", "whirl", "fling", "yank"]


## The seeded player for one dog.
class Monkey:
	extends RefCounted
	var rng: SimRng
	var behavior := Behavior.WANDER
	var left := 0.0  # s until the next switch
	var dir := Vector2.RIGHT
	var sprint := false
	var plant := false
	var spin := 1.0
	var circle_out := 1.0
	var pole := -1

	func _init(world_seed: int, player: int) -> void:
		rng = SimRng.for_system(world_seed, "soak_p%d" % player)

	func next(world: SimWorld, i: int) -> InputFrame:
		left -= SimClock.DT
		if left <= 0.0:
			_switch(world, i)
		var bits := 0
		if sprint:
			bits |= InputFrame.Act.SPRINT
		if plant:
			bits |= InputFrame.Act.PLANT
		match behavior:
			Behavior.CIRCLE:
				return _circle(world, i, bits)
			Behavior.TUG:
				return InputFrame.make(_away(world, i), bits)
			Behavior.SIT:
				return InputFrame.make(Vector2.ZERO, bits)
		return InputFrame.make(dir, bits)

	func _circle(world: SimWorld, i: int, bits: int) -> InputFrame:
		var dog := world.dogs[i].position
		var to := (
			Vector2(dog.x, dog.z)
			- (world.rope_obstacles.center[pole] if pole >= 0 else Vector2.ZERO)
		)
		if pole < 0 or to.length_squared() < 1e-6:
			return InputFrame.make(dir, bits)
		var want := world.rope_obstacles.radius[pole] + circle_out
		var tangent := Vector2(-to.y, to.x).normalized() * spin
		var radial := to.normalized() * (want - to.length())
		return InputFrame.make((tangent + radial * 2.0).limit_length(1.0), bits)

	## Straight away from the human, or the wander direction without one.
	func _away(world: SimWorld, i: int) -> Vector2:
		if world.humans.size() <= i:
			return dir
		var dog := world.dogs[i].position
		var h := world.humans[i].position
		var away := Vector2(dog.x - h.x, dog.z - h.z)
		return away.normalized() if away.length_squared() > 1e-6 else dir

	func _switch(world: SimWorld, i: int) -> void:
		left = rng.range_float(SWITCH_MIN, SWITCH_MAX)
		behavior = rng.range_int(0, Behavior.size() - 1) as Behavior
		var angle := rng.range_float(0.0, TAU)
		dir = Vector2(cos(angle), sin(angle))
		sprint = rng.next_float() < 0.3
		plant = behavior == Behavior.TUG and rng.next_float() < 0.5
		if behavior == Behavior.SIT:
			plant = rng.next_float() < 0.3
		spin = 1.0 if rng.next_float() < 0.5 else -1.0
		circle_out = rng.range_float(CIRCLE_MIN, CIRCLE_MAX)
		pole = _nearest_pole(world, i)

	static func _nearest_pole(world: SimWorld, i: int) -> int:
		var obs := world.rope_obstacles
		var dog := world.dogs[i].position
		var p := Vector2(dog.x, dog.z)
		var best := -1
		var best_d := POLE_SEEK
		for k in obs.size():
			if not obs.is_pole(k):
				continue
			var d := p.distance_to(obs.center[k])
			if d < best_d:
				best_d = d
				best = k
		return best


var world_seed := 1
var players := 1
var seconds := 20.0
## "invariant: detail" lines, the first breach of each invariant only.
var breaches: Array[String] = []
## Ticks that saw each of COVERAGE.
var coverage: Dictionary[String, int] = {}
var final_hash := ""
var ticks := 0
var replay: Replay

var _broken: Dictionary[String, bool] = {}
## Per rope: how long it has been over the cap.
var _over: Array[int] = []
## Per rope, per point: bit 0 under its floor last tick, bit 1 the tick before.
var _low: Array[PackedByteArray] = []
var _offscreen: Array[float] = []
var _whirl_time: Array[float] = []
var _was_flung: Array[bool] = []


func _init(p_seed: int, p_players: int, p_seconds: float) -> void:
	world_seed = p_seed
	players = p_players
	seconds = p_seconds
	for k in COVERAGE:
		coverage[k] = 0


## Plays the run on `layout` and checks every tick.
func run(layout: Layout, layout_id := "") -> void:
	var world := SimWorld.new(world_seed, players, layout)
	replay = Replay.new()
	replay.world_seed = world_seed
	replay.players = players
	replay.layout_id = layout_id
	var monkeys: Array[Monkey] = []
	for i in players:
		monkeys.append(Monkey.new(world_seed, i))
		_offscreen.append(0.0)
		_whirl_time.append(0.0)
		_was_flung.append(false)
	var rig := CameraRig.new()
	# The camera the game gives this many pairs (app/session.gd): two share
	# the street camera, which zooms to fit both.
	if players > 1:
		rig.set_mode(CameraRig.Mode.STREET)
	rig.snap_world(world)
	for t in roundi(seconds * SimClock.HZ):
		var inputs: Array[InputFrame] = []
		for i in players:
			inputs.append(monkeys[i].next(world, i))
		replay.record(inputs)
		world.step(inputs)
		ticks += 1
		check_world(world)
		if t % CAMERA_EVERY == 0:
			rig.step_world(world, SimClock.DT * CAMERA_EVERY)
			check_camera(world, rig, SimClock.DT * CAMERA_EVERY)
	final_hash = world.state_hash()


## Every per-tick invariant but the camera's. Public so the unit tests can
## plant a fault in a world and see it caught.
func check_world(world: SimWorld) -> void:
	var obs := world.rope_obstacles
	for i in world.dogs.size():
		var d := world.dogs[i]
		_finite("dog %d" % i, [d.position, d.velocity])
		_body_clear(
			"dog %d" % i,
			world,
			d.position,
			world.dogs[i].radius,
			DogSim.HEIGHT,
			world.dogs[i].ducks,
			d.air_floor + DogLeap.CLEARS if d.air_left > 0.0 else -INF
		)
	for i in world.humans.size():
		var h := world.humans[i]
		_finite("human %d" % i, [h.position, h.velocity])
		_body_clear("human %d" % i, world, h.position, HumanSim.RADIUS, HumanSim.HEIGHT)
	for i in world.ropes.size():
		var rope := world.ropes[i]
		var tension := world.tugs[i].tension if i < world.tugs.size() else 0.0
		for x: float in [rope.length, rope.stretch, tension]:
			if not is_finite(x):
				_breach(
					"finite",
					(
						"rope %d length %s stretch %s tension %s"
						% [i, rope.length, rope.stretch, tension]
					)
				)
		var reel := rope.rest
		if i < world.tugs.size() and world.tugs[i].state == TugSim.Conv.YANK:
			reel = world.tugs[i].base_rest
		while _over.size() <= i:
			_over.append(0)
		if rope.length > reel * (RopeSim.STRETCH_CAP + STRETCH_TOL):
			_over[i] += 1
			if _over[i] > OVERSTRETCH_TICKS:
				_breach(
					"leash holds",
					"rope %d length %.3f, reel %.3f, %d ticks" % [i, rope.length, reel, _over[i]]
				)
		else:
			_over[i] = 0
		_rope_checks(i, rope, obs)
		_coverage(world, i, rope)


## The dogs framed: each dog off screen at most OFFSCREEN_MAX at a time. The
## game draws one shared camera however far apart the pairs are (the dynamic
## split is backlog 21), so `rig.split` exempts nothing until it is drawn.
func check_camera(world: SimWorld, rig: CameraRig, dt: float) -> void:
	for i in world.dogs.size():
		if i >= _offscreen.size():
			_offscreen.append(0.0)
		if rig.on_screen(world.dogs[i].position, ASPECT):
			_offscreen[i] = 0.0
			continue
		_offscreen[i] += dt
		if _offscreen[i] > OFFSCREEN_MAX:
			var p := world.dogs[i].position
			_breach("dog framed", "dog %d off screen %.2f s at %s" % [i, _offscreen[i], p])


func _rope_checks(i: int, rope: RopeSim, obs: RopeObstacles) -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in rope.points:
		if not p.is_finite():
			_breach("finite", "rope %d point %s" % [i, p])
			return
		lo = lo.min(Vector2(p.x, p.z))
		hi = hi.max(Vector2(p.x, p.z))
	var slabs := PackedInt32Array()
	var ends := maxf(rope.points[0].y, rope.points[RopeSim.N - 1].y)
	obs.near_ground_into(lo, hi, NEAR_PAD, slabs, ends)
	var near := obs.near(lo, hi, NEAR_PAD)
	while _low.size() <= i:
		_low.append(PackedByteArray())
	_low[i].resize(rope.points.size())
	for k in rope.points.size():
		var p := rope.points[k]
		var xz := Vector2(p.x, p.z)
		var f := obs.floor_at(slabs, xz, p.y)
		var low := p.y < f - FLOOR_TOL
		if low and _low[i][k] != 0:
			_breach("rope above floor", "rope %d point %d at y %.3f, floor %.3f" % [i, k, p.y, f])
		_low[i][k] = ((_low[i][k] << 1) & 2) | (1 if low else 0)
		for o in near:
			if rope.ducks and obs.under[o] == 1:
				continue
			if obs.is_bar(o) or p.y >= obs.top[o] or p.y <= obs.bottom[o]:
				continue
			var depth := obs.distance(o, xz)
			if depth < -SOLID_TOL:
				_breach(
					"rope outside solids",
					"rope %d point %d %.3f m inside obstacle %d at %s" % [i, k, -depth, o, p]
				)


func _coverage(world: SimWorld, i: int, rope: RopeSim) -> void:
	if rope.contacts > 0:
		coverage["contact"] += 1
	if absf(rope.winding) >= 1.0:
		coverage["wrap"] += 1
	if i < world.tugs.size() and world.tugs[i].state == TugSim.Conv.YANK:
		coverage["yank"] += 1
	if i >= world.whirls.size():
		return
	while _whirl_time.size() <= i:
		_whirl_time.append(0.0)
		_was_flung.append(false)
	var st := world.whirls[i].state
	if st == WhirlSim.State.WHIRLING:
		coverage["whirl"] += 1
		_whirl_time[i] += SimClock.DT
		if _whirl_time[i] > WhirlSim.WHIRL_TIMEOUT + SimClock.DT * 2.0:
			_breach("whirls end", "pair %d whirling %.2f s" % [i, _whirl_time[i]])
	else:
		_whirl_time[i] = 0.0
	if st == WhirlSim.State.FLUNG and not _was_flung[i]:
		coverage["fling"] += 1
	_was_flung[i] = st == WhirlSim.State.FLUNG


func _finite(what: String, vecs: Array[Vector3]) -> void:
	for v in vecs:
		if not v.is_finite():
			_breach("finite", "%s %s" % [what, v])


func _body_clear(
	what: String,
	world: SimWorld,
	p: Vector3,
	radius: float,
	height: float,
	ducks := false,
	over := -INF
) -> void:
	var out := Collide.push_out(world.solids, p, radius, height, ducks, over)
	var moved := Vector2(out.x - p.x, out.z - p.z).length()
	if moved > BODY_TOL:
		_breach("bodies outside solids", "%s %.3f m inside a solid at %s" % [what, moved, p])


func _breach(invariant: String, detail: String) -> void:
	if _broken.has(invariant):
		return
	_broken[invariant] = true
	breaches.append(
		"%s: seed %d, %d pair(s), tick %d: %s" % [invariant, world_seed, players, ticks, detail]
	)
