extends TestCase
## Walks in barris not yet open stay shut in the walks menu (docs/specs/loop.md).

const PARK := "res://data/missions/park_guell_walk.json"


func test_locked_walk_cannot_be_started_by_key_or_click() -> void:
	var menu := MissionMenu.new()
	var picked: Array[String] = []
	menu.selected.connect(func(path: String) -> void: picked.append(path))
	menu.set_locked([PARK] as Array[String])
	check(menu.is_locked(PARK), "Park Guell is locked")
	menu.visible = true
	var park_key := KEY_1
	for i in MissionMenu.WALKS.size():
		if MissionMenu.WALKS[i]["path"] == PARK:
			park_key = (KEY_0 if i == 9 else KEY_1 + i) as Key
	check(menu.handle_key(park_key), "the key is taken")
	check(picked.is_empty(), "a locked walk does not start")
	check(menu.visible, "the menu stays open")
	check(menu.handle_key(KEY_1), "the first walk's key is taken")
	check_eq(picked, [MissionMenu.WALKS[0]["path"]] as Array[String], "an open walk starts")
	menu.free()
