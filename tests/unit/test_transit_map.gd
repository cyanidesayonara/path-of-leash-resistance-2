extends TestCase
## Barcelona Metro transit map overlay (docs/WORLD_MAP.md Principle 6).


func test_transit_map_lists_barcelona_lines_and_opens_gracia() -> void:
	check(TransitMap.LINE_COLORS.has("L3"), "L3 green line present")
	check(TransitMap.LINE_COLORS.has("L4"), "L4 yellow line present")
	check(TransitMap.LINE_COLORS.has("L5"), "L5 blue line present")
	check(TransitMap.LINE_COLORS.has("FGC"), "FGC line present")
	var open_names: Array[String] = []
	for st in TransitMap.STATIONS:
		if st["open"]:
			open_names.append(st["name"])
	check_eq(
		open_names,
		(
			[
				"Park Guell",
				"Vila de Gracia",
				"Sagrada Familia",
				"Eixample",
				"Gotic / Born",
				"Montjuic",
				"Barceloneta",
			]
			as Array[String]
		),
		"seven unlocked Barcelona barris"
	)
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
