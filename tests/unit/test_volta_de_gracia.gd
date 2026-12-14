extends TestCase
## Third mission (La Volta de Gracia), live Gracia crowd/hazards, Free Walk and
## MissionMenu switcher (backlog 34).

const VOLTA := "res://data/missions/volta_de_gracia.json"


func test_volta_de_gracia_loads_with_live_crowd_and_hazards() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission(VOLTA, r)
	check_eq(r.errors, [] as Array[String], "volta_de_gracia loads")
	var m: Mission = got[0]
	var lay: Layout = got[1]
	check_eq(m.goals.size(), 7, "seven goals across the five-plaza loop")
	check_eq(LayoutAudit.routes(lay), [] as Array[String], "all routes clear of solids")
	var w := SimWorld.new(1, 1, lay)
	check(w.hazards != null, "gracia_loop has live traffic hazards")
	check(w.crowd != null, "gracia_loop has live pedestrians and dog walkers")
	check(w.cross != null, "gracia_loop enables leash-on-leash crossings with NPC walkers")
	w.start_mission(m)
	w.step([InputFrame.make(Vector2.ZERO)])
	check_eq(w.mission.state, MissionSim.State.PLAYING, "mission starts playing cleanly")


func test_mission_menu_lists_all_walks_and_free_walk() -> void:
	var menu := MissionMenu.new()
	check(MissionMenu.WALKS.size() >= 6, "five missions plus Free Walk")
	var picked: Array[String] = []
	menu.selected.connect(func(p: String) -> void: picked.append(p))
	menu.toggle()
	check(menu.visible, "menu opens on toggle")
	var free_idx := MissionMenu.WALKS.size() - 1
	var free_key: Key = KEY_0 if free_idx == 9 else (int(KEY_1) + free_idx) as Key
	check(menu.handle_key(free_key), "last key picks Free Walk")
	check(not menu.visible, "menu closes on pick")
	check_eq(picked, [""] as Array[String], "Free Walk emits empty mission path")
	menu.free()
