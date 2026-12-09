extends TestCase
## Every replay case in tests/replays/ (README.md there): a playtest's
## failed moment played into today's sim, the soak's invariants held every
## tick and the case's expectations met. tools/replay_to_test.py adds them.
## The other tests here plant cases of their own in user://, so they hold
## whether or not tests/replays/ has any.

const TIER := "full"  # run_tests.sh --fast skips this file

const SCRATCH := "user://replay_case_test"
const STREET := "res://data/layouts/test_street.json"


func test_every_replay_case_holds() -> void:
	for case_name in ReplayCase.names():
		var c := ReplayCase.open(case_name)
		c.run()
		for why in c.failures():
			check(false, "%s: %s" % [case_name, why])


func test_an_expectation_reads_as_the_tool_writes_it() -> void:
	check_eq(ReplayCase.parse("own_wrap_time <= 0.1"), ["own_wrap_time", -1, "<=", 0.1], "plain")
	check_eq(ReplayCase.parse("whirls/1 == 2"), ["whirls", 1, "==", 2.0], "one pair")
	check_eq(ReplayCase.parse("dog_held > -1"), ["dog_held", -1, ">", -1.0], "negative")
	for bad: String in [
		"own_wrap_time<=0.1",
		"whirls =< 1",
		"whirls/x == 1",
		"whirls/1/2 == 1",
		"whirls/-1 == 1",
		"whirls == 1e3",
		"Whirls == 1",
		"a <= b",
	]:
		check(ReplayCase.parse(bad).is_empty(), "'%s' is not an expectation" % bad)
	check(ReplayCase.holds(0.1, "<=", 0.1), "<= at the limit")
	check(not ReplayCase.holds(1.0, "<", 1.0), "< at the limit")
	var c := ReplayCase.new()
	c.expects = [ReplayCase.PROMISES, "whirls == 1"]
	check_eq(c.expanded().size(), LeashProbe.promises().size() + 1, "promises spelled out")


## Judged on numbers set by hand: a missed limit, a missing number, a pair
## the replay does not have, and a run that never finished each fail.
func test_an_expectation_fails_on_what_it_says() -> void:
	var c := _judged(["whirls == 1"])
	check_eq(c.failures(), [] as Array[String], "met")
	var why := _judged(["whirls < 0", "no_such_number <= 1", "whirls/3 == 1"]).failures()
	check(_says(why, "whirls is"), "missed limit: %s" % [why])
	check(_says(why, "no number"), "missing number: %s" % [why])
	check(_says(why, "no pair 3"), "missing pair: %s" % [why])
	var unfinished := _judged(["whirls == 1"])
	unfinished.ran = false
	check(_says(unfinished.failures(), "did not play"), "an unfinished run fails")
	var short := _judged(["whirls == 1"])
	short.players = 2
	check(_says(short.failures(), "did not play"), "a pair missing from the run fails")


## A planted two-second case on the test street: it plays and holds, and a
## changed replay, a damaged case file or a missing replay each fail.
func test_a_planted_case_plays_and_a_damaged_one_fails() -> void:
	var sha := _plant()
	_write_case("good", {"replay": "planted.plr2", "sha256": sha, "expect": ["whirls == 0"]})
	var c := ReplayCase.open("good", SCRATCH)
	c.run()
	check_eq(c.failures(), [] as Array[String], "the planted case holds")
	check_eq(c.summaries.size(), 1, "one pair measured")
	check_eq(c.drifts_at, -1, "today's sim plays its own recording")
	var damaged := {
		"changed": {"replay": "planted.plr2", "sha256": "0".repeat(64), "expect": ["whirls == 0"]},
		"no sha": {"replay": "planted.plr2", "expect": ["whirls == 0"]},
		"bad name": {"replay": 5, "sha256": sha, "expect": ["whirls == 0"]},
		"bare string": {"replay": "planted.plr2", "sha256": sha, "expect": "whirls == 0"},
		"empty": {"replay": "planted.plr2", "sha256": sha, "expect": []},
		"missing": {"replay": "gone.plr2", "sha256": sha, "expect": ["whirls == 0"]},
	}
	for label: String in damaged:
		var case_name := label.replace(" ", "_")
		var d: Dictionary = damaged[label]
		_write_case(case_name, d)
		var bad := ReplayCase.open(case_name, SCRATCH)
		bad.run()
		check(not bad.failures().is_empty(), "%s: fails" % label)


func _judged(expects: Array[String]) -> ReplayCase:
	var c := ReplayCase.new()
	c.name = "judged"
	c.expects = expects
	c.players = 1
	c.ran = true
	c.summaries = [{"whirls": 1, "own_wrap_time": 0.0}]
	return c


func _says(why: Array[String], part: String) -> bool:
	return why.any(func(w: String) -> bool: return part in w)


## Records two seconds of a dog trotting east and saves it. Returns its sha256.
func _plant() -> String:
	var lay := LayoutFiles.load_layout(STREET, DataReader.new())
	var replay := Replay.new()
	replay.world_seed = 3
	replay.players = 1
	replay.layout_id = "test_street"
	var world := SimWorld.new(replay.world_seed, replay.players, lay)
	for _t in 2 * SimClock.HZ:
		var inputs: Array[InputFrame] = [InputFrame.make(Vector2(1.0, 0.0), 0)]
		replay.record(inputs)
		world.step(inputs)
		replay.maybe_checkpoint(world)
	var path := SCRATCH.path_join("planted.plr2")
	ReplayFiles.save(replay, path)
	return FileAccess.get_sha256(path)


func _write_case(case_name: String, d: Dictionary) -> void:
	var f := FileAccess.open(SCRATCH.path_join(case_name + ".json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
