extends TestCase
## Every replay case in tests/replays/ (README.md there): a playtest's
## failed moment played into today's sim, the soak's invariants held every
## tick and the case's expectations met. tools/replay_to_test.py adds them.


func test_every_replay_case_holds() -> void:
	var names := ReplayCase.names()
	for case_name in names:
		var c := ReplayCase.open(case_name)
		c.run()
		for why in c.failures():
			check(false, "%s: %s" % [case_name, why])


func test_an_expectation_reads_and_judges() -> void:
	check_eq(ReplayCase.parse("own_wrap_time <= 0.1"), ["own_wrap_time", -1, "<=", 0.1], "plain")
	check_eq(ReplayCase.parse("whirls/1 == 2"), ["whirls", 1, "==", 2.0], "one pair")
	for bad: String in ["own_wrap_time<=0.1", "whirls =< 1", "whirls/x == 1", "a <= b"]:
		check(ReplayCase.parse(bad).is_empty(), "'%s' is not an expectation" % bad)
	check(ReplayCase.holds(0.1, "<=", 0.1), "<= at the limit")
	check(not ReplayCase.holds(1.0, "<", 1.0), "< at the limit")
	var c := ReplayCase.new()
	c.expects = [ReplayCase.PROMISES, "whirls == 1"]
	check_eq(c.expanded().size(), LeashProbe.promises().size() + 1, "promises spelled out")


## A case fails on what it promised: a changed replay, a missing number and
## a missed limit are each a failure, never a pass.
func test_a_case_fails_loudly() -> void:
	var names := ReplayCase.names()
	if names.is_empty():
		return
	var c := ReplayCase.open(names[0])
	c.sha256 = "0".repeat(64)
	c.run()
	check(c.failures().size() == 1 and "changed" in c.failures()[0], "a changed replay fails")
	c = ReplayCase.open(names[0])
	c.expects = ["no_such_number <= 1", "whirls < 0"]
	c.run()
	var why := c.failures()
	check(why.any(func(w: String) -> bool: return "no number" in w), "missing number: %s" % [why])
	check(why.any(func(w: String) -> bool: return "whirls is" in w), "missed limit: %s" % [why])
