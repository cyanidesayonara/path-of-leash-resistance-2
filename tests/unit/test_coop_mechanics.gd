extends TestCase
## Two-leash couch co-op mechanics & bonus goals (docs/BACKLOG.md, item 92):
## (a) CoopSim is null in solo and active in 2-player mode.
## (b) MAYPOLE (both leashes on same pole), SYNC_WHIRL (simultaneous whirls),
##     TEAM_SAVE (cross-pair pickpocket rescue), and CROSS_HOLD (crossed leashes)
##     all increment counters, award ComboSim tricks, and hash deterministically.
## (c) Mission.coop_goals stay hidden in solo and append + complete in 2-player.


func test_coop_sim_maypole_sync_whirl_team_save_and_cross_hold() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission("res://data/missions/volta_de_gracia.json", r)
	check_eq(r.errors, [] as Array[String], "volta_de_gracia loads cleanly")
	var m: Mission = got[0]
	var lay: Layout = got[1]
	# Solo: coop is null and coop_goals stay hidden.
	var solo := SimWorld.new(5, 1, lay)
	check(solo.coop == null, "CoopSim is null in solo")
	solo.start_mission(m)
	check_eq(solo.mission.mission.goals.size(), m.goals.size(), "solo hides coop_goals")
	# 2-player: coop is active and coop_goals append cleanly.
	var w := SimWorld.new(5, 2, lay)
	check(w.coop != null, "CoopSim active in 2-player")
	w.start_mission(m)
	check_eq(
		w.mission.mission.goals.size(),
		m.goals.size() + m.coop_goals.size(),
		"2-player appends coop_goals"
	)
	var h0 := w.state_hash()
	# 1. MAYPOLE: both ropes touch the same wrappable pole for >= MAYPOLE_HOLD.
	var pole := -1
	for idx in w.rope_obstacles.size():
		if w.rope_obstacles.is_pole(idx):
			pole = idx
			break
	check(pole >= 0, "found a pole for Maypole")
	for _t in roundi((CoopSim.MAYPOLE_HOLD + 0.05) * SimClock.HZ):
		w.ropes[0].touch[5] = pole
		w.ropes[1].touch[5] = pole
		w.coop.step(w, SimClock.DT)
	check_eq(w.coop.maypoles, 1, "Maypole triggered when both leashes wrap same pole")
	check(w.state_hash() != h0, "CoopSim activity reflected in SimWorld.state_hash")
	# MissionSim checks off the coop_maypole bonus goal.
	w.mission.step(w)
	var maypole_done := false
	for i in w.mission.mission.goals.size():
		if w.mission.mission.goals[i].kind == MissionGoal.Kind.COOP and w.mission.done[i] == 1:
			maypole_done = true
	check(maypole_done, "coop_maypole bonus goal checked off")
	# 2. SYNC_WHIRL: both pairs whirling at once.
	w.whirls[0].state = WhirlSim.State.WHIRLING
	w.whirls[1].state = WhirlSim.State.WHIRLING
	w.coop.step(w, SimClock.DT)
	check_eq(w.coop.sync_whirls, 1, "Sync-Whirl triggered on simultaneous whirls")
	# 3. TEAM_SAVE: pair 1 rescues pair 0's human from a stalking pickpocket.
	w.pests.saves[1] += 1
	w.autopilots[0].mood.hero_saves += 1
	w.coop.step(w, SimClock.DT)
	check_eq(w.coop.team_saves, 1, "Team Save triggered on cross-pair rescue")
	# 4. CROSS_HOLD: crossed leashes held >= CROSS_HOLD_TIME.
	w.cross.held[0] = 1
	w.cross.held[1] = 1
	for _t in roundi((CoopSim.CROSS_HOLD_TIME + 0.05) * SimClock.HZ):
		w.coop.step(w, SimClock.DT)
	check_eq(w.coop.cross_holds, 1, "Cross-Hold triggered when leashes stay crossed")
	# Both pairs' ComboSim receive MAYPOLE, SYNC_WHIRL, and TEAM_SAVE.
	for i in 2:
		w.combos[i].step(w, SimClock.DT)
		check(w.combos[i].tricks.has(ComboSim.Trick.MAYPOLE), "pair %d got MAYPOLE" % i)
		check(w.combos[i].tricks.has(ComboSim.Trick.SYNC_WHIRL), "pair %d got SYNC_WHIRL" % i)
		check(w.combos[i].tricks.has(ComboSim.Trick.TEAM_SAVE), "pair %d got TEAM_SAVE" % i)
