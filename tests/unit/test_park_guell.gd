extends TestCase
## Park Güell Mosaic Terraces (M5 Season 1): layout audit, route audit,
## 5 mission goals, park crowd, and 120-tick sim step.


func test_park_guell_layout_mission_and_sim_step() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission("res://data/missions/park_guell_walk.json", r)
	check(r.errors.is_empty(), "park_guell_walk loads without errors: %s" % str(r.errors))
	var mission: Mission = got[0]
	var layout: Layout = got[1]
	check(mission != null and layout != null, "mission and layout loaded")
	if mission == null or layout == null:
		return
	check_eq(mission.goals.size(), 5, "five Park Güell goals")
	var built := GreyboxBuilder.build(layout)
	check_eq(LayoutAudit.audit(layout, built), [] as Array[String], "layout audit passes")
	check_eq(LayoutAudit.routes(layout), [] as Array[String], "route audit passes")
	built.free()
	var w := SimWorld.new(7, 1, layout)
	check(w.crowd != null, "park_guell has live terrace visitors and dog walkers")
	w.start_mission(mission)
	var idle: Array[InputFrame] = [InputFrame.make(Vector2.ZERO, 0)]
	for _i in 120:
		w.step(idle)
	check(w.dogs[0].position.is_finite(), "dog position finite after 120 ticks")
	check(w.mission.state == MissionSim.State.PLAYING, "mission stays live on opening walk")
