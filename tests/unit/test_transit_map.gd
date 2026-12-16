extends TestCase
## Barcelona Metro transit map overlay (docs/WORLD_MAP.md Principle 6).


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
