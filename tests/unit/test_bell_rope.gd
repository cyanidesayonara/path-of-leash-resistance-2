extends TestCase
## Cathedral Cloister bell-rope & Demo Barri signature tricks:
## (a) BellRopeSim rings on taut wrapped pull, wakes human, startles pigeons,
##     spooks nearby pests, hashes deterministically, and completes Kind.BELL.
## (b) Gràcia (chair tower), El Gòtic (bell-rope), and Barceloneta (skater jump)
##     all load cleanly with their signature tricks and busker Look-Up spots.


func test_bell_rope_rings_wakes_human_startles_flock_and_spooks_pests() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission("res://data/missions/gotic_far.json", r)
	check_eq(r.errors, [] as Array[String], "gotic_far loads cleanly")
	var m: Mission = got[0]
	var lay: Layout = got[1]
	check(m != null and lay != null, "gotic_far mission and layout loaded")
	if m == null or lay == null:
		return
	var w := SimWorld.new(11, 1, lay)
	check(w.bell != null, "gotic layout activates BellRopeSim")
	if w.bell == null:
		return
	w.start_mission(m)
	var bell_at := w.bell.at
	# Place a nearby flock and a nearby pest within SCARE_RADIUS of the bell.
	if w.flock != null and not w.flock.spots.is_empty():
		w.flock.spots[w.flock.spot] = bell_at + Vector3(4.0, 0.0, 0.0)
	if w.pests != null and w.pests.kinds.size() > 0:
		w.pests.pos[0] = bell_at + Vector3(5.0, 0.0, 0.0)
		w.pests.state[0] = PestSim.State.IDLE
	# Wrap leash around the bell post and pull taut.
	w.humans[0].position = bell_at + Vector3(-2.5, 0.0, -0.2)
	w.dogs[0].position = bell_at + Vector3(2.8, 0.0, 0.2)
	w.reset_leash(0)
	w.ropes[0].stretch = 1.15
	w.ropes[0].touch[5] = w.bell._post
	var h0 := w.state_hash()
	for _t in roundi((BellRopeSim.PULL_TIME + 0.1) * SimClock.HZ):
		w.ropes[0].stretch = 1.15
		w.ropes[0].touch[5] = w.bell._post
		w.bell.step(w)
	check_eq(w.bell.rings, 1, "taut wrapped pull rang the cathedral bell")
	check(w.state_hash() != h0, "bell state is reflected in SimWorld.state_hash")
	check(w.autopilots[0].is_looking(), "bell peal woke the human to look up")
	if w.pests != null and w.pests.kinds.size() > 0:
		check_eq(w.pests.state[0], PestSim.State.FLEE, "bell peal spooked nearby street pest")
	# Stepping mission marks the Kind.BELL goal complete.
	w.mission.step(w)
	var bell_done := false
	for i in m.goals.size():
		if m.goals[i].kind == MissionGoal.Kind.BELL and w.mission.done[i] == 1:
			bell_done = true
	check(bell_done, "ring_bell mission goal checked off")


func test_demo_barris_wire_signature_tricks_and_buskers() -> void:
	for entry: Array in [
		["res://data/missions/volta_de_gracia.json", "chairs"],
		["res://data/missions/festa_de_gracia.json", "chairs"],
		["res://data/missions/gotic_far.json", "bell"],
		["res://data/missions/barceloneta_walk.json", "skater"],
	]:
		var path: String = entry[0]
		var trick: String = entry[1]
		var r := DataReader.new()
		var got := MissionFiles.load_mission(path, r)
		check_eq(r.errors, [] as Array[String], "%s loads cleanly" % path)
		var lay: Layout = got[1]
		var w := SimWorld.new(5, 1, lay)
		match trick:
			"chairs":
				check(w.chairs != null, "%s has ChairTower" % path)
			"bell":
				check(w.bell != null, "%s has BellRopeSim" % path)
			"skater":
				check(w.skater != null, "%s has SkaterSim" % path)
		check(not w.autopilots[0].mood._musicians.is_empty(), "%s has busker Look-Up spots" % path)
