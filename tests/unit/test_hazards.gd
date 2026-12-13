extends TestCase
## HazardSim alone (docs/specs/hazards.md): routes from layout, vehicle
## speeds and looping, camera TTC entries, hits and cooldowns, near misses,
## near_miss mission goal, and state hash.

const PLAZA := "res://data/layouts/placa_del_sol.json"


func _layout() -> Layout:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(PLAZA, r)
	check_eq(r.errors, [] as Array[String], "plaza loads")
	return lay


func test_plaza_routes_spawn_scooter_bike_and_van() -> void:
	var lay := _layout()
	var routes := HazardSim.routes_of(lay)
	check(routes.size() >= 3, "at least three hazard routes on the plaza")
	var kinds: Array[int] = []
	for rt in routes:
		var k: int = rt["kind"]
		kinds.append(k)
	check(HazardSim.Kind.SCOOTER in kinds, "has a scooter")
	check(HazardSim.Kind.BIKE in kinds, "has a bike")
	check(HazardSim.Kind.VAN in kinds, "has a delivery van")


func test_vehicle_drives_route_pauses_and_loops() -> void:
	var route: Array[Vector3] = [Vector3(0.0, 0.0, 0.0), Vector3(15.0, 0.0, 0.0)]
	var hz := HazardSim.new([{"kind": HazardSim.Kind.SCOOTER, "route": route}], 1)
	hz.pause[0] = 0.0
	var dogs: Array[DogSim] = [DogSim.new()]
	dogs[0].position = Vector3(0.0, 0.0, 20.0)
	var humans: Array[HumanSim] = []
	for _t in roundi(1.0 * SimClock.HZ):
		hz.step(dogs, humans, SimClock.DT)
	check_near(
		hz.pos[0].x, HazardSim.speed_of(HazardSim.Kind.SCOOTER), 0.15, "moved at scooter speed"
	)
	# Reach the end (2.0 s total) -> enters pause.
	for _t in roundi(1.2 * SimClock.HZ):
		hz.step(dogs, humans, SimClock.DT)
	check(hz.pause[0] > 0.0, "pauses at end of route")
	# After pause, loops back to start and moves again.
	for _t in roundi((HazardSim.PAUSE_TIME + 0.5) * SimClock.HZ):
		hz.step(dogs, humans, SimClock.DT)
	check(hz.pause[0] <= 0.0, "restarted after pause")
	check(hz.pos[0].x > 1.0 and hz.pos[0].x < 10.0, "driving from start again")


func test_camera_ttc_and_hit_and_near_miss() -> void:
	var route: Array[Vector3] = [Vector3(0.0, 0.0, 0.0), Vector3(30.0, 0.0, 0.0)]
	var hz := HazardSim.new([{"kind": HazardSim.Kind.SCOOTER, "route": route}], 1)
	hz.pause[0] = 0.0
	var dog := DogSim.new()
	dog.position = Vector3(15.0, 0.0, 0.0)
	var dogs: Array[DogSim] = [dog]
	var humans: Array[HumanSim] = []
	hz.step(dogs, humans, SimClock.DT)
	var cam := hz.for_camera(dogs, humans)
	check_eq(cam.size(), 1, "approaching scooter reported to camera")
	check(cam[0].w > 1.5 and cam[0].w < 2.2, "TTC around 2.0 s (got %.2f)" % cam[0].w)
	# Drive into the dog: counts one hit.
	for _t in roundi(2.5 * SimClock.HZ):
		hz.step(dogs, humans, SimClock.DT)
	check_eq(hz.hits, 1, "counted one hit")

	# Near miss: dog stands 1.0 m off the scooter's line (outside hit radius, inside margin).
	var hz2 := HazardSim.new([{"kind": HazardSim.Kind.SCOOTER, "route": route}], 1)
	hz2.pause[0] = 0.0
	dog.position = Vector3(10.0, 0.0, 1.0)
	for _t in roundi(2.5 * SimClock.HZ):
		hz2.step(dogs, humans, SimClock.DT)
	check_eq(hz2.hits, 0, "no hit on a close pass")
	check_eq(hz2.near_misses, 1, "counted one near miss")


func test_near_miss_mission_goal_and_state_hash() -> void:
	var lay := _layout()
	var w := SimWorld.new(1, 1, lay)
	check(w.hazards != null, "plaza world has hazards")
	var doc := {
		"id": "t",
		"title": "T",
		"layout": PLAZA,
		"goals": [{"id": "nm", "kind": "near_miss", "label": "Close shave", "count": 1}]
	}
	var r := DataReader.new()
	var m := Mission.from_dict(doc, lay, "t", r)
	check_eq(r.errors, [] as Array[String], "near_miss goal loads")
	w.start_mission(m)
	var h0 := w.state_hash()
	w.hazards.near_misses += 1
	check(w.state_hash() != h0, "hazards are in state_hash")
	w.mission.step(w)
	check_eq(w.mission.goals_done(), 1, "near_miss goal completed")
