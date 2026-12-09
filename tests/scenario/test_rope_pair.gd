extends TestCase
## The rope in the street (docs/specs/rope.md): each pair is joined, the
## stretch cap drags an idle dog after her human, a lap of a lamppost wraps
## it, the rope is in the state hash, and two ropes stay within budget.

const TIER := "full"  # run_tests.sh --fast skips this file

const STREET := "res://data/layouts/test_street.json"
const SIDEWALK_Y := 0.15
const LAP_RADIUS := 1.0  # m round the lamppost
## Two ropes' cost a step on the high target (docs/specs/rope.md, item 6).
const BUDGET_MS := 0.55
## _reference_ms() on the high target when BUDGET_MS was set. A machine that
## runs the reference slower gets a budget that much larger, never smaller.
const REFERENCE_MS := 0.030
## Identical runs from a fresh world; the fastest is the one least disturbed.
const TRIALS := 4
const TRIAL_STEPS := 1000


func test_each_pair_has_a_rope_from_dog_to_hand() -> void:
	var w := _world(2)
	check_eq(w.ropes.size(), 2, "a rope per pair")
	for i in 2:
		var r := w.ropes[i]
		check_near(r.points[0].x, w.dogs[i].position.x, 1e-6, "starts at the dog")
		check_near(r.points[RopeSim.N - 1].z, w.humans[i].hand().z, 1e-6, "ends at the hand")


func test_an_idle_dog_is_dragged_and_the_rope_never_overstretches() -> void:
	var w := _world(1)
	var start := w.dogs[0].position
	var most := 0.0
	for _t in roundi(15.0 * SimClock.HZ):
		w.step([InputFrame.make(Vector2.ZERO)])
		most = maxf(most, w.ropes[0].stretch)
	# Body clearance bends the rope around the human's torso (~0.01 residual).
	check(most <= RopeSim.STRETCH_CAP + 0.03, "stretch stays at the cap (most %.3f)" % most)
	check(w.dogs[0].position.x - start.x > 5.0, "the dog was dragged east")
	check(w.humans[0].position.x > w.dogs[0].position.x, "the human leads")


## Also the guard on side memory (RopeSim._push_segments): with the lock
## switched off this lap cuts through the pole and winds nothing (checked).
func test_a_lap_of_a_lamppost_wraps_it() -> void:
	var w := _world(1)
	var lamp := _solid(w, "lamp_s1")
	var c := Vector3(lamp.center.x, SIDEWALK_Y, lamp.center.z)
	var h := w.humans[0]
	h.start(Vector3(c.x - 3.0, SIDEWALK_Y, c.z + 1.0), [] as Array[Vector3])  # stands still
	w.dogs[0].position = c + Vector3(0.0, 0.0, LAP_RADIUS)
	w.ropes[0].reset(w.dogs[0].collar(), h.hand())
	var before := _turns_round(w.ropes[0], c)
	var swept := 0.0
	var last := _angle(w.dogs[0].position, c)
	var limit := roundi(5.0 * SimClock.HZ)
	while absf(swept) < TAU and w.tick < limit:
		var to := w.dogs[0].position - c
		var tangent := Vector2(-to.z, to.x).normalized()
		var radial := Vector2(to.x, to.z).normalized() * (LAP_RADIUS - Vector2(to.x, to.z).length())
		w.step([InputFrame.make((tangent + radial * 2.0).limit_length(1.0))])
		var now := _angle(w.dogs[0].position, c)
		swept += wrapf(now - last, -PI, PI)
		last = now
	check(w.tick < limit, "the lap ends in time (%d ticks)" % w.tick)
	for _t in 60:
		w.step([InputFrame.make(Vector2.ZERO)])
	var wound := absf(_turns_round(w.ropes[0], c) - before)
	check_near(wound, 1.0, 0.15, "one lap, one turn round the lamppost")
	check(w.ropes[0].nearest_pole >= 0, "the rope holds a pole")


## Rope height (backlog 15): the floor is the highest ground top under a
## point, so a rope across the kerb never sinks into the sidewalk.
func test_two_pairs_walking_the_street_keep_every_point_above_its_floor() -> void:
	var w := _world(2)
	var worst := INF
	var where := Vector3.ZERO
	for t in roundi(20.0 * SimClock.HZ):
		var m := Vector2.from_angle(t * 0.011) * 0.8
		w.step([InputFrame.make(m), InputFrame.make(-m, 1)])
		if t % 12 != 0:
			continue
		for r in w.ropes:
			for p in r.points:
				var floor_y := Collide.floor_y(w.solids, Vector3(p.x, 100.0, p.z), 0.0)
				if p.y - floor_y < worst:
					worst = p.y - floor_y
					where = p
	check(
		worst >= RopeSim.CLEARANCE - 0.005,
		"lowest point %.3f m above its floor at (%.1f, %.1f)" % [worst, where.x, where.z]
	)


func test_dog_behind_human_keeps_rope_outside_human_body() -> void:
	var w := _world(1)
	var h := w.humans[0]
	var center := Vector3(28.0, SIDEWALK_Y, 10.0)
	h.start(center, [] as Array[Vector3])
	h.facing = Vector3(1.0, 0.0, 0.0)
	h.reset_hand()
	# Dog starts behind the human; run west so the rope pulls taut past the torso.
	w.dogs[0].position = center + Vector3(-2.5, 0.0, -0.15)
	w.ropes[0].reset(w.dogs[0].collar(), h.hand())
	for _t in roundi(2.0 * SimClock.HZ):
		w.step([InputFrame.make(Vector2(-1.0, 0.0))])
	var nearest := INF
	for i in range(1, RopeSim.N - 1):
		var p := w.ropes[0].points[i]
		if p.y < h.position.y + HumanSim.HEIGHT:
			var d := Vector2(p.x - h.position.x, p.z - h.position.z).length()
			nearest = minf(nearest, d)
	check(
		nearest >= RopeSim.HUMAN_BODY_RADIUS + RopeSim.CLEARANCE - 0.015,
		"rope clears human torso (nearest %.3f m)" % nearest
	)
	check_eq(w.ropes[0].contacts, 0, "human body is not an obstacle contact")


func test_the_rope_is_in_the_state_hash() -> void:
	var a := _world(1)
	var b := _world(1)
	check_eq(a.state_hash(), b.state_hash(), "same start")
	b.ropes[0].points[7].x += 0.01
	check(a.state_hash() != b.state_hash(), "a moved rope point changes the hash")


func test_a_session_with_ropes_is_deterministic() -> void:
	var a := _world(2)
	var b := _world(2)
	for t in 2400:
		var m := Vector2.from_angle(t * 0.013)
		var inputs: Array[InputFrame] = [InputFrame.make(m), InputFrame.make(-m, 1)]
		a.step(inputs)
		b.step(inputs)
	check_eq(a.state_hash(), b.state_hash(), "same inputs, same ropes")


func test_a_recorded_wrap_replays_to_the_same_hash() -> void:
	var lay := LayoutFiles.load_layout(STREET, DataReader.new())
	var replay := Replay.new()
	replay.world_seed = 4
	replay.players = 1
	replay.layout_id = "test_street"
	var w := SimWorld.new(replay.world_seed, replay.players, lay)
	var lamp := lay.solid("lamp_s1")
	var c := Vector3(lamp.center.x, SIDEWALK_Y, lamp.center.z)
	var touched := 0
	for _t in roundi(6.0 * SimClock.HZ):
		var to := w.dogs[0].position - c
		var flat := Vector2(to.x, to.z)
		var steer := (
			Vector2(-to.z, to.x).normalized() + flat.normalized() * (LAP_RADIUS - flat.length())
		)
		var inputs: Array[InputFrame] = [InputFrame.make(steer.limit_length(1.0))]
		replay.record(inputs)
		w.step(inputs)
		replay.maybe_checkpoint(w)
		touched = maxi(touched, w.ropes[0].contacts)
	check(touched > 0, "the session wound the rope round something")
	var back := Replay.from_bytes(replay.to_bytes())
	var again := SimWorld.new(back.world_seed, back.players, lay)
	check_eq(back.verify(again), -1, "every checkpoint matches")
	check_eq(again.state_hash(), w.state_hash(), "the same rope at the end")


func test_two_ropes_stay_within_budget() -> void:
	var with_ropes := INF
	var bare_ms := INF
	var ref_ms := INF
	for _k in TRIALS:
		ref_ms = minf(ref_ms, _reference_ms())
		with_ropes = minf(with_ropes, _step_ms(_world(2)))
		var bare := _world(2)
		bare.ropes.clear()
		bare_ms = minf(bare_ms, _step_ms(bare))
	var rope_ms := with_ropes - bare_ms
	var budget := BUDGET_MS * maxf(1.0, ref_ms / REFERENCE_MS)
	print(
		(
			"    two ropes: %.3f ms a step (world %.3f ms; reference %.3f ms, budget %.3f ms)"
			% [rope_ms, with_ropes, ref_ms, budget]
		)
	)
	# The two minimums come from separate runs: noise could make the
	# difference meaningless, so it must at least be a cost.
	check(rope_ms > 0.0, "two ropes cost something (%.3f ms)" % rope_ms)
	check(rope_ms < budget, "two ropes %.3f ms under %.3f ms" % [rope_ms, budget])


## One trial: the same walk, two dogs circling apart, from the world's start.
func _step_ms(w: SimWorld) -> float:
	var t0 := Time.get_ticks_usec()
	for t in TRIAL_STEPS:
		var m := Vector2.from_angle(t * 0.02)
		var inputs: Array[InputFrame] = [InputFrame.make(m), InputFrame.make(-m)]
		w.step(inputs)
	return (Time.get_ticks_usec() - t0) / 1000.0 / TRIAL_STEPS


## A fixed GDScript workload that stands for the machine's speed: a chain
## like the rope's relaxed as the rope is. Frozen: never tune it to the sim.
static func _reference_ms() -> float:
	var pts := PackedVector3Array()
	pts.resize(24)
	for i in 24:
		pts[i] = Vector3(i * 0.3, float(i % 3) * 0.1, float(i % 5) * 0.1)
	var rounds := 1000
	var t0 := Time.get_ticks_usec()
	for _r in rounds:
		for _it in 11:
			for i in 23:
				var a := pts[i]
				var b := pts[i + 1]
				var dv := b - a
				var d := maxf(dv.length(), 1e-5)
				var c := dv * ((d - 0.2) / d * 0.5)
				pts[i] = a + c
				pts[i + 1] = b - c
	return (Time.get_ticks_usec() - t0) / 1000.0 / rounds


func _turns_round(rope: RopeSim, center: Vector3) -> float:
	var total := 0.0
	for i in RopeSim.N - 1:
		var a := Vector2(rope.points[i].x - center.x, rope.points[i].z - center.z)
		var b := Vector2(rope.points[i + 1].x - center.x, rope.points[i + 1].z - center.z)
		total += wrapf(b.angle() - a.angle(), -PI, PI)
	return total / TAU


static func _angle(p: Vector3, c: Vector3) -> float:
	return atan2(p.z - c.z, p.x - c.x)


func _solid(w: SimWorld, id: String) -> Solid:
	for s in w.solids:
		if s.id == id:
			return s
	return null


func _world(players: int) -> SimWorld:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(STREET, r)
	check_eq(r.errors, [] as Array[String], "layout loads")
	return SimWorld.new(1, players, lay)
