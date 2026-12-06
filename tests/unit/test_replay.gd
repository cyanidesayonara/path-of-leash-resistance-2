extends TestCase
## A recorded session replays to the identical world, survives bytes, and a
## tampered replay is caught at the right checkpoint.

const TICKS := 60 * SimClock.HZ  # one minute


func test_a_minute_replays_to_an_identical_hash() -> void:
	var rec := _record(TICKS)
	var replay: Replay = rec[0]
	var final_hash: String = rec[1]
	check_eq(replay.tick_count(), TICKS, "every tick recorded")
	var again := SimWorld.new(replay.world_seed, replay.players)
	check_eq(replay.verify(again), -1, "every checkpoint matches")
	check_eq(again.state_hash(), final_hash, "the final world is identical")


func test_replay_survives_bytes() -> void:
	var replay: Replay = _record(1200)[0]
	var back := Replay.from_bytes(replay.to_bytes())
	check(back != null, "parses")
	if back == null:
		return
	check_eq(back.frames, replay.frames, "frames identical")
	check_eq(back.checkpoints, replay.checkpoints, "checkpoints identical")
	check_eq(back.layout_id, "test_street", "layout id kept")
	check_eq(back.verify(SimWorld.new(back.world_seed, back.players)), -1, "still verifies")


func test_tampering_is_caught_at_the_next_checkpoint() -> void:
	var replay: Replay = _record(3000)[0]
	var bad := replay.frames.duplicate()
	var at := 1000 * replay.players * InputFrame.BYTES  # tick 1000, player 1, move x
	bad[at] = (bad[at] + 60) % 256
	replay.frames = bad
	var tick := replay.verify(SimWorld.new(replay.world_seed, replay.players))
	check_eq(tick, 1200, "the first checkpoint after tick 1000 disagrees")


func test_garbage_is_not_a_replay() -> void:
	check(Replay.from_bytes(PackedByteArray([1, 2, 3, 4, 5, 6, 7])) == null, "rejected")


## Records `ticks` of seeded two-player input. Returns [replay, final hash].
func _record(ticks: int) -> Array:
	var replay := Replay.new()
	replay.world_seed = 9
	replay.players = 2
	replay.layout_id = "test_street"
	var world := SimWorld.new(replay.world_seed, replay.players)
	var r := SimRng.for_system(5, "test-input")
	for t in ticks:
		var inputs: Array[InputFrame] = []
		for p in replay.players:
			var m := Vector2(r.range_float(-1, 1), r.range_float(-1, 1))
			inputs.append(InputFrame.make(m, r.range_int(0, 3)))
		replay.record(inputs)
		world.step(inputs)
		replay.maybe_checkpoint(world)
	return [replay, world.state_hash()]
