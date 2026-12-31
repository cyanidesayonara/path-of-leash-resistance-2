extends TestCase
## Every flock spot in every layout (docs/specs/pigeons.md, How it fails):
## clear of solids by the flock's spread, so no bird lands in a bench, and
## off the human's route, so the human never bursts it walking by.

const LAYOUTS := "res://data/layouts"
const CLEAR_SAMPLES := 16


func test_flock_spots_are_clear_and_off_the_route() -> void:
	var found := 0
	for file in DirAccess.get_files_at(LAYOUTS):
		if not file.ends_with(".json"):
			continue
		var r := DataReader.new()
		var lay := LayoutFiles.load_layout(LAYOUTS.path_join(file), r)
		check(r.errors.is_empty(), "%s loads" % file)
		# the human walks from their spawn to route_0 first (SimWorld)
		var route := lay.route("route")
		if lay.anchors.has("spawn_human") and not route.is_empty():
			route.push_front(lay.anchor("spawn_human"))
		for spot in PigeonSim.spots_of(lay):
			found += 1
			_check_clear(lay, spot, file)
			if route.size() > 1:
				var off := _route_distance(route, spot)
				check(
					off >= PigeonSim.ROUTE_CLEAR,
					"%s: spot %s is %.1f m from the route" % [file, spot, off]
				)
	check(found > 0, "some layout has a flock")


func test_the_plaza_world_has_its_flock() -> void:
	var lay := LayoutFiles.load_layout(LAYOUTS.path_join("placa_del_sol.json"), DataReader.new())
	var w := SimWorld.new(1, 1, lay)
	check(w.flock != null, "a flock")
	check_eq(w.flock.spots.size(), 4, "four spots")
	var street := LayoutFiles.load_layout(LAYOUTS.path_join("test_street.json"), DataReader.new())
	check(SimWorld.new(1, 1, street).flock == null, "no flock on the test street")


## The middle and points round the spread's edge stand on nothing solid.
func _check_clear(lay: Layout, spot: Vector3, file: String) -> void:
	var pts: Array[Vector3] = [spot]
	for k in CLEAR_SAMPLES:
		var a := TAU * k / CLEAR_SAMPLES
		pts.append(spot + Vector3(cos(a), 0.0, sin(a)) * PigeonSim.SPREAD)
	for p in pts:
		var bird := p + Vector3(0.0, 0.05, 0.0)
		check(
			Collide.push_out(lay.solids, bird, 0.1, 0.3) == bird,
			"%s: a bird at %s would stand in a solid" % [file, p]
		)


func _route_distance(route: Array[Vector3], p: Vector3) -> float:
	var best := INF
	var q := Vector2(p.x, p.z)
	for i in range(1, route.size()):
		var r0 := route[i - 1]
		var r1 := route[i]
		if p.y < minf(r0.y, r1.y) - 2.0 or p.y > maxf(r0.y, r1.y) + 2.0:
			continue
		var a := Vector2(r0.x, r0.z)
		var b := Vector2(r1.x, r1.z)
		best = minf(best, q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b)))
	return best
