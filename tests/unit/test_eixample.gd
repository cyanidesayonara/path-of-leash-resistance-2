extends TestCase
## Dreta de l'Eixample Superilla (M5 Season 1): layout audit, route audit,
## 5 mission goals, live traffic & crowd, and 120-tick sim step.


func test_eixample_layout_mission_and_sim_step() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission("res://data/missions/eixample_walk.json", r)
	check(r.errors.is_empty(), "eixample_walk loads without errors: %s" % str(r.errors))
	var mission: Mission = got[0]
	var layout: Layout = got[1]
	check(mission != null and layout != null, "mission and layout loaded")
	if mission == null or layout == null:
		return
	check_eq(mission.goals.size(), 5, "five Eixample Superilla goals")
	var built := GreyboxBuilder.build(layout)
	check_eq(LayoutAudit.audit(layout, built), [] as Array[String], "layout audit passes")
	check_eq(LayoutAudit.routes(layout), [] as Array[String], "route audit passes")
	built.free()
	var w := SimWorld.new(7, 1, layout)
	check(w.hazards != null, "eixample has live Aragó traffic hazards")
	check(w.crowd != null, "eixample has live superilla pedestrians and dog walkers")
	w.start_mission(mission)
	var idle: Array[InputFrame] = [InputFrame.make(Vector2.ZERO, 0)]
	for _i in 120:
		w.step(idle)
	check(w.dogs[0].position.is_finite(), "dog position finite after 120 ticks")
	check(w.humans[0].position.is_finite(), "human position finite after 120 ticks")
	check(w.mission.state == MissionSim.State.PLAYING, "mission stays live on opening walk")
