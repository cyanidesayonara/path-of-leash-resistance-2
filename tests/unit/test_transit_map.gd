extends TestCase
## Barcelona Metro transit map overlay (docs/WORLD_MAP.md Principle 6).

const GEGANT := "res://data/bosses/el_gegant.json"


func test_transit_map_has_barcelona_lines_and_toggles() -> void:
	check(TransitMap.LINE_COLORS.has("L3"), "L3 green line present")
	check(TransitMap.LINE_COLORS.has("L4"), "L4 yellow line present")
	check(TransitMap.LINE_COLORS.has("L5"), "L5 blue line present")
	check(TransitMap.LINE_COLORS.has("FGC"), "FGC line present")
	var tm := TransitMap.new()
	check(not tm.visible, "hidden initially")
	check(tm.toggle(), "T opens transit map")
	check(tm.handle_key(KEY_ESCAPE), "Esc closes transit map")
	check(not tm.visible, "closed after Esc")
	tm.free()


func test_esc_closing_transit_map_is_consumed_by_session() -> void:
	var sess := Session.new()
	sess.transit_map = TransitMap.new()
	sess.add_child(sess.transit_map)
	sess.transit_map.toggle()
	check(sess.transit_map.visible, "transit map opened")
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	check(sess.handle_unhandled_key(ev), "Esc consumed while transit map is open")
	check(not sess.transit_map.visible, "Esc closes transit map")
	check(not sess.handle_unhandled_key(ev), "Esc passes through once transit map is closed")
	sess.free()


func test_locked_station_lists_no_walks() -> void:
	var tm := TransitMap.new()
	var net := Progression.load_network()
	tm.set_network(net.stations, net.routes)
	var walks: Dictionary[String, Array] = {
		"gracia": [{"path": "res://data/missions/first_walk.json", "title": "First"}],
		"park_guell": [{"path": "res://data/missions/park_guell_walk.json", "title": "Park"}],
	}
	tm.set_state(["gracia"] as Array[String], [] as Array[String], walks, "park_guell")
	check_eq(tm.selected, "gracia", "a locked station is never the one selected")
	tm.select_station("park_guell")
	check_eq(tm.selected, "gracia", "a locked station cannot be picked")
	tm.free()


func test_counts_say_walks_and_the_llista() -> void:
	var tm := TransitMap.new()
	var counts: Dictionary[String, Dictionary] = {
		"gracia": {"walked": 2, "walks": 4, "met": 9, "items": 15},
		"gotic": {"walked": 0, "walks": 2, "met": 0, "items": 0},
	}
	tm.set_counts(counts)
	check_eq(tm.count_line("gracia"), "2 of 4 walks  ·  Goals 9 of 15", "both counts")
	check_eq(tm.count_line("gotic"), "0 of 2 walks", "no list, no list count")
	check_eq(tm.count_line("raval"), "", "a station with no barri says nothing")
	check_eq(TransitMap.stars_text(0), "not walked yet", "a walk not finished")
	check_eq(TransitMap.stars_text(1), "1 star", "one star, singular")
	check_eq(TransitMap.stars_text(3), "3 stars", "three stars")
	tm.free()


func test_the_session_counts_every_barris_walks_and_list() -> void:
	var sess := Session.new()
	sess.transit_map = TransitMap.new()
	sess.progress = SaveProgress.new()
	sess.progress.record_walk("res://data/missions/first_walk.json", 3)
	var met: Array[String] = ["sniff_clock"]
	sess.progress.record_llista("gracia", met)
	SessionUi.refresh_map(sess)
	var c: Dictionary = sess.transit_map.counts["gracia"]
	check_eq(c["walked"], 1, "the first walk finished")
	check_eq(c["walks"], 5, "of Gràcia's five, the dollhouse with them")
	check_eq(c["met"], 1, "one item met")
	var items: int = c["items"]
	check(items >= 10, "of a list of ten or more")
	for at: String in sess.transit_map.counts:
		var each: Dictionary = sess.transit_map.counts[at]
		var walks: int = each["walks"]
		check(walks >= 2, "%s has a second walk" % at)
	var gracia: Array = sess.transit_map.walks_at["gracia"]
	var first: Dictionary = gracia[0]
	check_eq(first["stars"], 3, "a walk carries its stars to the map")
	sess.transit_map.free()
	sess.free()


func test_a_stamp_lands_once_and_waits_for_the_llista_core() -> void:
	var sess := Session.new()
	sess.transit_map = TransitMap.new()
	sess.progress = SaveProgress.new()
	sess.save_path = ""
	sess.progress.record_walk("res://data/missions/first_walk.json", 1)
	var got := SessionUi.claim_stamp(sess)
	check_eq(got["stamp"], "gracia", "the tutorial walk stamps Gràcia")
	var opened: Array[String] = got["opened"]
	check(opened.has("park_guell"), "and opens its lines")
	check_eq(SessionUi.claim_stamp(sess)["stamp"], "", "a stamp lands once")
	sess.progress.record_walk("res://data/missions/park_guell_walk.json", 3)
	check_eq(SessionUi.claim_stamp(sess)["stamp"], "", "Park Güell's walk alone is not enough")
	var core: Array = SessionUi.network().items["park_guell"]
	var ids: Array[String] = []
	for id: String in core:
		ids.append(id)
	sess.progress.record_llista("park_guell", ids)
	check_eq(SessionUi.claim_stamp(sess)["stamp"], "park_guell", "with its core it lands")
	SessionUi.refresh_map(sess)
	check(sess.transit_map.stamped_ids.has("park_guell"), "the map shows it")
	sess.transit_map.free()
	sess.free()


func test_an_older_save_takes_its_stamps_as_shown() -> void:
	var sess := Session.new()
	sess.transit_map = TransitMap.new()
	sess.progress = SaveProgress.new()
	sess.save_path = ""
	sess.progress.record_walk("res://data/missions/first_walk.json", 1)
	sess.progress.stamps_known = false
	check_eq(SessionUi.claim_stamp(sess)["stamp"], "", "no film for a stamp already earned")
	check(sess.progress.stamps.has("gracia"), "but it is kept")
	sess.transit_map.free()
	sess.free()


func test_a_boss_wakes_when_its_barri_is_stamped() -> void:
	var sess := Session.new()
	sess.transit_map = TransitMap.new()
	sess.mission_menu = MissionMenu.new()
	sess.progress = SaveProgress.new()
	sess.save_path = ""
	SessionUi.refresh_map(sess)
	check(sess.transit_map.bosses.is_empty(), "nothing is awake on a new save")
	check(sess.mission_menu.is_locked(GEGANT), "nor in the walks menu")
	sess.progress.record_walk("res://data/missions/first_walk.json", 1)
	var got := SessionUi.claim_stamp(sess)
	var opened: Array[String] = got["opened"]
	check(SessionUi.stamp_line("gracia", opened).contains("awake"), "the card says so")
	check(
		not SessionUi.stamp_line("eixample", opened).contains("awake"), "and only where it is true"
	)
	SessionUi.refresh_map(sess)
	var there: Dictionary = sess.transit_map.bosses.get("gracia", {})
	check_eq(there.get("path"), GEGANT, "Gràcia stamped, the giant is out")
	check_eq(there.get("title"), "El Gegant", "by his name")
	check(not sess.transit_map.bosses.has("barceloneta"), "the gull waits for her own barri")
	check(not sess.mission_menu.is_locked(GEGANT), "the walks menu lets him in")
	check(sess.transit_map.count_line("gracia").ends_with("El Gegant awake"), "and it is said")
	sess.progress.record_walk(GEGANT, 2)
	SessionUi.refresh_map(sess)
	check(
		sess.transit_map.count_line("gracia").ends_with("El Gegant settled"), "until he is settled"
	)
	check_eq(SessionUi.claim_stamp(sess)["stamp"], "", "which stamps nothing")
	check(sess.progress.total_stars() <= MissionMenu.possible_stars(), "his stars are counted for")
	sess.transit_map.free()
	sess.mission_menu.free()
	sess.free()


func test_a_boss_is_picked_on_the_map() -> void:
	var tm := TransitMap.new()
	var net := Progression.load_network()
	tm.set_network(net.stations, net.routes)
	var open: Array[String] = ["gracia"]
	var walks: Dictionary[String, Array] = {"gracia": []}
	tm.set_state(open, open, walks, "gracia")
	tm.set_bosses({"gracia": {"path": GEGANT, "title": "El Gegant", "stars": 0}})
	tm._ready()
	var picked: Array[String] = []
	tm.walk_selected.connect(func(path: String) -> void: picked.append(path))
	var last: Button = tm.buttons().back()
	check_eq(last.text, "El Gegant  ·  awake", "his button is the last")
	last.pressed.emit()
	check_eq(picked, [GEGANT] as Array[String], "and it starts him")
	tm.free()


func test_the_metro_takes_you_to_a_boss() -> void:
	check_eq(
		MetroRide.destination_for("res://data/bosses/la_gavina.json")["stop"], "Barceloneta", "L4"
	)
	check(str(MetroRide.destination_for(GEGANT)["stop"]).contains("Gràcia"), "L3")


func test_the_stations_stand_on_land_and_badalona_is_up_the_coast() -> void:
	var at: Dictionary[String, Vector2] = {}
	for st in Progression.load_network().stations:
		var pt: Vector2 = st["pt"]
		at[str(st["id"])] = pt
		check(MapGround.is_land(pt), "%s is on dry land" % st["id"])
	check(not MapGround.is_land(Vector2(0.95, 0.9)), "the sea is at the bottom right")
	check(at["badalona"].x > at["sant_adria"].x, "Badalona is past Sant Adrià")
	check(at["badalona"].y < at["sant_adria"].y, "and farther up the coast")
