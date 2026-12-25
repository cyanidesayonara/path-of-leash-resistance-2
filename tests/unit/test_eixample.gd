extends TestCase
## Dreta de l'Eixample Superilla (M5 Season 1): layout audit, route audit,
## 5 mission goals, live traffic & crowd, and 120-tick sim step.

const TALL: Dictionary[String, float] = {
	"pg_batllo_e": 29.0, "pg_amatller_e": 22.8, "pg_pedrera_w": 26.5
}  # m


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


## The three famous houses are built, each on its own parcel, look the right
## way and stand as tall as they should (docs/specs/eixample.md).
func test_the_passeig_has_its_famous_houses() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission("res://data/missions/eixample_far.json", r)
	var layout: Layout = got[1]
	check(r.errors.is_empty(), "eixample_far loads: %s" % str(r.errors))
	var cache: Dictionary[String, Material] = {}
	for id: String in TALL:
		var s := layout.solid(id)
		check(s != null, "%s stands on the Passeig" % id)
		if s == null:
			continue
		var mesh := LandmarkBuildings.mesh_for(s, cache)
		check(mesh != null, "%s is sculpted" % id)
		if mesh == null:
			continue
		var top := mesh.get_aabb().end.y - s.bottom() + s.center.y
		check_near(top, TALL[id], 1.5, "%s: how high it goes" % id)
		var facing := PasseigHouses.turned(id) * Vector3.BACK
		var street := signf(192.0 - s.center.x)
		check(facing.x * street > 0.99, "%s looks at the street" % id)
