extends TestCase
## Barri Gòtic & Plaça Reial (M5 Season 1): layout audit, route audit,
## 5 mission goals, 120-tick sim step, and dynamic possible_stars count;
## and its size, and where the third walk goes (docs/specs/gotic.md).

const SIZE := 240.0  # m, about what every barri is to be (decision 55)
const PASSES: Array[String] = ["place_bisbe", "place_temple", "place_seu"]
const NEAR := 26.0  # m from the third walk: in sight of it


func test_gotic_layout_mission_and_sim_step() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission("res://data/missions/gotic_walk.json", r)
	check(r.errors.is_empty(), "gotic_walk loads without errors: %s" % str(r.errors))
	var mission: Mission = got[0]
	var layout: Layout = got[1]
	check(mission != null and layout != null, "mission and layout loaded")
	if mission == null or layout == null:
		return
	check_eq(mission.goals.size(), 5, "five Gòtic & Plaça Reial goals")
	var built := GreyboxBuilder.build(layout)
	check_eq(LayoutAudit.audit(layout, built), [] as Array[String], "layout audit passes")
	check_eq(LayoutAudit.routes(layout), [] as Array[String], "route audit passes")
	built.free()
	var w := SimWorld.new(7, 1, layout)
	w.start_mission(mission)
	var idle: Array[InputFrame] = [InputFrame.make(Vector2.ZERO, 0)]
	for _i in 120:
		w.step(idle)
	check(w.dogs[0].position.is_finite(), "dog position finite after 120 ticks")
	check(w.humans[0].position.is_finite(), "human position finite after 120 ticks")
	check(w.mission.state == MissionSim.State.PLAYING, "mission stays live on opening walk")
	check(MissionMenu.possible_stars() >= 18, "possible stars includes Gòtic (6 missions x 3)")


func test_it_is_as_big_as_the_others_are_to_be() -> void:
	var r := DataReader.new()
	var layout := LayoutFiles.load_layout("res://data/layouts/gotic.json", r)
	var size := layout.world_bounds.size
	check(minf(size.x, size.y) >= SIZE, "big enough: %.0f x %.0f m" % [size.x, size.y])


func test_the_third_walk_passes_the_new_sights() -> void:
	var r := DataReader.new()
	var layout := LayoutFiles.load_layout("res://data/layouts/gotic.json", r)
	var walk := layout.route("far")
	for id in PASSES:
		var at := layout.anchor(id)
		var best := INF
		for i in range(1, walk.size()):
			var close := Geometry3D.get_closest_point_to_segment(at, walk[i - 1], walk[i])
			best = minf(best, close.distance_to(at))
		check(best <= NEAR, "the third walk passes %s: %.0f m" % [id, best])
