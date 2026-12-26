extends TestCase
## The loop's network (docs/specs/loop.md): open, stamped and newly opened
## stations from finished walks, and the network data's integrity.

const M := "res://data/missions/"


func _net() -> Progression:
	var net := Progression.load_network()
	check_eq(net.errors, [] as Array[String], "network.json loads clean")
	return net


func test_new_save_opens_only_gracia() -> void:
	var net := _net()
	var none: Array[String] = []
	check_eq(net.open(none), ["gracia"] as Array[String], "a new save opens Gràcia only")
	check_eq(net.stamped(none), [] as Array[String], "nothing stamped")


func test_first_walk_stamps_gracia_and_opens_its_lines() -> void:
	var net := _net()
	var none: Array[String] = []
	var got := net.gained(none, M + "first_walk.json")
	check_eq(got["stamp"], "gracia", "the first walk stamps Gràcia")
	var opened: Array[String] = got["opened"]
	opened.sort()
	check_eq(
		opened,
		["eixample", "park_guell", "sagrada", "tibidabo"] as Array[String],
		"Gràcia's lines open its nearest barris"
	)
	var other: Array[String] = [M + "first_walk.json"]
	var again := net.gained(other, M + "el_barri.json")
	check_eq(again["stamp"], "", "a walk outside the core stamps nothing")
	var none_opened: Array[String] = again["opened"]
	check_eq(none_opened.size(), 0, "and opens nothing")


func test_lines_pass_through_stations_without_a_barri() -> void:
	var net := _net()
	var n := net.neighbors("eixample")
	check(n.has("raval"), "L3 runs Eixample to the Raval")
	check(not n.has("montjuic"), "and no further till that is stamped")
	check(net.neighbors("raval").has("montjuic"), "then on to Montjuïc")
	check(net.neighbors("gracia").has("tibidabo"), "the FGC passes Sarrià to reach Tibidabo")
	check(not net.neighbors("sagrada").has("horta"), "Horta has no barri yet")
	check(net.neighbors("gotic").has("barceloneta"), "L4 runs Gòtic to Barceloneta")


func test_stars_gate_nothing_and_unlock_opens_all() -> void:
	var net := _net()
	var sp := SaveProgress.new()
	sp.record_walk(M + "first_walk.json", 1)
	check(net.open(sp.finished_walks()).has("park_guell"), "one star opens the line")
	check(net.stamped(sp.finished_walks()).has("gracia"), "one star stamps the barri")
	var none: Array[String] = []
	check_eq(net.open(none, true).size(), net.barris.size(), "--unlock opens every barri")


func test_network_data_holds_together() -> void:
	var net := _net()
	var ids: Array[String] = []
	for st in net.stations:
		ids.append(str(st["id"]))
	check(ids.has(net.start), "the start is a station")
	check_eq(net.start, SaveProgress.START_STATION, "a new save opens the map on the start")
	var on_route: Array[String] = []
	for ro in net.routes:
		for stop: String in ro["stops"]:
			check(ids.has(stop), "route stop %s is a station" % stop)
			on_route.append(stop)
	for id in ids:
		check(on_route.has(id), "station %s is on a route" % id)
	# every barri opens in the end: stamp what is open until nothing more opens
	var done: Array[String] = []
	var met := net.all_items_met()
	var grew := true
	while grew:
		grew = false
		for at in net.open(done, false, met):
			for walk: String in net.barris[at]["core"]:
				if not done.has(walk):
					done.append(walk)
					grew = true
	check_eq(
		net.open(done, false, met).size(),
		net.barris.size(),
		"every barri can be reached from the start"
	)
	for at: String in net.barris:
		check(ids.has(at), "barri %s sits at a station" % at)
		var walks := net.walks_at(at)
		var core: Array[String] = net.barris[at]["core"]
		check(not core.is_empty(), "barri %s has a core" % at)
		for walk in core:
			check(walks.has(walk), "%s core walk %s is one of its walks" % [at, walk])
		for walk in walks:
			check(FileAccess.file_exists(walk), "walk %s exists" % walk)
	for w in MissionMenu.WALKS:
		var path: String = w["path"]
		if path != "":
			check(net.station_of(path) != "", "%s belongs to a barri" % path)


func test_all_stamped_only_when_every_core_is() -> void:
	var net := _net()
	var none: Array[String] = []
	check(not net.all_stamped(none), "a new save has not stamped them all")
	var one: Array[String] = [M + "first_walk.json"]
	check(not net.all_stamped(one), "one stamp is not every barri")
	var every: Array[String] = []
	for id: String in net.barris:
		var core: Array[String] = net.barris[id]["core"]
		every.append_array(core)
	check(not net.all_stamped(every), "walks alone do not stamp past Gràcia")
	check(net.all_stamped(every, net.all_items_met()), "walks and every Llista core do")


func test_a_barri_past_gracia_needs_its_llista_core() -> void:
	var net := _net()
	check(not net.items.has("gracia"), "Gràcia, the tutorial, needs no list items")
	var core: Array = net.items["gotic"]
	check(core.size() >= 3, "the Gòtic needs its list's core")
	var walks: Array[String] = [M + "first_walk.json", M + "gotic_walk.json"]
	check_eq(net.stamped(walks), ["gracia"] as Array[String], "the Gòtic walk alone stamps nothing")
	var some: Dictionary[String, PackedStringArray] = {"gotic": PackedStringArray([core[0]])}
	check(not net.stamped(walks, some).has("gotic"), "part of the core is not enough")
	var all_of: Dictionary[String, PackedStringArray] = {"gotic": PackedStringArray(core)}
	check(net.stamped(walks, all_of).has("gotic"), "the walk and the whole core stamp it")
	var no_walk: Array[String] = [M + "first_walk.json"]
	check(not net.stamped(no_walk, all_of).has("gotic"), "the core without the walk is not enough")
	check_eq(
		net.open_from(["gracia"] as Array[String]),
		net.open(no_walk),
		"open_from a stamp list matches open"
	)


func test_every_boss_belongs_to_a_barri_and_stands_in_nobodys_way() -> void:
	var net := _net()
	check_eq(net.bosses.size(), 5, "La Gavina, El Gegant, La Neteja, El Gat and El Drac")
	var files: Array[String] = []
	for dir: String in ["res://data/bosses/", "res://data/chases/"]:
		for file in DirAccess.get_files_at(dir):
			files.append(dir + file)
	for path in files:
		var at := net.station_of(path)
		check(net.is_boss(path) and at != "", "%s has a barri" % path)
		check(not net.walks_at(at).has(path), "%s is no walk of it" % path)
		var core: Array[String] = net.barris[at]["core"]
		check(not core.has(path), "%s does not hold up its stamp" % path)
	var none: Array[String] = []
	check(net.awake(none).is_empty(), "they sleep until a stamp")
	check_eq(net.awake(none, true).size(), 5, "--unlock wakes them")
