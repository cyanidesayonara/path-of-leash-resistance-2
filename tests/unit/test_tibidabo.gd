extends TestCase
## Tibidabo (docs/specs/tibidabo.md): its walks load and its map audits
## clean, the funicular runs by the clock alone, and the juggler knocks a
## phone where traffic breaks it.

const TIER := "full"  # plays the hill and carves its carousel
const WALKS: Array[String] = ["walk", "back", "far"]


func _layout() -> Layout:
	return LayoutFiles.load_layout("res://data/layouts/tibidabo.json", DataReader.new())


func test_the_walks_load_and_the_map_audits_clean() -> void:
	for walk in WALKS:
		var r := DataReader.new()
		MissionFiles.load_mission("res://data/missions/tibidabo_%s.json" % walk, r)
		check_eq(r.errors, [] as Array[String], "tibidabo_%s loads" % walk)
	var lay := _layout()
	var built := GreyboxBuilder.build(lay)
	check_eq(LayoutAudit.audit(lay, built), [] as Array[String], "layout audit")
	check_eq(LayoutAudit.routes(lay), [] as Array[String], "route audit")
	check(built.find_child("Marquee", true, false) != null, "the funfair has its name up")
	built.free()


func test_the_funicular_runs_by_the_clock() -> void:
	var f := Funicular.new(Funicular.stops_of(_layout()))
	check_near(f.along(0.0), 0.0, 1e-4, "it starts down in the woods")
	var top := (Funicular.RUN + Funicular.WAIT * 0.5) * SimClock.HZ
	check_near(f.along(top), f.length, 1e-4, "stops at the station")
	check(not f.moving(top), "and stands there")
	check(f.moving(3.0 * SimClock.HZ), "it moves on its way up")
	var lap := Funicular.PERIOD * SimClock.HZ
	check_near(f.along(500.0 + lap), f.along(500.0), 1e-3, "and does it again")
	check_near(f.point(f.length).y, f.point(Funicular.BELOW).y, 1e-4, "the top is level")
	check(f.point(0.0).y < f.point(Funicular.BELOW).y - 20.0, "the woods are far below")
	var most := 0.0
	for t in int(lap):
		most = maxf(most, f.point(f.along(t)).distance_to(f.point(f.along(t + 1))))
	check(most < 0.2, "it never jumps (%.3f m in a tick)" % most)


func test_the_goal_is_met_as_it_goes_by() -> void:
	var lay := _layout()
	var f := Funicular.new(Funicular.stops_of(lay))
	var here := lay.anchors["watch_funicular"]
	var lap := int(Funicular.PERIOD * SimClock.HZ)
	var seen := 0
	for t in lap:
		seen += 1 if f.passes(here, Funicular.WATCH_RADIUS, t) else 0
	check(seen > SimClock.HZ / 2.0, "there is time to see it (%d ticks a lap)" % seen)
	check(seen < lap * 0.2, "and to wait for it")
	check(not f.passes(lay.anchors["spawn_dog"], Funicular.WATCH_RADIUS, 1200), "not from afar")
	var r := DataReader.new()
	var got := MissionFiles.load_mission("res://data/missions/tibidabo_walk.json", r)
	var mission: Mission = got[0]
	var w := SimWorld.new(3, 1, lay)
	w.start_mission(mission)
	var goal := -1
	for i in mission.goals.size():
		if mission.goals[i].kind == MissionGoal.Kind.FUNICULAR:
			goal = i
	w.dogs[0].position = here
	var idle: Array[InputFrame] = [InputFrame.make(Vector2.ZERO, 0)]
	for _t in lap:
		w.dogs[0].position = here
		w.step(idle)
		if w.mission.done[goal]:
			break
	check(w.mission.done[goal], "the goal is met standing at the fence")


func test_the_goal_needs_a_funicular() -> void:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout("res://data/layouts/montjuic.json", r)
	var d := {"id": "f", "kind": "funicular", "label": "x", "anchor": "spawn_dog"}
	MissionGoal.from_dict(d, lay, "goal", r)
	check(not r.errors.is_empty(), "a map without a funicular cannot ask for one")


func test_the_juggler_knocks_and_traffic_breaks() -> void:
	var lay := _layout()
	var w := SimWorld.new(5, 1, lay)
	var rider := w.hazards.kinds.find(HazardSim.Kind.UNICYCLE)
	check(rider >= 0, "a juggler rides here")
	var route: PackedVector3Array = w.hazards.routes[rider]
	check(route[0].is_equal_approx(route[-1]), "round and round")
	check(w.hazards.kinds.has(HazardSim.Kind.BIKE), "and cyclists on the road")
	var human := HumanSim.new()
	human.position = route[3]
	var humans: Array[HumanSim] = [human]
	var none: Array[DogSim] = []
	for _t in SimClock.HZ * 40:
		human.position = route[3]
		w.hazards.step(none, humans, SimClock.DT)
		if w.hazards.knocks[0] > 0:
			break
	check_eq(w.hazards.knocks[0], 1, "he rides into whoever stands in his way")
	check_eq(w.hazards.hits, 0, "which breaks nothing")


func test_the_carousel_dogs_are_the_games_own() -> void:
	var ride := CarouselRide.new()
	ride.bind(_layout())
	check_eq(ride.dogs.size(), DogBreeds.ORDER.size(), "one of each breed")
	var was := ride.dogs[0].position.y
	var turned := ride.rotation.y
	ride.update(1.0)
	check(ride.dogs[0].position.y != was, "they rise and fall")
	check(ride.rotation.y > turned, "and go round")
	ride.free()
	var none := CarouselRide.new()
	none.bind(LayoutFiles.load_layout("res://data/layouts/montjuic.json", DataReader.new()))
	check(none.dogs.is_empty() and none.organ == null, "no carousel, no dogs and no organ")
	none.free()
