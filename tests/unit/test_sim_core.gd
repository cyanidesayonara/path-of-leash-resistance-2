extends TestCase
## The sim's clock, RNG streams, input quantization and determinism.


func test_clock_runs_fixed_steps_and_keeps_the_remainder() -> void:
	var c := SimClock.new()
	check_eq(c.advance(1.0 / 60.0), 2, "a 60 Hz frame is two 120 Hz steps")
	check_eq(c.advance(SimClock.DT * 0.5), 0, "half a step runs nothing")
	check_near(c.alpha(), 0.5, 1e-6, "and leaves alpha at a half")
	check_eq(c.advance(SimClock.DT * 0.5), 1, "the other half completes a step")


func test_clock_drops_time_after_a_long_hitch() -> void:
	var c := SimClock.new()
	check_eq(c.advance(2.0), SimClock.MAX_STEPS, "a 2 s stall runs at most MAX_STEPS")
	check_eq(c.advance(0.0), 0, "and does not owe the rest")


func test_rng_streams_are_independent_and_repeatable() -> void:
	var a := SimRng.for_system(7, "rope")
	var b := SimRng.for_system(7, "rope")
	var other := SimRng.for_system(7, "crowd")
	var same := true
	var differs := false
	for i in 100:
		var x := a.next_float()
		same = same and x == b.next_float()
		differs = differs or x != other.next_float()
	check(same, "same seed and system give the same stream")
	check(differs, "another system gets another stream")


func test_fnv1a_matches_the_reference() -> void:
	check_eq(SimRng.fnv1a(""), SimRng.FNV_BASIS, "empty string is the basis")
	# FNV-1a 64 of "a" is 0xaf63dc4c8601ec8c
	check_eq(SimRng.fnv1a("a"), -5808556873153909620, "FNV-1a 64 of 'a'")


func test_input_quantizes_and_round_trips_through_bytes() -> void:
	var f := InputFrame.make(Vector2(0.3333, -1.5), InputFrame.Act.SPRINT)
	check_near(f.move.length(), 1.0, 0.02, "move is limited to length 1")
	var g := InputFrame.from_bytes(f.to_bytes(), 0)
	check_eq(g.move, f.move, "move survives bytes exactly")
	check(g.held(InputFrame.Act.SPRINT), "sprint survives")
	check(not g.held(InputFrame.Act.PLANT), "plant was not set")


func test_ten_thousand_ticks_twice_give_the_same_hash() -> void:
	check_eq(_run(42), _run(42), "same seed and inputs, same world")
	check(_run(42) != _run(43), "a different input stream changes the world")


func test_dog_reaches_top_speed_and_plant_stops_her() -> void:
	var d := DogSim.new()
	var go := InputFrame.make(Vector2(1, 0))
	for i in 60:
		d.step(go, SimClock.DT)
	check_near(d.velocity.length(), DogSim.SPEED, 1e-3, "top speed within half a second")
	d.step(InputFrame.make(Vector2(1, 0), InputFrame.Act.PLANT), SimClock.DT)
	check_eq(d.velocity, Vector3.ZERO, "planting stops dead")


## A pseudo-random but seeded input stream for two players.
func _run(input_seed: int) -> String:
	var w := SimWorld.new(1, 2)
	var r := SimRng.for_system(input_seed, "test-input")
	for t in 10000:
		var inputs: Array[InputFrame] = []
		for p in 2:
			var m := Vector2(r.range_float(-1, 1), r.range_float(-1, 1))
			inputs.append(InputFrame.make(m, r.range_int(0, 3)))
		w.step(inputs)
	return w.state_hash()


func test_human_walking_back_goes_round_a_bollard() -> void:
	# Found by the soak (seed 1, two pairs): pulled off the route, the human
	# walked straight back through bollard_1.
	var k := KindRecord.new()
	k.id = "bollard"
	k.shape = KindRecord.Shape.POLE
	k.rope = KindRecord.Rope.WRAP
	var bollard := Solid.make("b", k, "", Vector3(2.0, 0.45, 0.0), Vector3(0.1, 0.45, 0.1))
	var solids: Array[Solid] = [bollard]
	var h := HumanSim.new()
	var wanted: Array[Vector3] = [Vector3(4.0, 0.0, 0.2)]
	h.start(Vector3(0.0, 0.0, 0.2), wanted)
	var deepest := 0.0
	for _t in 480:
		h.step(SimClock.DT, SolidGrid.new(solids))
		var gap := Vector2(h.position.x - 2.0, h.position.z).length() - 0.1 - HumanSim.RADIUS
		deepest = minf(deepest, gap)
	check(deepest > -1e-4, "never inside the bollard (deepest %.3f m)" % deepest)
	check(h.arrived, "and still gets where they were going")
