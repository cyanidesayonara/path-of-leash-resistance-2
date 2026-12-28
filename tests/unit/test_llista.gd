extends TestCase
## The Llista (docs/specs/llista.md): every barri's list loads against its
## layout, every place on it is in reach of the leash from the walk's route
## and clear of solids, items are met from the sim's own state, met items
## start met, and watching never touches the state hash.

const WALKS := "res://data/missions"
const GRACIA := "res://data/llista/gracia.json"
## The leash's reel and the dog's reach past it: a place further than this
## from the route makes the dog drag the human off it.
const REACH := 6.0  # m


func _load(path: String) -> Array:
	var r := DataReader.new()
	var got := LlistaFiles.load_llista(path, r)
	check_eq(r.errors, [] as Array[String], "%s loads" % path.get_file())
	return got


func test_every_list_loads_with_core_items_and_hints() -> void:
	var paths := LlistaFiles.paths()
	check_eq(paths.size(), 16, "a list for each of the sixteen barris")
	var stations: Array[String] = []
	for path in paths:
		var got := _load(path)
		var l: Llista = got[0]
		if l == null:
			continue
		check(l.core_ids().size() >= 3, "%s has core items" % l.id)
		check(l.size() >= 12, "%s has a dozen items or more" % l.id)
		check_eq(l.hidden.count(1), 3, "%s hides three finds" % l.id)
		check(not stations.has(l.station), "%s has its own station" % l.id)
		stations.append(l.station)
		check_eq(LlistaFiles.path_at(l.station), path, "%s is found by its station" % l.id)


func test_every_place_is_in_reach_of_the_route_and_clear_of_solids() -> void:
	for path in LlistaFiles.paths():
		var got := _load(path)
		var l: Llista = got[0]
		var lay: Layout = got[1]
		if l == null:
			continue
		var routes := _walked(path, lay)
		check(routes.has(l.mission.route), "%s follows a walk of its barri" % l.id)
		for g in l.mission.goals:
			if g.kind != MissionGoal.Kind.VISIT:
				continue
			var off := INF
			for route in routes:  # met in any walk
				if g.area != null:  # a plaza: any point of its paving will do
					off = minf(off, _area_off_route(route, g.area))
				else:
					off = minf(off, _off_route(route, g.at) - g.radius)
			check(off <= REACH, "%s %s is %.1f m past every walk's route" % [l.id, g.id, off])
			for s in lay.solids:
				if s.kind.id == "deck":
					continue  # a roof over the place
				var d := Vector2(g.at.x - s.center.x, g.at.z - s.center.z)
				var inside := absf(d.x) < s.half.x + 0.3 and absf(d.y) < s.half.z + 0.3
				# solids low beside where she stands are ground: paving, sand, water under a barrier
				# a plaza's big circle may hold a lamp; a find's small one may not
				check(
					(
						s.top() - g.at.y < 0.85
						or g.radius > 2.0
						or g.area != null
						or s.yaw != 0.0
						or not inside
					),
					"%s %s is clear of %s" % [l.id, g.id, s.id]
				)


func test_items_are_met_from_the_sim_and_saved_ones_start_met() -> void:
	var got := _load(GRACIA)
	var l: Llista = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(1, 1, lay)
	var watch := LlistaWatch.new(l, w, ["five_virreina"] as Array[String])
	check(watch.is_met(l.ids().find("five_virreina")), "a saved item starts met")
	check_eq(watch.met_count(), 1, "only it")
	w.dogs[0].position = lay.anchors["find_cinema"]
	var fresh := watch.step(w)
	check(fresh.has("find_cinema"), "standing on a find meets it")
	check(not fresh.has("five_virreina"), "a saved item is not met again")
	check(watch.step(w).is_empty(), "an item is met once")


func test_a_plaza_is_reached_at_its_edge_and_not_by_starting_on_it() -> void:
	var got := _load(GRACIA)
	var l: Llista = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(1, 1, lay)
	var area := lay.solid("plaza_diamant")
	var inside := area.center - Vector3(area.half.x - 0.5, 0.0, 0.0)
	w.dogs[0].position = inside
	var watch := LlistaWatch.new(l, w)
	check(not watch.step(w).has("five_diamant"), "a walk that starts there has not arrived")
	w.dogs[0].position = inside - Vector3(1.0, 0.0, 0.0)
	check(not watch.step(w).has("five_diamant"), "the street outside is not the plaza")
	w.dogs[0].position = inside
	check(watch.step(w).has("five_diamant"), "half a meter in is")


func test_watching_leaves_the_state_hash_alone() -> void:
	var got := _load(GRACIA)
	var l: Llista = got[0]
	var lay: Layout = got[1]
	var plain := SimWorld.new(3, 1, lay)
	var watched := SimWorld.new(3, 1, lay)
	var watch := LlistaWatch.new(l, watched)
	var input := InputFrame.new()
	input.move = Vector2(0.4, 1.0)
	for _i in 240:
		plain.step([input])
		watched.step([input])
		watch.step(watched)
	check_eq(watched.state_hash(), plain.state_hash(), "the hash is the same watched or not")


func test_a_combo_item_needs_one_banked_chain_worth_its_points() -> void:
	var got := _load(GRACIA)
	var l: Llista = got[0]
	var lay: Layout = got[1]
	var i := l.ids().find("big_combo")
	check(i >= 0, "Gràcia lists a combo")
	check_eq(l.mission.goals[i].kind, MissionGoal.Kind.COMBO, "read as a combo")
	var w := SimWorld.new(1, 1, lay)
	var watch := LlistaWatch.new(l, w)
	w.combos[0].last_banked = int(l.mission.goals[i].amount) - 1
	check(not watch.step(w).has("big_combo"), "a point short is not enough")
	w.combos[0].last_banked = int(l.mission.goals[i].amount)
	check(watch.step(w).has("big_combo"), "its points are")


func test_lists_reject_repeats_hints_missing_and_no_core() -> void:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout("res://data/layouts/gracia_loop.json", r)
	var doc := {
		"id": "x",
		"title": "X",
		"station": "gracia",
		"layout": "res://data/layouts/gracia_loop.json",
		"goals":
		[
			{"id": "a", "kind": "whirl", "label": "A"},
			{"id": "a", "kind": "whirl", "label": "A again"},
			{"id": "h", "kind": "visit", "anchor": "find_cat", "hidden": true, "label": "H"},
		],
	}
	Llista.from_dict(doc, lay, "x", r)
	var text := "\n".join(r.errors)
	check(text.contains("listed twice"), "a repeat is caught")
	check(text.contains("needs a hint"), "a hidden item without a hint is caught")
	check(text.contains("core item"), "a list with no core item is caught")


func test_the_panel_shows_hints_until_found() -> void:
	var hid := {"label": "The cat", "hidden": true, "hint": "Look up.", "met": false}
	check(LlistaPanel.row_text(hid).contains("Look up."), "a hidden item shows its hint")
	hid["met"] = true
	check_eq(LlistaPanel.row_text(hid), "The cat", "found, it shows its name")


## The routes of all the walks on a list's layout.
static func _walked(path: String, lay: Layout) -> Array[Array]:
	var r := DataReader.new()
	var home := r.text(LayoutFiles.read_json(path, r), "layout", path)
	var out: Array[Array] = []
	for f in DirAccess.get_files_at(WALKS):
		var doc := LayoutFiles.read_json(WALKS.path_join(f), r)
		if f.ends_with(".json") and r.text(doc, "layout", f, "", false) == home:
			out.append(lay.route(r.text(doc, "route", f, "route", false)))
	return out


static func _area_off_route(route: Array[Vector3], area: Solid) -> float:
	var least := INF
	for i in route.size() - 1:
		for k in 41:
			least = minf(least, Collide.gap(area, route[i].lerp(route[i + 1], k / 40.0)))
	return least


static func _off_route(route: Array[Vector3], p: Vector3) -> float:
	var best := INF
	var q := Vector2(p.x, p.z)
	for i in route.size() - 1:
		var a := Vector2(route[i].x, route[i].z)
		var b := Vector2(route[i + 1].x, route[i + 1].z)
		best = minf(best, q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b)))
	return best


func test_the_footer_says_what_the_core_is_for() -> void:
	var panel := LlistaPanel.new()
	panel.set_counts_for_stamp(false)
	panel._ready()
	check_eq(panel._foot.text, LlistaPanel.FOOT_PRIDE, "Gràcia's list is for the nose")
	panel.set_counts_for_stamp(true)
	check_eq(panel._foot.text, LlistaPanel.FOOT_STAMPS, "past Gràcia the core stamps the card")
	panel.free()
	var net := SessionUi.network()
	check(not net.items.has("gracia"), "Gràcia's core does not count")
	check(net.items.has("gotic"), "the Gòtic's does")
