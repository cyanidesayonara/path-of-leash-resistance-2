extends TestCase
## Every walk its own day (backlog 84, docs/specs/loop.md): a barri's first
## walk is at noon, others have an hour or weather of their own, the metro map
## says which, and the light saved with K leaves them alone.


func test_a_barris_first_walk_is_an_ordinary_day() -> void:
	var net := SessionUi.network()
	var days: Dictionary[String, int] = {}
	for at: String in net.barris:
		var walks := net.walks_at(at)
		check_eq(WalkDay.of(walks[0]), "", "%s: the first walk is at noon" % at)
		var other := 0
		for path in walks:
			var day := WalkDay.of(path)
			other += int(day != "")
			days[day] = days.get(day, 0) + 1
		check(other >= 1, "%s has a walk on another sort of day" % at)
	for day: String in ["Sunset", "Early morning", "Night", "Rain", "Festival"]:
		check(days.has(day), "somewhere it is: %s" % day)
		for language: String in ["ca", "es"]:
			Words.use(language)
			check(Words.t(day) != day, "%s in %s" % [day, language])
		Words.use("en")


func test_a_festival_says_more_than_its_light() -> void:
	check_eq(WalkDay.says({}), "", "nothing to say about noon")
	check_eq(WalkDay.says({"light": "golden"}), "Sunset", "the hour")
	check_eq(WalkDay.says({"light": "cloudy", "weather": "rain"}), "Rain", "the weather first")
	check_eq(WalkDay.says({"light": "golden", "festival": "festa_major"}), "Festival", "and first")


func test_the_map_says_what_sort_of_day() -> void:
	var sess := Session.new()
	sess.transit_map = TransitMap.new()
	sess.progress = SaveProgress.new()
	SessionUi.refresh_map(sess)
	var volta: Dictionary = sess.transit_map.walks_at["gracia"][2]
	check_eq(volta["day"], "Rain", "La Volta de Gràcia")
	sess.transit_map.free()
	sess.free()


func test_the_players_own_light_leaves_a_walks_alone() -> void:
	var got := MissionFiles.load_mission(
		"res://data/missions/volta_de_gracia.json", DataReader.new()
	)
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var sess := Session.new()
	sess.world = SimWorld.new(1, 1, lay)
	sess.world.start_mission(m)
	sess.own_options = true
	sess.look = Look.new()
	# as the session sets it up for somebody who once chose golden hour with K
	sess.look.setup({"light": "golden"} as Dictionary[String, String], null)
	SessionBoss.light(sess)
	check_eq(sess.look.light, LightPreset.Setting.CLOUDY, "it still rains from clouds")
	sess.options = {"light": "night"}
	sess.look.set_light(LightPreset.Setting.NIGHT)
	SessionBoss.light(sess)
	check_eq(sess.look.light, LightPreset.Setting.NIGHT, "--light is asked for and stays")
	sess.look.free()
	sess.free()
