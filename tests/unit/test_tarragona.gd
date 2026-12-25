extends TestCase
## Tarragona (docs/specs/tarragona.md): the map on its three levels, and the
## colla that closes its pinya by the clock, whoever is there.

const LAYOUT := "res://data/layouts/tarragona.json"
const LANE := -3.8  # m, the walk from the tower's foot
const WALKS: Array[String] = ["tarragona_walk", "tarragona_back", "tarragona_far"]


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


func test_the_cathedral_stands_over_everything() -> void:
	var layout := _layout()
	var church := layout.solid(TarracoTown.CHURCH)
	var cache: Dictionary[String, Material] = {}
	var box := TarracoTown.mesh(church, cache).get_aabb()
	var top := church.center.y + box.end.y
	for s in layout.solids:
		if s.kind.id == "building" and s != church:
			check(top > s.top() + 8.0, "its tower is over %s" % s.id)
	check(church.bottom() > 11.0, "at the top of the town: %.1f m" % church.bottom())


func test_the_colla_runs_by_the_clock() -> void:
	var w := _world()
	var seen := {}
	for _i in PinyaSim.ROUND:
		w.pinya.step(w)
		seen[w.pinya.phase()] = true
	check_eq(seen.size(), PinyaSim.TIMES.size(), "every phase comes round")
	check_eq(w.pinya.phase(), PinyaSim.Phase.REST, "and round again")
	check_eq(w.pinya.clean, 0, "nobody near: nothing to be proud of")
	var total := 0.0
	for t in PinyaSim.TIMES:
		total += t
	check(is_equal_approx(total, PinyaSim.CYCLE), "the phases fill the round")


func test_there_is_time_to_walk_past_on_the_lane() -> void:
	var w := _world()
	var route := _layout().route("route")
	var near := INF
	for k: int in route.size() - 1:
		var p := Geometry3D.get_closest_point_to_segment(w.pinya.middle, route[k], route[k + 1])
		near = minf(near, Vector2(p.x - w.pinya.middle.x, p.z - w.pinya.middle.z).length())
	check(near < PinyaSim.REACH - 0.5, "the walk goes over their ground: %.1f m" % near)
	check(near > PinyaSim.CORE + 1.0, "and past the pinya once it stands")
	var across := 2.0 * sqrt(PinyaSim.REACH * PinyaSim.REACH - near * near) / HumanSim.WALK_SPEED
	var clear := PinyaSim.REST_TIME + PinyaSim.CALL_TIME
	check(across < clear - 1.0, "time to cross: %.1f of %.1f s" % [across, clear])


func test_a_human_on_their_ground_is_swept_up_once() -> void:
	var w := _world()
	var at := w.pinya.middle + Vector3(1.0, 0.0, -4.0)
	_until(w, PinyaSim.Phase.CALL, at)
	for _i in roundi(PinyaSim.CALL_TIME * SimClock.HZ) - 2:
		w.pinya.step(w)
	check_eq(w.pinya.hits[0], 0, "the call does no harm")
	_until(w, PinyaSim.Phase.OPEN, at)
	check_eq(w.pinya.hits[0], 1, "one crack a round, however long they stand there")
	check_eq(w.pinya.clean, 0, "and it is no save")


func test_held_back_and_then_past_the_tower_is_a_save() -> void:
	var w := _world()
	var side := Vector3(-PinyaSim.AROUND - 1.0, 0.0, LANE)
	_until(w, PinyaSim.Phase.CLIMB, w.pinya.middle + side)
	check_eq(w.pinya.hits[0], 0, "no crack from beside it")
	check_eq(w.pinya.clean, 0, "but they are not past it yet")
	_walk_over(w, side)
	check_eq(w.pinya.hits[0], 0, "the lane is free while it stands")
	check_eq(w.pinya.clean, 1, "past it")


func test_swept_up_or_turned_back_is_no_way_past() -> void:
	var w := _world()
	var side := Vector3(-PinyaSim.AROUND - 1.0, 0.0, LANE)
	_until(w, PinyaSim.Phase.REST, w.pinya.middle + side)
	for _i in 4 * SimClock.HZ:  # so they are halfway over at the call
		w.pinya.step(w)
	_walk_over(w, side)
	check_eq(w.pinya.hits[0], 1, "caught as they run in")
	check_eq(w.pinya.clean, 0, "so that way over does not count")
	_until(w, PinyaSim.Phase.CLIMB, w.pinya.middle + side)
	for x: float in [4.0, 6.0, 3.0, 0.0]:
		w.humans[0].position = w.pinya.middle + side + Vector3.RIGHT * x
		w.pinya.step(w)
	check_eq(w.pinya.clean, 0, "nor does going a little way in and back")


func test_a_dog_among_the_legs_gets_the_kerchief() -> void:
	var w := _world()
	w.dogs[0].position = w.pinya.middle
	_until(w, PinyaSim.Phase.CLIMB, _far(w))
	check(w.pinya.kerchief[0] > 0.0, "she wears it")
	check_eq(w.pinya.hits[0], 0, "and no phone was hurt")
	check_eq(w.pinya.sway, 0.0, "standing still she shakes nothing")
	w.dogs[0].velocity = Vector3.RIGHT * (PinyaSim.BUMP_SPEED + 1.0)
	w.pinya.step(w)
	check(w.pinya.sway > 0.0, "tearing through, she does")
	w.dogs[0].position = _far(w)
	for _i in roundi((PinyaSim.KERCHIEF + 0.1) * SimClock.HZ):
		w.pinya.step(w)
	check_eq(w.pinya.kerchief[0], 0.0, "and it comes off in the end")


func test_the_view_shows_the_warning_and_the_tower() -> void:
	var w := _world()
	var view := HazardView.new()
	view.bind(w)
	check_eq(view.find_children("*", "PinyaView", true, false).size(), 1, "with the other hazards")
	view.free()
	var colla := PinyaView.new()
	colla.bind(w)
	var ring: MeshInstance3D = colla.get_node("Ring")
	var tower: Node3D = colla.get_node("Tower")
	check(not ring.visible, "no ring while they rest")
	_until(w, PinyaSim.Phase.CALL, _far(w))
	colla.draw(0.0)
	check(ring.visible, "a ring round their ground when the gralla calls")
	check(_widest(colla) > PinyaSim.CORE + 1.0, "they are still about")
	w.dogs[0].position = w.pinya.middle
	_until(w, PinyaSim.Phase.CROWN, _far(w))
	colla.draw(0.0)
	check(tower.visible, "the tower is up")
	check(not ring.visible, "and the ring gone")
	check(_widest(colla) <= PinyaSim.CORE, "the pinya fits its ground: %.2f" % _widest(colla))
	var scarf: MeshInstance3D = colla.get_node("Kerchief0")
	check(scarf.visible, "the dog has her kerchief")
	colla.free()


## The human goes along the lane at a walk, from `side` to the other side.
static func _walk_over(w: SimWorld, side: Vector3) -> void:
	var steps := roundi(-2.0 * side.x / HumanSim.WALK_SPEED * SimClock.HZ)
	for k in steps + 1:
		var x := lerpf(side.x, -side.x, k / float(steps))
		w.humans[0].position = w.pinya.middle + Vector3(x, 0.0, side.z)
		w.pinya.step(w)


## m from the middle to the furthest casteller of the crowd.
static func _widest(colla: PinyaView) -> float:
	var most := 0.0
	for at in colla.spots:
		most = maxf(most, at.length())
	return most


func test_a_human_sees_every_railing() -> void:
	# A shorter one hides nothing (WayRound.LONG): they stood at the end of
	# the Balcó for good, a corner down on the beach in plain sight.
	for s in _layout().solids:
		if s.kind.id == "iron_rail":
			check(maxf(s.half.x, s.half.z) >= WayRound.LONG, "%s is long enough" % s.id)


func _layout() -> Layout:
	return LayoutFiles.load_layout(LAYOUT, DataReader.new())


func _world() -> SimWorld:
	var w := SimWorld.new(3, 1, _layout())
	check(w.pinya != null, "a colla rehearses here")
	w.humans[0].position = _far(w)
	w.dogs[0].position = _far(w)
	return w


static func _far(w: SimWorld) -> Vector3:
	return w.pinya.middle + Vector3(-40.0, 0.0, 0.0)


## Steps its clock until the phase begins, the human standing at `at`.
func _until(w: SimWorld, phase: PinyaSim.Phase, at: Vector3) -> void:
	for _i in PinyaSim.ROUND * 2:
		var before := w.pinya.phase()
		w.humans[0].position = at
		w.pinya.step(w)
		if w.pinya.phase() == phase and before != phase:
			return
