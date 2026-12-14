extends TestCase
## Missions as data (docs/specs/missions.md): a mission loads and is checked
## against its layout, its goals are met from the sim's own state, a yank
## cracks the phone and the third breaks it, a finish scores stars, and the
## mission is in the state hash.

const LAP := "res://data/missions/plaza_lap.json"
const PLAZA := "res://data/layouts/placa_del_sol.json"


func _load() -> Array:
	var r := DataReader.new()
	var got := MissionFiles.load_mission(LAP, r)
	check_eq(r.errors, [] as Array[String], "the lap loads")
	return got


func _world(players := 1) -> SimWorld:
	var got := _load()
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(1, players, lay)
	w.start_mission(m)
	return w


## The errors loading `doc` against the plaza.
func _errors(doc: Dictionary) -> String:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(PLAZA, r)
	Mission.from_dict(doc, lay, "m", r)
	return "; ".join(r.errors)


static func _doc(goal: Dictionary) -> Dictionary:
	return {"id": "m", "title": "M", "layout": PLAZA, "goals": [goal]}


func test_the_plaza_lap_loads() -> void:
	var m: Mission = _load()[0]
	check_eq(m.title, "A lap of the plaza", "its title")
	check_eq(m.goals.size(), 5, "five goals")
	check_eq(m.route.size(), 12, "the plaza's route")
	check_eq(m.cracks, 3, "three cracks to a broken phone")


func test_a_bad_record_says_what_is_missing() -> void:
	var visit := {"id": "g", "label": "G", "kind": "visit", "anchor": "nowhere"}
	check("no anchor nowhere" in _errors(_doc(visit)), "a missing anchor")
	var wound := {"id": "g", "label": "G", "kind": "wrap", "solid": "no_lamp"}
	check("no solid no_lamp" in _errors(_doc(wound)), "a missing solid")
	var odd := {"id": "g", "label": "G", "kind": "juggle"}
	check("unknown kind juggle" in _errors(_doc(odd)), "an unknown kind")
	var doc := _doc({"id": "g", "label": "G", "kind": "scatter"})
	doc["route"] = "detour"
	check("no route detour_0" in _errors(doc), "a missing route")
	check("goals" in _errors({"id": "m", "title": "M", "layout": PLAZA}), "no goals")


func test_the_mission_starts_every_pair_at_its_start() -> void:
	var w := _world(2)
	var m := w.mission.mission
	check(w.dogs[0].position.distance_to(m.start_dog) < 1e-6, "the dog at its start")
	check(
		w.humans[1].position.distance_to(m.start_human + SimWorld.PAIR_OFFSET) < 1e-6,
		"pair 2 beside"
	)
	check_eq(w.humans[0].route.size(), m.route.size(), "the human wants the route")
	check_eq(w.mission.cracks.size(), 2, "a phone each")


func test_a_visit_is_done_when_a_dog_gets_there_and_stays_done() -> void:
	var w := _world()
	var terrace := w.mission.mission.goals[0]
	w.dogs[0].position = terrace.at + Vector3(0.5, 0.0, 0.0)
	w.mission.step(w)
	check_eq(w.mission.done[0], 1, "done on arrival")
	w.dogs[0].position = terrace.at + Vector3(9.0, 0.0, 0.0)
	w.mission.step(w)
	check_eq(w.mission.done[0], 1, "still done after leaving")
	check_eq(w.mission.goals_done(), 1, "one goal")


func test_a_wrap_counts_the_leash_turns_round_the_solid() -> void:
	var w := _world()
	var lamp := w.mission.mission.goals[2]
	var rope := w.ropes[0]
	for i in RopeSim.N:
		var a := 1.25 * TAU * i / float(RopeSim.N - 1)
		rope.points[i] = lamp.at + Vector3(cos(a), 0.5, sin(a)) * 0.4
	check_near(absf(MissionSim.turns_round(rope, lamp.at)), 1.25, 0.02, "a turn and a quarter")
	w.mission.step(w)
	check_eq(w.mission.done[2], 1, "wound once round: done")


func test_bursts_and_whirls_count_from_the_start() -> void:
	var w := _world()
	w.flock.bursts += 1
	w.whirls[0].state = WhirlSim.State.WHIRLING
	w.mission.step(w)
	check_eq(w.mission.done[3], 1, "the pigeons scattered")
	check_eq(w.mission.done[4], 1, "a whirl begun")
	w.mission.step(w)
	check_eq(w.mission.whirls, 1, "one whirl, counted once")


func test_leash_yanks_do_not_crack_the_phone() -> void:
	var w := _world()
	for _n in 3:
		w.tugs[0].state = TugSim.Conv.YANK
		w.mission.step(w)
		w.tugs[0].state = TugSim.Conv.CALM
		w.mission.step(w)
	check_eq(w.mission.cracks[0], 0, "normal leash yanks leave the phone whole")
	check_eq(w.mission.state, MissionSim.State.PLAYING, "still playing after yanks")


func test_three_bumps_break_the_phone_and_fail_the_mission() -> void:
	var w := _world()
	for n in 3:
		check_eq(w.mission.state, MissionSim.State.PLAYING, "playing before bump %d" % (n + 1))
		w.autopilots[0].bumps += 1
		w.mission.step(w)
		w.mission.step(w)
		check_eq(w.mission.cracks[0], n + 1, "bump %d cracks it" % (n + 1))
	check_eq(w.mission.state, MissionSim.State.FAILED, "broken: failed")
	check_eq(w.mission.stars(), 0, "no stars")
	w.dogs[0].position = w.mission.mission.goals[1].at
	w.mission.step(w)
	check_eq(w.mission.done[1], 0, "a failed mission stops scoring")


func test_the_finish_scores_stars() -> void:
	var w := _world()
	w.mission.done[0] = 1
	w.mission.done[1] = 1
	w.humans[0].arrived = true
	w.mission.step(w)
	check_eq(w.mission.state, MissionSim.State.FINISHED, "home: finished")
	check_eq(w.mission.ended, w.tick, "on this tick")
	check_eq(w.mission.stars(), 1, "two of five: one star")
	w.mission.done[2] = 1
	check_eq(w.mission.stars(), 2, "three of five: two")
	w.mission.done.fill(1)
	check_eq(w.mission.stars(), 3, "all five: three")


func test_a_human_told_to_stand_still_is_not_home() -> void:
	var w := _world()
	w.humans[0].start(w.humans[0].position, [] as Array[Vector3])
	w.mission.step(w)
	check_eq(w.mission.state, MissionSim.State.PLAYING, "an empty route is not a finish")


func test_the_mission_is_in_the_hash() -> void:
	var a := _world()
	var b := _world()
	check_eq(a.state_hash(), b.state_hash(), "same missions, same hash")
	b.mission.done[0] = 1
	check(a.state_hash() != b.state_hash(), "a goal done changes it")
	var r := DataReader.new()
	var free := SimWorld.new(1, 1, LayoutFiles.load_layout(PLAZA, r))
	var again := SimWorld.new(1, 1, LayoutFiles.load_layout(PLAZA, r))
	check_eq(free.state_hash(), again.state_hash(), "no mission: hashes as before")


func test_the_hud_says_goals_phone_and_end() -> void:
	var w := _world()
	var text := MissionHud.describe(w.mission)
	check(text.begins_with("A lap of the plaza\n[ ] Sniff under"), "title, then the goals undone")
	check("Phone: whole" in text, "the phone whole")
	w.mission.done[0] = 1
	w.mission.cracks[0] = 2
	text = MissionHud.describe(w.mission)
	check("[x] Sniff under the terrace tables" in text, "a goal done")
	check("Phone: cracked twice" in text, "the phone cracked twice")
	w.mission.done.fill(1)
	w.humans[0].arrived = true
	w.mission.step(w)
	check("Home. 3 stars of 3. R to walk it again." in MissionHud.describe(w.mission), "stars")
	check_eq(MissionHud.phone(3, 3), "broken", "the third crack breaks it")


func test_business_goals_by_count_and_by_solid() -> void:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(PLAZA, r)
	var doc := {
		"id": "m",
		"title": "M",
		"layout": PLAZA,
		"goals":
		[
			{"id": "s", "label": "S", "kind": "sniff", "count": 2},
			{"id": "m", "label": "M", "kind": "mark", "solid": "lamp_centre"},
			{"id": "d", "label": "D", "kind": "dig"},
		]
	}
	var m := Mission.from_dict(doc, lay, "m", r)
	check_eq(r.errors, [] as Array[String], "it loads")
	var w := SimWorld.new(1, 1, lay)
	w.business.sniffs = 5  # before the start: not counted
	w.start_mission(m)
	w.business.sniffs += 1
	w.mission.step(w)
	check_eq(w.mission.done[0], 0, "one sniff since the start of two")
	w.business.sniffs += 1
	w.mission.step(w)
	check_eq(w.mission.done[0], 1, "two")
	var other := w.business.spots.find(lay.solid("lamp_1"))
	w.business.done[0][other] = DogBusiness.Act.MARK
	w.business.marks += 1
	w.mission.step(w)
	check_eq(w.mission.done[1], 0, "a mark elsewhere is not the lamp's")
	w.business.done[0][w.business.spots.find(lay.solid("lamp_centre"))] = DogBusiness.Act.MARK
	w.mission.step(w)
	check_eq(w.mission.done[1], 1, "the centre lamp marked")
	w.business.digs += 1
	w.mission.step(w)
	check_eq(w.mission.done[2], 1, "a dig")


func test_a_business_goal_at_a_solid_that_does_not_offer_it_fails() -> void:
	var dig := {"id": "g", "label": "G", "kind": "dig", "solid": "lamp_centre"}
	check("lamp_centre is not a spot to dig" in _errors(_doc(dig)), "a lamppost does not dig")
