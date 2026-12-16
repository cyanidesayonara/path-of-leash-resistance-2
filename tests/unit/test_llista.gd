extends TestCase
## The Llista (docs/specs/llista.md): Gràcia's list as data, items met in
## the world and kept in the save, finds hidden until found, the map's lines.

const GRACIA := "res://data/llista/gracia.json"


func _gracia() -> Array:
	var r := DataReader.new()
	var got := MissionFiles.load_mission(GRACIA, r)
	check_eq(r.errors, [] as Array[String], "Gràcia's Llista loads against its layout")
	return got


func test_gracias_list_is_a_list() -> void:
	var entry := LlistaFiles.entry(GRACIA)
	check_eq(entry["station"], "gracia", "it is Gràcia's")
	var items: Array = entry["items"]
	check(items.size() >= 10 and items.size() <= 15, "10-15 items (%d)" % items.size())
	var ids: Array[String] = []
	var hidden := 0
	for v: Variant in items:
		var item: Dictionary = v
		var id := str(item["id"])
		check(not ids.has(id), "id %s is unique" % id)
		ids.append(id)
		hidden += 1 if item["hidden"] else 0
	check(hidden >= 1, "it holds finds (%d)" % hidden)
	var net := Progression.load_network()
	check_eq(net.llista_at("gracia"), GRACIA, "the network names it")
	_gracia()


func test_items_are_met_in_any_walk_and_never_end() -> void:
	var got := _gracia()
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(3, 1, lay)
	w.start_llista(m)
	var reach := -1
	for g in m.goals.size():
		if m.goals[g].id == "find_castellers":
			reach = g
	check(reach >= 0, "Gràcia's list has the castellers find, a radius visit")
	w.dogs[0].position = m.goals[reach].at
	w.humans[0].start(m.goals[reach].at + Vector3(1.0, 0.0, 0.0), [] as Array[Vector3])
	w.reset_leash(0)
	w.step([InputFrame.make(Vector2.ZERO)])
	check_eq(w.llista.done[reach], 1, "standing at the practice meets it")
	w.autopilots[0].bumps += 9
	for h in w.humans:
		h.arrived = true
	w.step([InputFrame.make(Vector2.ZERO)])
	check_eq(w.llista.state, MissionSim.State.PLAYING, "no crack or arrival ends a Llista")
	var plain := SimWorld.new(3, 1, lay)
	plain.dogs[0].position = w.dogs[0].position
	plain.dogs[0].velocity = w.dogs[0].velocity
	var without := SimWorld.new(3, 1, lay)
	var with_list := SimWorld.new(3, 1, lay)
	with_list.start_llista(m)
	for _i in 30:
		without.step([InputFrame.make(Vector2(0.5, 0.0))])
		with_list.step([InputFrame.make(Vector2(0.5, 0.0))])
	check_eq(with_list.state_hash(), without.state_hash(), "the Llista only watches: no hash moves")


func test_the_save_keeps_what_was_met() -> void:
	var sp := SaveProgress.new()
	check(sp.record_llista("gracia", "reach_sol"), "a first meeting is new")
	check(not sp.record_llista("gracia", "reach_sol"), "a second is not")
	var tmp := "user://test_llista_save.json"
	sp.save_to(tmp)
	var back := SaveProgress.load_save(tmp)
	check_eq(Array(back.llista_met("gracia")), ["reach_sol"], "it round-trips")
	check(back.has_progress(), "a met item is progress")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	var old := SaveProgress.load_save("res://tests/fixtures/saves/v2_sample.json")
	check_eq(old.version, SaveProgress.VERSION, "a version 2 save migrates")
	check(old.llista.is_empty(), "with nothing met")


func test_finds_read_as_unknown_until_found() -> void:
	check_eq(
		TransitMap.llista_line({"label": "Find the castellers", "met": false, "hidden": true}),
		"[ ] ???",
		"a find unmet is ???"
	)
	check_eq(
		TransitMap.llista_line({"label": "Find the castellers", "met": true, "hidden": true}),
		"[x] Find the castellers",
		"found, it reads"
	)
	var items: Array = [
		{"label": "a", "met": true, "hidden": false},
		{"label": "b", "met": false, "hidden": false},
		{"label": "c", "met": true, "hidden": true},
		{"label": "d", "met": false, "hidden": true},
	]
	check_eq(TransitMap.llista_count(items), "LLISTA 2/4  (finds 1/2)", "the count")
	check_eq(LlistaToast.line("Find the castellers", true), "Found: Find the castellers", "toast")
	check_eq(LlistaToast.line("Reach Plaça del Sol", false), "Llista: Reach Plaça del Sol", "toast")


func test_the_map_lines_follow_the_save() -> void:
	var sp := SaveProgress.new()
	sp.record_llista("gracia", "find_castellers")
	var lines := LlistaUi.map_lines(Progression.load_network(), sp)
	check(lines.has("gracia"), "Gràcia has lines")
	var found := false
	for v: Variant in lines["gracia"]:
		var item: Dictionary = v
		if item["met"]:
			found = item["hidden"] and str(item["label"]).begins_with("Find the castellers")
	check(found, "the met find is marked met")


func test_every_llista_belongs_to_the_barri_that_names_it() -> void:
	var net := Progression.load_network()
	var named: Array[String] = []
	for at: String in net.barris:
		var path := net.llista_at(at)
		if path == "":
			continue
		named.append(path)
		var entry := LlistaFiles.entry(path)
		check(not entry.is_empty(), "%s reads" % path)
		check_eq(entry.get("station", ""), at, "%s is %s's" % [path, at])
		var ids: Array[String] = []
		for v: Variant in entry.get("items", []):
			var item: Dictionary = v
			check(not ids.has(str(item["id"])), "%s: id %s is unique" % [path, item["id"]])
			ids.append(str(item["id"]))
	for f in DirAccess.get_files_at("res://data/llista"):
		if f.ends_with(".json"):
			check(named.has("res://data/llista/" + f), "the network names %s" % f)


## Nothing is met by a walk the player does not play: the human walking
## the layout on their own, the dog dragged along (the title's backdrop).
func test_an_unplayed_walk_meets_nothing() -> void:
	var got := _gracia()
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(3, 1, lay)
	w.start_llista(m)
	for _i in roundi(120.0 * SimClock.HZ):
		w.step([InputFrame.make(Vector2.ZERO)])
	var met: Array[String] = []
	for g in m.goals.size():
		if w.llista.done[g] != 0:
			met.append(m.goals[g].id)
	check_eq(met, [] as Array[String], "two minutes left alone meet nothing")


## Santtu's PR 116 playtest: the banner named Plaça del Sol well before
## the item was met, in the plaza's middle. Reaching a plaza is stepping
## onto its paving, steered; dragged on, or starting on it, is not.
func test_a_plaza_is_reached_at_its_edge_by_walking_in() -> void:
	var got := _gracia()
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var sol := m.goals.map(func(g: MissionGoal) -> String: return g.id).find("reach_sol")
	var paving := lay.solid("plaza_sol")
	var edge := paving.center.x - paving.half.x
	var w := SimWorld.new(3, 1, lay)
	w.start_llista(m)
	_place(w, Vector3(edge - 2.0, paving.top(), paving.center.z))
	for _i in roundi(2.0 * SimClock.HZ):
		w.step([InputFrame.make(Vector2.ZERO)])
		if w.llista.done[sol] != 0:
			break
	check_eq(w.llista.done[sol], 0, "standing off the plaza: not reached")
	var steps := 0
	while w.llista.done[sol] == 0 and steps < roundi(5.0 * SimClock.HZ):
		w.step([InputFrame.make(Vector2.RIGHT)])
		steps += 1
	check_eq(w.llista.done[sol], 1, "walking in reaches it")
	check(
		w.dogs[0].position.x - edge < 1.0,
		"at the edge, not inside (%.2f m in)" % (w.dogs[0].position.x - edge)
	)
	var inside := SimWorld.new(3, 1, lay)
	inside.start_llista(m)
	_place(inside, paving.center)
	for _i in roundi(1.0 * SimClock.HZ):
		inside.step([InputFrame.make(Vector2.RIGHT)])
	check_eq(inside.llista.done[sol], 0, "starting on it is no arrival")
	var dragged := SimWorld.new(3, 1, lay)
	dragged.start_llista(m)
	_place(dragged, Vector3(edge - 2.0, paving.top(), paving.center.z))
	dragged.step([InputFrame.make(Vector2.ZERO)])
	# Carried over the edge: a step on the paving with the stick let go.
	_place(dragged, paving.center)
	dragged.step([InputFrame.make(Vector2.ZERO)])
	for _i in roundi(1.0 * SimClock.HZ):
		dragged.step([InputFrame.make(Vector2.RIGHT)])
	check_eq(dragged.llista.done[sol], 0, "carried in, then steered inside: no arrival")


func _place(w: SimWorld, at: Vector3) -> void:
	w.dogs[0].position = at
	w.dogs[0].velocity = Vector3.ZERO
	var h := w.humans[0]
	h.position = at + Vector3(-1.0, 0.0, 0.0)
	h.velocity = Vector3.ZERO
	h.start(h.position, [] as Array[Vector3])
	w.reset_leash(0)


## No item is met the moment a Gràcia walk starts.
func test_no_walk_starts_on_an_item() -> void:
	var llista: Mission = _gracia()[0]
	for f in DirAccess.get_files_at("res://data/missions"):
		var r := DataReader.new()
		var got := MissionFiles.load_mission("res://data/missions/" + f, r)
		var walk: Mission = got[0] if not got.is_empty() else null
		if walk == null or walk.layout_path != llista.layout_path:
			continue
		var walk_lay: Layout = got[1]
		var w := SimWorld.new(3, 1, walk_lay)
		w.start_mission(walk)
		var l2: Mission = MissionFiles.load_mission(GRACIA, DataReader.new())[0]
		w.start_llista(l2)
		w.step([InputFrame.make(Vector2.ZERO)])
		for g in l2.goals.size():
			check_eq(w.llista.done[g], 0, "%s: %s not met on tick 1" % [f, l2.goals[g].id])


## The session's side: an item met is saved to the session's save, shown,
## put on the map, and named for the results card; behind the title, not.
func test_a_session_keeps_and_shows_what_is_met() -> void:
	var got := _gracia()
	var m: Mission = got[0]
	var sess := Session.new()
	var lay: Layout = got[1]
	sess.world = SimWorld.new(3, 1, lay)
	sess.world.start_llista(m)
	sess.set_meta(LlistaUi.META, GRACIA)
	sess.progress = SaveProgress.new()
	sess.save_path = "user://test_llista_session.json"
	sess.transit_map = TransitMap.new()
	var reach := 0
	for g in m.goals.size():
		reach = g if m.goals[g].id == "reach_sol" else reach
	sess.world.llista.done[reach] = 1
	sess.title_screen = TitleScreen.new()
	LlistaUi.check(sess)
	check(sess.progress.llista_met("gracia").is_empty(), "behind the title nothing is kept")
	sess.title_screen.free()
	sess.title_screen = null
	LlistaUi.check(sess)
	check_eq(Array(sess.progress.llista_met("gracia")), ["reach_sol"], "kept in the save")
	var back := SaveProgress.load_save(sess.save_path)
	check_eq(Array(back.llista_met("gracia")), ["reach_sol"], "written to the session's save")
	check_eq(LlistaUi.met_this_walk(sess), ["Reach Plaça del Sol"] as Array[String], "for the card")
	var lines: Array = sess.transit_map.llista_at.get("gracia", [])
	var on_map := false
	for v: Variant in lines:
		var item: Dictionary = v
		on_map = on_map or (item["met"] and item["label"] == "Reach Plaça del Sol")
	check(on_map, "the map shows it met")
	LlistaUi.check(sess)
	check_eq(LlistaUi.met_this_walk(sess).size(), 1, "met once, named once")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(sess.save_path))
	sess.transit_map.free()
	sess.free()
