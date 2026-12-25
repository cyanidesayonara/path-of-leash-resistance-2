extends TestCase
## Collserola (docs/specs/collserola.md): the woods on two levels round the
## reservoir, and the boars who live in them.

const LAYOUT := "res://data/layouts/collserola.json"
const WALKS: Array[String] = ["collserola_walk", "collserola_back", "collserola_far"]


func test_the_walks_load_and_the_map_audits_clean() -> void:
	for id in WALKS:
		var r := DataReader.new()
		MissionFiles.load_mission("res://data/missions/%s.json" % id, r)
		check(r.errors.is_empty(), "%s loads: %s" % [id, r.errors])
	var reader := DataReader.new()
	var layout := LayoutFiles.load_layout(LAYOUT, reader)
	check_eq(reader.errors, [] as Array[String], "the map loads")
	var built := GreyboxBuilder.build(layout)
	check_eq(LayoutAudit.audit(layout, built), [] as Array[String], "the map audits clean")
	check_eq(LayoutAudit.routes(layout), [] as Array[String], "its routes are open")
	built.free()


func test_the_boars_walk_where_there_is_room() -> void:
	var w := _world()
	check(w.boars != null, "they live here")
	var round_m := w.boars.length
	check(round_m > 25.0, "a proper round: %.1f m" % round_m)
	for k in roundi(round_m * 2.0):
		var p := w.boars.at(k * 0.5)
		var free := Collide.push_out_near(w.solid_grid, p, BoarSim.RADIUS, BoarSim.TALL)
		check(free.distance_to(p) < 0.01, "nothing in the way at %s" % p)


func test_too_near_and_she_warns_then_charges() -> void:
	var w := _world()
	_put(w, w.boars.pos + w.boars.facing * 3.0)
	w.boars.step(w)
	check_eq(w.boars.phase, BoarSim.Phase.SNORT, "she has seen them")
	var ticks := 0
	while w.boars.phase == BoarSim.Phase.SNORT and ticks < 999:
		w.boars.step(w)
		ticks += 1
	check(ticks * SimClock.DT > 1.2, "with time to do something: %.2f s" % (ticks * SimClock.DT))
	check_eq(w.boars.phase, BoarSim.Phase.CHARGE, "nobody did")
	for _i in 240:
		w.boars.step(w)
	check_eq(w.boars.hits[0], 1, "bowled over once, not twice")
	check_eq(w.boars.seen_off, 0, "nothing to be proud of")


func test_a_step_aside_is_enough() -> void:
	var w := _world()
	_put(w, w.boars.pos + w.boars.facing * 3.0)
	while w.boars.phase != BoarSim.Phase.CHARGE:
		w.boars.step(w)
	var f := w.boars.facing
	_put(w, w.boars.pos + f * 3.0 + Vector3(-f.z, 0.0, f.x) * 1.6)
	for _i in 300:
		w.boars.step(w)
	check_eq(w.boars.hits[0], 0, "she goes by")
	check_eq(w.boars.seen_off, 1, "and it counts")


func test_a_taut_leash_across_her_line_trips_her() -> void:
	var w := _world()
	var ahead := w.boars.pos + w.boars.facing * 3.0
	_put(w, ahead)
	while w.boars.phase != BoarSim.Phase.CHARGE:
		w.boars.step(w)
	var f := w.boars.facing
	var side := Vector3(-f.z, 0.0, f.x)
	w.humans[0].position = ahead + side * 1.5
	w.dogs[0].position = ahead - side * 1.5
	w.ropes[0].stretch = 1.0
	for _i in 120:
		w.boars.step(w)
	check_eq(w.boars.phase, BoarSim.Phase.DAZED, "she sits down")
	check_eq(w.boars.tripped, 1, "over the leash")
	check_eq(w.boars.hits[0], 0, "and reaches nobody")


func test_a_bark_calls_it_off() -> void:
	var w := _world()
	_put(w, w.boars.pos + w.boars.facing * 3.0)
	w.boars.step(w)
	w.dogs[0].woofs += 1
	w.boars.step(w)
	check_eq(w.boars.phase, BoarSim.Phase.FLEE, "they trot away")
	check_eq(w.boars.seen_off, 1, "and it counts")


func test_she_goes_home_and_leaves_them_be_a_while() -> void:
	var w := _world()
	_put(w, w.boars.pos + w.boars.facing * 3.0)
	var ticks := 0
	w.boars.step(w)
	while w.boars.phase != BoarSim.Phase.ROAM and ticks < 4000:
		w.boars.step(w)
		ticks += 1
	check(ticks < 4000, "she is back on her round in %.1f s" % (ticks * SimClock.DT))
	_put(w, w.boars.pos + Vector3(1.5, 0.0, 0.0))
	for _i in 120:
		w.boars.step(w)
	check_eq(w.boars.phase, BoarSim.Phase.ROAM, "calm for now")


func _put(w: SimWorld, p: Vector3) -> void:
	w.humans[0].position = p
	w.dogs[0].position = p + Vector3(0.5, 0.0, 0.5)


func _world() -> SimWorld:
	return SimWorld.new(3, 1, LayoutFiles.load_layout(LAYOUT, DataReader.new()))
