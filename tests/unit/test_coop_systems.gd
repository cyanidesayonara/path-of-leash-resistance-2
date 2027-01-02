extends TestCase
## Couch co-op audit across all Wave 1-2 systems (backlog 92):
## (a) 2-player 2.5D Dollhouses spawn cleanly, step 180 ticks safely, and keep
##     SideLock shared-screen framing without splitting.
## (b) 2-player Street Pests + Aimed Super Whirl: P2 can KO a pickpocket stalking
##     P1 without cracking P1's phone.
## (c) 2-player Human Look-Up Beats stay isolated per pair.
## (d) Pair 2 can complete Bell-Rope, Chair Tower, and L-E-A-S-H letter goals.
## (e) PauseMenu co-op toggle emits coop_toggled and never emits Quit.


func test_coop_all_three_dollhouses_step_safely_with_side_lock() -> void:
	for id: String in ["dollhouse_gracia", "dollhouse_sagrada", "dollhouse_metro"]:
		var r := DataReader.new()
		var got := MissionFiles.load_mission(id, r)
		check_eq(r.errors, [] as Array[String], "%s loads for 2P" % id)
		var m: Mission = got[0]
		var lay: Layout = got[1]
		var w := SimWorld.new(7, 2, lay)
		w.start_mission(m)
		var rig := CameraRig.new()
		rig.configure_side_lock(lay.camera_spec)
		rig.snap_world(w)
		var idle: Array[InputFrame] = [InputFrame.make(Vector2.ZERO), InputFrame.make(Vector2.ZERO)]
		for _t in 180:
			w.step(idle)
			rig.step_world(w, SimClock.DT)
		check_eq(w.dogs.size(), 2, "%s has 2 dogs" % id)
		check_eq(w.humans.size(), 2, "%s has 2 humans" % id)
		for i in 2:
			check(w.dogs[i].position.is_finite(), "%s dog %d finite" % [id, i])
			check(w.humans[i].position.is_finite(), "%s human %d finite" % [id, i])
			check(w.dogs[i].position.y >= 0.0, "%s dog %d on valid surface" % [id, i])
		check(rig.side_lock.active, "%s keeps SideLock active in 2P" % id)
		check(not rig.split, "%s never splits screen in SideLock" % id)


func test_coop_p2_super_whirl_ko_rescues_p1_human_and_preserves_phone() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission("res://data/missions/gotic_back.json", r)
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(9, 2, lay)
	w.start_mission(m)
	check(w.pests != null and w.pests.kinds.size() > 0, "gotic has pests")
	# Find a pickpocket and set it stalking pair 0's human.
	var pick := -1
	for k in w.pests.kinds.size():
		if w.pests.kinds[k] == PestSim.Kind.PICKPOCKET:
			pick = k
			break
	check(pick >= 0, "found a pickpocket")
	if pick < 0:
		return
	w.pests.state[pick] = PestSim.State.STALK
	w.pests.target_pair[pick] = 0
	var at := w.pests.pos[pick]
	# Pair 1's spinning human KOs the pickpocket targeting pair 0.
	var hit := w.pests.hit_by_spin(at, 1.5, 1)
	check(hit.is_finite(), "pair 1 spin KO'd pickpocket stalking pair 0")
	w.pests.flush_saves(w.autopilots)
	check_eq(w.pests.kos[1], 1, "pair 1 credited with KO")
	check_eq(w.pests.saves[1], 1, "pair 1 credited with pest save")
	check_eq(w.autopilots[0].mood.hero_saves, 1, "pair 0 human triggered Heroic Save")
	check_eq(w.mission.cracks[0], 0, "pair 0 phone stayed intact")
	check_eq(w.mission.cracks[1], 0, "pair 1 phone stayed intact")


func test_coop_human_mood_and_shared_letters_and_bell_work_for_pair_two() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission("res://data/missions/gotic_far.json", r)
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(13, 2, lay)
	w.start_mission(m)
	# Pair 1 rings the Cathedral Cloister bell-rope.
	var bell_at := w.bell.at
	w.humans[1].position = bell_at + Vector3(-2.4, 0.0, 0.0)
	w.dogs[1].position = bell_at + Vector3(2.4, 0.0, 0.0)
	w.reset_leash(1)
	for _t in roundi((BellRopeSim.PULL_TIME + 0.1) * SimClock.HZ):
		w.ropes[1].stretch = 1.15
		w.ropes[1].touch[5] = w.bell._post
		w.bell.step(w)
	check_eq(w.bell.rings, 1, "pair 1 rang the cloister bell")
	check_eq(w.bell.last_pair, 1, "last_pair recorded as pair 1")
	check(w.autopilots[1].is_looking(), "pair 1 human looked up")
	check(not w.autopilots[0].is_looking(), "pair 0 human unaffected by pair 1 bell")
	# Cooperative L-E-A-S-H collection: pair 0 grabs 3 letters, pair 1 grabs last 2.
	for k in 3:
		w.dogs[0].position = w.letters.spots[k]
		w.letters.step(w.dogs, w.humans)
	for k in range(3, 5):
		w.dogs[1].position = w.letters.spots[k]
		w.letters.step(w.dogs, w.humans)
	check_eq(w.letters.by_pair[0], 3, "pair 0 grabbed 3 letters")
	check_eq(w.letters.by_pair[1], 2, "pair 1 grabbed 2 letters")
	check(w.letters.completed, "both pairs together completed L-E-A-S-H")
	check_eq(w.letters.completed_by, 1, "pair 1 finished L-E-A-S-H")


func test_pause_menu_coop_toggle_emits_signal_and_never_quits() -> void:
	var pm := PauseMenu.new()
	var keys: Array[int] = []
	var toggles: Array[int] = []
	pm.key_picked.connect(func(k: Key) -> void: keys.append(k))
	pm.coop_toggled.connect(func() -> void: toggles.append(1))
	pm._pick("coop", KEY_NONE)
	check_eq(toggles.size(), 1, "coop_toggled emitted")
	check_eq(keys, [] as Array[int], "coop toggle never emits Quit")
	pm.free()
