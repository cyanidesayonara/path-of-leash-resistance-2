extends TestCase
## Nobody can be wedged between two props (LayoutAudit.slots): the bots found
## a human held for two and a half minutes between a cafe table and its chair.

const LAYOUTS := "res://data/layouts"


func test_no_layout_has_a_slot_a_human_is_pressed_into() -> void:
	for f in DirAccess.get_files_at(LAYOUTS):
		if f.ends_with(".json"):
			var lay := LayoutFiles.load_layout(LAYOUTS.path_join(f), DataReader.new())
			check_eq(LayoutAudit.slots(lay), [] as Array[String], f)


func test_a_chair_half_a_meter_from_its_table_is_found() -> void:
	var lay := LayoutFiles.load_layout(LAYOUTS + "/barceloneta.json", DataReader.new())
	for s in lay.solids:
		if s.id == "barc_chair_4":
			s.center.x += 0.4  # where it stood
	var found := LayoutAudit.slots(lay)
	check_eq(found.size(), 1, "the one planted: %s" % [found])
	check(found.size() == 1 and found[0].contains("barc_chair_4"), "and it is named")
