extends TestCase
## Sagrada Família & Twin Ponds (M5 Season 1): layout audit, route audit,
## 5 mission goals, tourist crowd, L5 MetroRide color, and 120-tick sim step.


func test_sagrada_layout_mission_and_l5_metro() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission("res://data/missions/sagrada_walk.json", r)
	check(r.errors.is_empty(), "sagrada_walk loads without errors: %s" % str(r.errors))
	var mission: Mission = got[0]
	var layout: Layout = got[1]
	check(mission != null and layout != null, "mission and layout loaded")
	if mission == null or layout == null:
		return
	check_eq(mission.goals.size(), 5, "five Sagrada Família goals")
	var built := GreyboxBuilder.build(layout)
	check_eq(LayoutAudit.audit(layout, built), [] as Array[String], "layout audit passes")
	check_eq(LayoutAudit.routes(layout), [] as Array[String], "route audit passes")
	built.free()
	var w := SimWorld.new(7, 1, layout)
	check(w.crowd != null, "sagrada_familia has live tourist crowd")
	w.start_mission(mission)
	var idle: Array[InputFrame] = [InputFrame.make(Vector2.ZERO, 0)]
	for _i in 120:
		w.step(idle)
	check(w.dogs[0].position.is_finite(), "dog position finite after 120 ticks")
	check(w.mission.state == MissionSim.State.PLAYING, "mission stays live on opening walk")
	var l5 := MetroRide.destination_for("res://data/missions/sagrada_walk.json")
	check_eq(l5["line"], "L5", "Sagrada Família rides L5 blue line")
