extends TestCase
## L-E-A-S-H collectible letters & Dollhouse menu wiring (backlog 90):
## (a) LeashLettersSim sorts L-E-A-S-H, lets either dog or flung human scoop
##     letters, awards Trick.LEASH_WORD on completion, hashes deterministically,
##     and completes MissionGoal.Kind.LETTERS.
## (b) All 3 playable 2.5D Dollhouse stages appear in MissionMenu.WALKS and
##     data/network.json under Gràcia, Sagrada Família, and L'Eixample.


func test_leash_letters_pickup_combo_and_goal_completion() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission("res://data/missions/dollhouse_gracia.json", r)
	check_eq(r.errors, [] as Array[String], "dollhouse_gracia loads cleanly")
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(7, 1, lay)
	check(w.letters != null, "dollhouse_gracia activates LeashLettersSim")
	if w.letters == null:
		return
	check_eq(w.letters.glyphs, ["L", "E", "A", "S", "H"] as Array[String], "L-E-A-S-H order")
	w.start_mission(m)
	var h0 := w.state_hash()
	# Dog grabs L, E, A, S; human grabs H (e.g. mid-whirl or awning slide).
	for k in 4:
		w.dogs[0].position = w.letters.spots[k]
		w.letters.step(w.dogs, w.humans)
	check_eq(w.letters.found, 4, "dog collected first four letters")
	check(not w.letters.completed, "not complete until H is collected")
	check(w.state_hash() != h0, "letter state is included in SimWorld.state_hash")
	w.humans[0].position = w.letters.spots[4]
	w.letters.step(w.dogs, w.humans)
	check_eq(w.letters.found, 5, "human collected fifth letter H")
	check(w.letters.completed, "L-E-A-S-H word completed")
	w.combos[0].step(w, SimClock.DT)
	check(
		w.combos[0].tricks.has(ComboSim.Trick.LEASH_WORD),
		"completing L-E-A-S-H awards LEASH_WORD combo trick"
	)
	w.mission.step(w)
	var letters_done := false
	for i in m.goals.size():
		if m.goals[i].kind == MissionGoal.Kind.LETTERS and w.mission.done[i] == 1:
			letters_done = true
	check(letters_done, "Kind.LETTERS mission goal checked off")


func test_dollhouse_stages_are_in_walks_menu_and_network() -> void:
	var net := Progression.load_network()
	check_eq(net.errors, [] as Array[String], "network.json loads cleanly")
	var expected: Dictionary[String, String] = {
		"res://data/missions/dollhouse_gracia.json": "gracia",
		"res://data/missions/dollhouse_sagrada.json": "sagrada",
		"res://data/missions/dollhouse_metro.json": "eixample",
	}
	for path: String in expected:
		check_eq(net.station_of(path), expected[path], "%s sits at %s" % [path, expected[path]])
		check(
			MissionMenu.WALKS.any(func(w: Dictionary) -> bool: return w["path"] == path),
			"%s listed in MissionMenu.WALKS" % path
		)
