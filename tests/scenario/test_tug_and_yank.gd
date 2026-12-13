extends TestCase
## Tug of war, plant grip, and the eased yank in the street (docs/specs/tug.md).

const STREET := "res://data/layouts/test_street.json"


func test_a_planted_dog_holds_her_human_back_far_more_than_an_idle_dog() -> void:
	var idle := _world(1)
	var planted := _world(1)
	var start_dog := idle.dogs[0].position.x
	var start_human := idle.humans[0].position.x
	var plant_bits: int = InputFrame.Act.PLANT
	for _t in roundi(8.0 * SimClock.HZ):
		idle.step([InputFrame.make(Vector2.ZERO)])
		planted.step([InputFrame.make(Vector2.ZERO, plant_bits)])
	var idle_dog_drag := idle.dogs[0].position.x - start_dog
	var plant_dog_drag := planted.dogs[0].position.x - start_dog
	var idle_human_walk := idle.humans[0].position.x - start_human
	var plant_human_walk := planted.humans[0].position.x - start_human
	check(
		plant_dog_drag < idle_dog_drag - 1.0,
		(
			"planted dog skids much less (planted %.2f m vs idle %.2f m)"
			% [plant_dog_drag, idle_dog_drag]
		)
	)
	check(
		plant_human_walk < idle_human_walk - 1.0,
		(
			"planted dog holds human back (planted %.2f m vs idle %.2f m)"
			% [plant_human_walk, idle_human_walk]
		)
	)


func test_sustained_pull_triggers_yank_that_reels_the_dog_back() -> void:
	var w := _world(1)
	var saw_warn := false
	var saw_yank := false
	var gap_at_yank := 0.0
	var gap_after_yank := 0.0
	# Across the street: a pull west from the spawn ends on the barrier with
	# the tension fading just as the warning runs out (PR 15).
	var pull := InputFrame.make(Vector2(0.0, -1.0))
	for _t in roundi(12.0 * SimClock.HZ):
		w.step([pull])
		var st := w.tugs[0].state
		var gap := w.dogs[0].position.distance_to(w.humans[0].position)
		if st == TugSim.Conv.WARN:
			saw_warn = true
		elif st == TugSim.Conv.YANK and not saw_yank:
			saw_yank = true
			gap_at_yank = gap
		elif st == TugSim.Conv.GRACE and saw_yank:
			gap_after_yank = gap
			break
	check(saw_warn, "human telegraphed WARN")
	check(saw_yank, "human executed YANK")
	check(
		gap_after_yank < gap_at_yank - 0.3,
		"yank reeled the dog in towards the human (%.2f -> %.2f m)" % [gap_at_yank, gap_after_yank]
	)


func test_a_leash_reset_mid_yank_or_mid_whirl_gets_its_full_reel_and_grip() -> void:
	var w := _world(1)
	var pull := InputFrame.make(Vector2(0.0, -1.0))
	var yank_ticks := 0
	for _t in roundi(12.0 * SimClock.HZ):
		w.step([pull])
		if w.tugs[0].state == TugSim.Conv.YANK:
			yank_ticks += 1
			if yank_ticks >= roundi(0.15 * SimClock.HZ):
				break
	check(w.ropes[0].rest < RopeSim.REST - 0.1, "the yank eased the reel in")
	w.ropes[0].whirl = true
	w.ropes[0].free_slip = 0.5
	w.reset_leash(0)
	check(absf(w.ropes[0].rest - RopeSim.REST) < 1e-6, "full reel (%.3f)" % w.ropes[0].rest)
	check(not w.ropes[0].whirl and w.ropes[0].free_slip == 0.0, "the rope grips again")
	for _t in roundi(2.0 * SimClock.HZ):
		w.step([InputFrame.make(Vector2.ZERO)])
	check(absf(w.ropes[0].rest - RopeSim.REST) < 1e-6, "and keeps it")


## The world's step splits the cap by inverse mass (RopeEnds.cap_share), as
## RopeSim.cap does without a world (review of the soak branch).
func test_the_world_step_splits_the_cap_by_inverse_mass() -> void:
	var w := _world(1)
	var h := w.humans[0]
	h.start(h.position, [] as Array[Vector3])
	h.velocity = Vector3.ZERO
	var dog := w.dogs[0]
	dog.position = h.position + Vector3(RopeSim.REST * (RopeSim.STRETCH_CAP + 0.1), 0.0, 0.0)
	dog.velocity = Vector3.ZERO
	w.ropes[0].reset(dog.collar(), h.hand())
	var d0 := dog.position
	var h0 := h.position
	w.step([InputFrame.make(Vector2.ZERO)])
	var share := RopeEnds.cap_share(w.tugs[0].dog_mass, w.tugs[0].human_mass)
	var dog_in := d0.x - dog.position.x
	var hand_in := h.position.x - h0.x
	check(dog_in > 0.0 and hand_in > 0.0, "towards each other (%.3f, %.3f)" % [dog_in, hand_in])
	check_near(dog_in / (dog_in + hand_in), share, 0.05, "the dog takes her share")


func test_yank_reels_a_planted_dog_back() -> void:
	var w := _world(1)
	var plant_bits: int = InputFrame.Act.PLANT
	var saw_yank := false
	var dog_at_yank := 0.0
	var dog_after_yank := 0.0
	for _t in roundi(14.0 * SimClock.HZ):
		w.step([InputFrame.make(Vector2.ZERO, plant_bits)])
		var st := w.tugs[0].state
		if st == TugSim.Conv.YANK and not saw_yank:
			saw_yank = true
			dog_at_yank = w.dogs[0].position.x
		elif st == TugSim.Conv.GRACE and saw_yank:
			dog_after_yank = w.dogs[0].position.x
			break
	check(saw_yank, "yank fires even while dog holds Plant")
	check(
		dog_after_yank > dog_at_yank + 0.3,
		"yank pulls planted dog eastward (%.2f -> %.2f)" % [dog_at_yank, dog_after_yank]
	)


func test_a_session_with_tug_plant_and_yank_replays_to_the_same_hash() -> void:
	var lay := LayoutFiles.load_layout(STREET, DataReader.new())
	var replay := Replay.new()
	replay.world_seed = 9
	replay.players = 1
	replay.layout_id = "test_street"
	var w := SimWorld.new(replay.world_seed, replay.players, lay)
	var plant_bits: int = InputFrame.Act.PLANT
	var saw_yank := false
	# Planted while the human walks off, then pulling across the street: a
	# pull west ends on the barrier with the tension fading (PR 15).
	for t in roundi(11.0 * SimClock.HZ):
		var frame := (
			InputFrame.make(Vector2.ZERO, plant_bits)
			if t < 600
			else InputFrame.make(Vector2(0.0, -1.0))
		)
		var inputs: Array[InputFrame] = [frame]
		replay.record(inputs)
		w.step(inputs)
		replay.maybe_checkpoint(w)
		if w.tugs[0].state == TugSim.Conv.YANK:
			saw_yank = true
	check(saw_yank, "replay session exercised YANK")
	var back := Replay.from_bytes(replay.to_bytes())
	var again := SimWorld.new(back.world_seed, back.players, lay)
	check_eq(back.verify(again), -1, "every checkpoint matches")
	check_eq(again.state_hash(), w.state_hash(), "identical world after tug, plant and yank")


func _world(players: int) -> SimWorld:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(STREET, r)
	check_eq(r.errors, [] as Array[String], "layout loads")
	var w := SimWorld.new(1, players, lay)
	for ap in w.autopilots:
		ap.enabled = false
	return w
