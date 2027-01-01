extends TestCase
## Who passes through a barri (docs/specs/street-life.md, Passing through): strollers
## round their loops, and riders who stop for anybody and for a leash.

const STREET := "res://data/layouts/test_street.json"


func _world() -> SimWorld:
	return SimWorld.new(1, 1, LayoutFiles.load_layout(STREET, DataReader.new()))


func _loop(z := 8.0) -> PackedVector3Array:
	return PackedVector3Array(
		[
			Vector3(5, 0, z + 0.8),
			Vector3(45, 0, z + 0.8),
			Vector3(45.6, 0, z),
			Vector3(45, 0, z - 0.8),
			Vector3(5, 0, z - 0.8),
			Vector3(4.4, 0, z),
		]
	)


func _rider(w: SimWorld, kind := RiderSim.Kind.BIKE) -> RiderSim:
	w.riders = RiderSim.new([{"kind": kind, "route": _loop()}])
	w.riders.seg[0] = 0
	w.riders.along[0] = 2.0
	w.riders.pos[0] = Vector3(7, 0, 8.8)
	w.riders.facing[0] = Vector3.RIGHT
	return w.riders


func _park(w: SimWorld, dog: Vector3, human: Vector3) -> void:
	w.dogs[0].position = dog
	w.humans[0].position = human
	w.reset_leash(0)


func test_a_rider_goes_round_and_slows_for_the_ends() -> void:
	var w := _world()
	var r := _rider(w)
	_park(w, Vector3(30, 0, -12), Vector3(31, 0, -12))
	var slowest := INF
	var fastest := 0.0
	for _i in roundi(40.0 * SimClock.HZ):
		r.step(w, SimClock.DT)
		slowest = minf(slowest, r.speed[0])
		fastest = maxf(fastest, r.speed[0])
	check(fastest > 3.5, "at speed down the street (%.1f m/s)" % fastest)
	check(slowest < 2.2 and slowest > 1.0, "and slowly round the end (%.1f m/s)" % slowest)
	check(absf(r.pos[0].z - 8.0) < 0.9, "on its loop")


func test_a_rider_stops_for_a_dog_and_goes_on() -> void:
	var w := _world()
	var r := _rider(w)
	_park(w, Vector3(20, 0, 8.8), Vector3(20, 0, 5))
	for _i in roundi(8.0 * SimClock.HZ):
		r.step(w, SimClock.DT)
	check_eq(r.speed[0], 0.0, "stopped")
	var gap := 20.0 - r.pos[0].x
	check(gap > 0.8 and gap < 2.5, "a little short of her (%.1f m)" % gap)
	_park(w, Vector3(20, 0, -5), Vector3(20, 0, -8))
	for _i in roundi(4.0 * SimClock.HZ):
		r.step(w, SimClock.DT)
	check(r.pos[0].x > 21.0, "and on when she has gone")


func test_a_rider_stops_for_a_leash() -> void:
	for kind: int in RiderSim.SPEEDS:
		var w := _world()
		var r := _rider(w, kind)
		_park(w, Vector3(20, 0, 10.6), Vector3(20, 0, 6.6))
		for _i in roundi(9.0 * SimClock.HZ):
			r.step(w, SimClock.DT)
		check(r.pos[0].x < 19.7, "kind %d did not ride into it" % kind)
		check_eq(r.speed[0], 0.0, "kind %d waits" % kind)


func test_people_stroll_round_some_two_by_two() -> void:
	var rt: Array[Vector3] = []
	rt.assign(_loop())
	var c := CrowdSim.new([{"route": rt, "loop": "crowd_pass"}])
	check(c.size() >= 4, "several on it (%d)" % c.size())
	var pairs := 0
	for _i in roundi(60.0 * SimClock.HZ):
		c.step(SimClock.DT)
	for i in c.size():
		check(absf(c.pos[i].z - 8.0) < 1.0, "%d is on the loop" % i)
		if c.stroll.lead[i] >= 0:
			pairs += 1
			var gap := c.pos[i].distance_to(c.pos[c.stroll.lead[i]])
			check(gap < CrowdParty.ABREAST + 0.4, "%d keeps up (%.2f m)" % [i, gap])
	check(pairs > 0, "and some have company")


func test_every_kind_is_drawn() -> void:
	var w := _world()
	var defs: Array[Dictionary] = []
	for kind: int in RiderSim.SPEEDS:
		defs.append({"kind": kind, "route": _loop(6.0 + kind)})
	w.riders = RiderSim.new(defs)
	var v := RiderView.new()
	v.bind(w)
	for _i in 60:
		v.before_step()
		w.riders.step(w, SimClock.DT)
		w.tick += 1
		v.draw(1.0)
	for kind: int in RiderSim.SPEEDS:
		var body := MeshSpots.at(v._sets[kind].shade, 0)
		check(body.origin.distance_to(w.riders.pos[kind]) < 0.5, "kind %d is where it rides" % kind)
		var ahead := -body.basis.z.normalized().dot(w.riders.facing[kind])
		var side_on := kind == RiderSim.Kind.SKATE
		check(absf(ahead) < 0.5 if side_on else ahead > 0.9, "kind %d faces its way" % kind)
	v.free()


func test_nobody_walks_over_the_rugs_at_els_encants() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/poblenou.json", DataReader.new())
	for name in lay.route_names():
		if not name.begins_with("crowd_pass") and not name.begins_with("crowd_ride"):
			continue
		var loop := lay.route(name)
		for i in loop.size():
			var a := Vector2(loop[i].x, loop[i].z)
			var next := loop[(i + 1) % loop.size()]
			for rug in MarketFurniture.RUGS:
				var box := Rect2(rug - MarketFurniture.RUG * 0.5, MarketFurniture.RUG).abs()
				var near := Geometry2D.get_closest_point_to_segment(rug, a, Vector2(next.x, next.z))
				check(not box.has_point(near), "%s keeps off the rug at %s" % [name, rug])


func test_no_wheel_goes_on_the_sand() -> void:
	for id: String in ["barceloneta", "badalona", "sitges", "poblenou", "sant_adria", "tarragona"]:
		var lay := LayoutFiles.load_layout("res://data/layouts/%s.json" % id, DataReader.new())
		for def in RiderSim.routes_of(lay):
			if def["kind"] == RiderSim.Kind.JOG:
				continue
			var loop: PackedVector3Array = def["route"]
			for s in lay.solids:
				if not s.id.begins_with(BeachDressing.SAND):
					continue
				var box := GroundMesh.rect_of(s)
				for p in loop:
					check(not box.has_point(Vector2(p.x, p.z)), "%s: %s" % [id, p])
