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
	check_eq(open_names, ["Vila de Gracia"] as Array[String], "Gracia is the unlocked barri")
	var tm := TransitMap.new()
	check(not tm.visible, "hidden initially")
	check(tm.toggle(), "T opens transit map")
	check(tm.handle_key(KEY_ESCAPE), "Esc closes transit map")
	check(not tm.visible, "closed after Esc")
	tm.free()
