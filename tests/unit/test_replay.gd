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


func test_a_replay_keeps_its_mission_and_reads_version_1() -> void:
	var replay: Replay = _record(120)[0]
	replay.mission_id = "res://data/missions/plaza_lap.json"
	var back := Replay.from_bytes(replay.to_bytes())
	check(back != null and back.mission_id == replay.mission_id, "the mission kept")
	# A version 1 file: the same bytes without the mission or leash, version 1.
	replay.mission_id = ""
	var old := replay.to_bytes()
	# the empty mission string's length, then the leash string and its length
	old = old.slice(0, old.size() - 8 - replay.leash.length())
	old.encode_u16(4, 1)
	var v1 := Replay.from_bytes(old)
	check(v1 != null, "a version 1 replay still reads")
	if v1 != null:
		check_eq(v1.frames, replay.frames, "its frames")
		check_eq(v1.mission_id, "", "and no mission")


func test_a_replay_keeps_its_leash_and_reads_version_2_as_standard() -> void:
	var replay: Replay = _record(120)[0]
	replay.leash = "bungee"
	var back := Replay.from_bytes(replay.to_bytes())
	check(back != null and back.leash == "bungee", "the leash kept")
	var old := replay.to_bytes()
	old = old.slice(0, old.size() - 4 - replay.leash.length())
	old.encode_u16(4, 2)
	var v2 := Replay.from_bytes(old)
	check(v2 != null and v2.leash == LeashKind.STANDARD, "a version 2 replay walks standard")
	check(replay.cut(60).leash == "bungee", "a cut keeps the leash")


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


func test_a_cut_plays_to_the_same_state_as_the_whole() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/test_street.json", DataReader.new())
	var world := SimWorld.new(3, 2, lay)
	var rec := Replay.new()
	rec.world_seed = 3
	rec.players = 2
	rec.layout_id = "test_street"
	for t in 1500:
		var m := Vector2.from_angle(t * 0.01)
		var inputs: Array[InputFrame] = [InputFrame.make(m), InputFrame.make(-m)]
		world.step(inputs)
		rec.record(inputs)
		rec.maybe_checkpoint(world)
		if t + 1 == 700:
			var cut := rec.cut(700)
			check_eq(cut.tick_count(), 700, "700 ticks")
			check_eq(cut.checkpoints.keys(), [600], "the checkpoint inside it, none after")
			var again := SimWorld.new(3, 2, lay)
			check_eq(cut.verify(again), -1, "it plays to its checkpoint")
			check_eq(again.state_hash(), world.state_hash(), "and to the state at the cut")
	check_eq(rec.cut(5000).tick_count(), 1500, "a cut past the end is the whole")
	check_eq(rec.cut(-1).tick_count(), 0, "a cut before the start is empty")
	check_eq(rec.tick_count(), 1500, "cutting leaves the recording whole")
