extends TestCase
## The free demo (docs/specs/demo.md): two barris, one opening the other, and
## nothing of the rest behind a lock.


func _net() -> Progression:
	var net := Progression.load_network()
	Demo.cut(net)
	return net


func test_only_the_demos_barris_are_on_the_map() -> void:
	var net := _net()
	var barris := net.barris.keys()
	barris.sort()
	check_eq(barris, ["barceloneta", "gracia"], "two barris")
	check_eq(net.stations.size(), Progression.load_network().stations.size(), "every station drawn")
	for at: String in net.bosses:
		check(Demo.BARRIS.has(at), "no boss from elsewhere (%s)" % at)
	check_eq(net.open([], true).size(), 2, "unlocking everything opens only those")


func test_the_first_barri_stamped_opens_the_second() -> void:
	var net := _net()
	check_eq(net.open_from([]), ["gracia"] as Array[String], "Gràcia first")
	check(net.open_from(["gracia"]).has("barceloneta"), "down L4 to the sea")


func test_the_map_says_what_the_gray_stations_are() -> void:
	var map := TransitMap.new()
	map._head = Label.new()
	map.set_demo(true)
	check(map._head.text.contains("demo"), "said over the map")
	map.set_demo(false)
	check(not map._head.text.contains("demo"), "and not in the full game")
	map._head.free()
	map.free()


func test_the_walks_menu_lists_what_the_build_has() -> void:
	check_eq(MissionMenu.walks().size(), MissionMenu.WALKS.size(), "all of them here")
