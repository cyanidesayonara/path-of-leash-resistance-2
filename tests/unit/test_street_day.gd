extends TestCase
## What is on today (docs/specs/street-life.md): the streets fill and empty with the hour
## and the weather, no two days are the same, and nobody is where they have no reason to be.

const MISSIONS := "res://data/missions/%s.json"


func test_the_evening_is_full_and_the_rain_is_not() -> void:
	var evening := _walk("barceloneta_back", 1).crowd.size()
	var day := _walk("barceloneta_walk", 1).crowd.size()
	var dawn := _walk("sagrada_back", 1).crowd.size()
	var noon := _walk("sagrada_walk", 1).crowd.size()
	check(evening > day * 1.1, "more in the evening (%d and %d)" % [evening, day])
	check(dawn < noon * 0.4, "hardly anybody at dawn (%d of %d)" % [dawn, noon])
	var wet := _walk("raval_far", 1)
	var dry := _walk("raval_walk", 1)
	check(wet.crowd.size() < dry.crowd.size() * 0.35, "nor in the rain (%d)" % wet.crowd.size())
	check_eq(wet.crowd.ropes.size(), dry.crowd.ropes.size(), "but the dogs have to go out")


func test_no_two_days_are_the_same() -> void:
	var sizes: Dictionary[int, bool] = {}
	for day in 8:
		sizes[_walk("gotic_walk", day).crowd.size()] = true
	check(sizes.size() > 3, "%d different days in 8" % sizes.size())
	var a := _walk("gotic_walk", 5)
	var b := _walk("gotic_walk", 5)
	check_eq(a.state_hash(), b.state_hash(), "and a day is itself again")


func test_blankets_are_rolled_up_in_the_rain() -> void:
	check(_laid("sagrada_walk") > 3, "there are blankets by the Sagrada Familia")
	check_eq(_laid("sagrada_far"), 0, "not in the rain")
	check_eq(_laid("sagrada_back"), 0, "nor at dawn")
	for name: String in ["sagrada_far", "sagrada_back"]:
		var c := _walk(name, 1).crowd
		for i in c.size():
			var role := c.role[i]
			check(
				role != CrowdParty.Role.VENDOR and role != CrowdParty.Role.TRICKSTER,
				"%s: nobody sells on the ground" % name
			)


func test_giants_come_out_for_a_reason() -> void:
	check(_walk("festa_de_gracia", 1).gegant != null, "at the festa they dance")
	var out := 0
	for day in 30:
		out += 1 if _walk("first_walk", day).castellers != null else 0
	check(out > 0 and out < 15, "on some days and not most (%d of 30)" % out)
	for day in 6:
		check(_walk("volta_de_gracia", day).castellers == null, "never in the rain")


func test_dice_are_fair() -> void:
	var sum := 0.0
	var low := 0
	for k in 400:
		var r := StreetDay._roll(1, "who", k)
		sum += r
		low += 1 if r < 0.2 else 0
	check_near(sum / 400.0, 0.5, 0.06, "on average in the middle")
	check(low > 50 and low < 112, "a fifth of them in the lowest fifth (%d of 400)" % low)


func _walk(name: String, day: int) -> SimWorld:
	var got := MissionFiles.load_mission(MISSIONS % name, DataReader.new())
	var m: Mission = got[0]
	var w := SimWorld.new(day, 1, m.layout)
	w.start_mission(m)
	return w


func _laid(name: String) -> int:
	var got := MissionFiles.load_mission(MISSIONS % name, DataReader.new())
	var m: Mission = got[0]
	var n := 0
	for s in m.layout.solids:
		n += 1 if s.kind.id in StreetDay.TRADES else 0
	return n


func test_a_boss_has_the_square_to_himself() -> void:
	var got := MissionFiles.load_mission("res://data/bosses/el_gegant.json", DataReader.new())
	var m: Mission = got[0]
	var w := SimWorld.new(1, 1, m.layout)
	var usual := w.crowd.size()
	w.start_mission(m)
	check(w.riders == null, "nobody rides through")
	check(w.crowd.stroll.who.is_empty(), "nobody strolls through")
	check(w.crowd.size() > 0 and w.crowd.size() < usual, "some stay to look")
