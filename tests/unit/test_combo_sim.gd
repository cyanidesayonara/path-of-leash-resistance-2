extends TestCase
## The combo's rules (docs/specs/combos.md) on a world that stands still:
## points, repeats, the window, a held window, cracks and a mission's end.

const STREET := "res://data/layouts/test_street.json"


func _world() -> SimWorld:
	var lay := LayoutFiles.load_layout(STREET, DataReader.new())
	return SimWorld.new(3, 1, lay)


func _run(w: SimWorld, seconds: float) -> void:
	var c := w.combos[0]
	for _t in roundi(seconds * SimClock.HZ):
		c.step(w, SimClock.DT)


func test_tricks_add_points_and_one_multiplier_each() -> void:
	var c := _world().combos[0]
	c.add(ComboSim.Trick.WRAP)
	c.add(ComboSim.Trick.WHIRL)
	c.add(ComboSim.Trick.FLING)
	check_eq(c.points, 750, "wrap, whirl and fling are 100 + 250 + 400")
	check_eq(c.multiplier, 3, "three tricks, times three")
	check_eq(c.open_worth(), 2250, "the chaos combo is worth 2250")


func test_a_repeat_is_worth_half_the_last_of_its_kind() -> void:
	var c := _world().combos[0]
	var got: Array[int] = []
	for _i in 6:
		got.append(c.worth(ComboSim.Trick.WRAP))
		c.add(ComboSim.Trick.WRAP)
	check_eq(got, [100, 50, 25, 12, 10, 10] as Array[int], "halved each time, never under 10")
	check_eq(c.worth(ComboSim.Trick.WHIRL), 250, "another trick is worth its whole")


func test_the_window_banks_the_chain() -> void:
	var w := _world()
	var c := w.combos[0]
	c.add(ComboSim.Trick.SCATTER)
	c.add(ComboSim.Trick.WRAP)
	_run(w, ComboSim.WINDOW - 0.1)
	check_eq(c.multiplier, 2, "still open inside the window")
	_run(w, 0.2)
	check_eq(c.score, 500, "(150 + 100) x 2 banked when the window ran out")
	check_eq(c.multiplier, 0, "the chain is closed")
	check_eq(c.banks, 1, "one chain banked")


func test_a_whirl_holds_the_window() -> void:
	var w := _world()
	var c := w.combos[0]
	c.add(ComboSim.Trick.WHIRL)
	w.whirls[0].state = WhirlSim.State.WHIRLING
	c._whirl_was = WhirlSim.State.WHIRLING
	_run(w, ComboSim.WINDOW * 2.0)
	check_eq(c.multiplier, 1, "a chain does not run out while the human whirls")


func test_a_crack_loses_the_chain_and_keeps_the_score() -> void:
	var w := _world()
	var c := w.combos[0]
	c.add(ComboSim.Trick.WRAP)
	_run(w, ComboSim.WINDOW + 0.1)
	check_eq(c.score, 100, "the first chain banked")
	c.add(ComboSim.Trick.WHIRL)
	c.add(ComboSim.Trick.WRAP)
	w.autopilots[0].bumps += 1
	_run(w, SimClock.DT)
	check_eq(c.multiplier, 0, "the bump lost the open chain")
	check_eq(c.last_lost, 700, "(250 + 100) x 2 lost")
	check_eq(c.score, 100, "what was banked stays banked")


func test_a_finished_mission_banks_and_a_failed_one_loses() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission("res://data/missions/first_walk.json", r)
	var m: Mission = got[0]
	var lay: Layout = got[1]
	for ending: MissionSim.State in [MissionSim.State.FINISHED, MissionSim.State.FAILED]:
		var w := SimWorld.new(3, 1, lay)
		w.start_mission(m)
		var c := w.combos[0]
		c.add(ComboSim.Trick.WHIRL)
		w.mission.state = ending
		c.step(w, SimClock.DT)
		var banked := ending == MissionSim.State.FINISHED
		check_eq(
			c.score, 250 if banked else 0, "a mission's end %s" % ["banks", "loses"][int(!banked)]
		)
		check_eq(c.multiplier, 0, "and closes the chain")


func test_the_combo_is_in_the_state_hash() -> void:
	var a := _world()
	var b := _world()
	check_eq(a.state_hash(), b.state_hash(), "two equal worlds hash alike")
	b.combos[0].add(ComboSim.Trick.WRAP)
	check(a.state_hash() != b.state_hash(), "a trick changes the hash")


func test_the_hud_line_reads_the_chain() -> void:
	var c := _world().combos[0]
	var line := ComboHud.Line.new(c, true)
	line.read(c, 0.0)
	check(not line.visible, "nothing before the first trick")
	for k: ComboSim.Trick in [ComboSim.Trick.WRAP, ComboSim.Trick.WHIRL, ComboSim.Trick.WRAP]:
		c.add(k)
	line.read(c, 0.0)
	check_eq(line.names.text, "WHIRL + WRAP x2", "the tricks, repeats together, the newest last")
	c.add(ComboSim.Trick.FLING)
	line.read(c, 0.0)
	check_eq(line.names.text, "... + WRAP x2 + FLING", "a long chain names its newest")
	check_eq([line.times.text, line.points.text], ["x4", str(c.points)], "times and points")
	check_eq(line.meter.share, 1.0, "its window full")
	c.lose()
	line.read(c, 0.0)
	check(line.flash.visible and not line.chain.visible, "the loss is said")
	check_eq(line.flash.theme_type_variation, &"Danger", "in the color of a loss")
	line.read(c, ComboHud.FLASH)
	check(not line.visible, "and then it goes, with nothing banked")
	line.free()


func test_a_banked_chain_looks_banked_in_every_language() -> void:
	for lang: String in ["en", "ca", "es"]:
		Words.use(lang)
		var c := _world().combos[0]
		var line := ComboHud.Line.new(c, false)
		c.add(ComboSim.Trick.WRAP)
		c.bank()
		line.read(c, 0.0)
		check_eq(line.flash.theme_type_variation, &"Accent", "banked, in %s" % lang)
		line.free()
	Words.use("en")


func _a_pole(w: SimWorld) -> int:
	for o in w.rope_obstacles.size():
		if w.rope_obstacles.is_pole(o):
			return o
	return -1


func test_a_contact_that_flickers_scores_one_wrap() -> void:
	var w := _world()
	var c := w.combos[0]
	var rope := w.ropes[0]
	var pole := _a_pole(w)
	check(pole >= 0, "test_street has a pole")
	rope.nearest_pole = pole
	rope.static_winding = 0.3
	c.step(w, SimClock.DT)
	rope.static_winding = 0.8
	for at: int in [pole, pole, -1, pole, -1, pole, pole]:
		rope.nearest_pole = at
		c.step(w, SimClock.DT)
	check_eq(c.multiplier, 1, "one wrap however the nearest contact flickers")
	rope.static_winding = 1.8
	c.step(w, SimClock.DT)
	check_eq(c.multiplier, 2, "a whole turn more is the next wrap")


func test_no_wraps_while_the_whirl_runs() -> void:
	var w := _world()
	var c := w.combos[0]
	var rope := w.ropes[0]
	rope.nearest_pole = _a_pole(w)
	w.whirls[0].state = WhirlSim.State.COOLDOWN
	c._whirl_was = WhirlSim.State.COOLDOWN
	rope.static_winding = 2.0
	c.step(w, SimClock.DT)
	check_eq(c.multiplier, 0, "the coil a whirl leaves is no wrap")
	w.whirls[0].state = WhirlSim.State.IDLE
	c.step(w, SimClock.DT)
	check_eq(c.multiplier, 0, "nor once the whirl is over")
	rope.static_winding = 2.8
	c.step(w, SimClock.DT)
	check_eq(c.multiplier, 1, "a turn wound after it is")


func test_each_pair_scores_and_loses_its_own() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/placa_del_sol.json", DataReader.new())
	var w := SimWorld.new(3, 2, lay)
	check(w.flock != null and w.hazards != null, "placa_del_sol has pigeons and traffic")
	w.flock.bursts += 1
	w.flock.burst_by = 1
	for c in w.combos:
		c.step(w, SimClock.DT)
	check_eq(w.combos[0].multiplier, 0, "pair 0 did not burst the flock")
	check_eq(w.combos[1].multiplier, 1, "pair 1 did: a SCATTER")
	w.flock.bursts += 1
	w.flock.burst_by = -1
	for c in w.combos:
		c.step(w, SimClock.DT)
	check_eq(w.combos[1].multiplier, 1, "a human bursting it is nobody's trick")
	w.combos[0].add(ComboSim.Trick.WRAP)
	w.autopilots[0].bumps += 1
	for c in w.combos:
		c.step(w, SimClock.DT)
	check_eq(w.combos[0].losses, 1, "pair 0's bump loses pair 0's chain")
	check_eq(w.combos[1].multiplier, 1, "and not pair 1's")
	w.hazards.hits += 1
	w.hazards.last_hit_pair = 1
	for c in w.combos:
		c.step(w, SimClock.DT)
	check_eq(w.combos[1].losses, 1, "traffic hitting pair 1 loses pair 1's chain")


func test_a_walk_that_has_ended_scores_nothing_more() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission("res://data/missions/first_walk.json", r)
	var lay: Layout = got[1]
	var m: Mission = got[0]
	var w := SimWorld.new(3, 1, lay)
	w.combos[0].add(ComboSim.Trick.WRAP)
	w.start_mission(m)
	var c := w.combos[0]
	check_eq(c.multiplier, 0, "a mission starts with a fresh combo")
	w.mission.state = MissionSim.State.FINISHED
	c.step(w, SimClock.DT)
	c.add(ComboSim.Trick.WRAP)
	c.window = 0.0
	w.whirls[0].state = WhirlSim.State.WHIRLING
	c.step(w, SimClock.DT)
	check_eq(c.tricks.size(), 1, "no whirl scored behind the results card")
	check_eq(c.score, 0, "and nothing banked")
