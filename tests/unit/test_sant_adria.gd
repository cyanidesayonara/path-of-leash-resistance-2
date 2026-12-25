extends TestCase
## Sant Adrià (docs/specs/sant-adria.md): the map round the Three Chimneys,
## and the muralist who sprays by the clock whoever comes.

const LAYOUT := "res://data/layouts/sant_adria.json"
const WALKS: Array[String] = ["sant_adria_walk", "sant_adria_back", "sant_adria_far"]


func test_the_walks_load_and_the_map_audits_clean() -> void:
	for id in WALKS:
		var r := DataReader.new()
		MissionFiles.load_mission("res://data/missions/%s.json" % id, r)
		check(r.errors.is_empty(), "%s loads: %s" % [id, r.errors])
	var layout := _layout()
	var built := GreyboxBuilder.build(layout)
	check_eq(LayoutAudit.audit(layout, built), [] as Array[String], "the map audits clean")
	check_eq(LayoutAudit.routes(layout), [] as Array[String], "its routes are open")
	built.free()


func test_three_silos_carry_chimneys_far_over_the_flats() -> void:
	var layout := _layout()
	var cache: Dictionary[String, Material] = {}
	var meshes: Dictionary[String, Mesh] = {}
	var roofs := 0.0
	for s in layout.solids:
		if s.id.begins_with("adr_flats"):
			roofs = maxf(roofs, s.top())
	var chimneys := 0
	for s in layout.solids:
		if s.kind.id == PowerStation.SILO:
			chimneys += 1
			var box := WorksFurniture.mesh_for(s, cache, meshes).get_aabb()
			var top := s.center.y + box.end.y
			check(top > roofs * 4.0, "%s: %.0f m over roofs of %.0f m" % [s.id, top, roofs])
			check(box.size.x > box.size.z + 4.0, "%s: its heads jut out on both sides" % s.id)
			check_eq(GreyboxBuilder.visibility_range_of(s), 0.0, "%s is seen from anywhere" % s.id)
	check_eq(chimneys, 3, "three of them")


func test_the_yard_is_overgrown_and_nothing_grows_in_a_wall() -> void:
	var layout := _layout()
	var built := GreyboxBuilder.build(layout)
	var patches := 0
	for n in built.get_children():
		patches += 1 if String(n.name).begins_with("Weeds") else 0
	built.free()
	check(patches > 20, "%d patches" % patches)
	var grid := SolidGrid.new(layout.solids)
	var all := Rect2(34.0, 40.0, 160.0, 66.0)
	var tufts := WildWeeds.spots(grid, all, 0.15, WildWeeds.EVERY, WildWeeds.SHARE, 1)
	check(tufts.size() > 700, "%d tufts" % tufts.size())
	for xf in tufts:
		var p := xf.origin + Vector3.UP * 0.05
		if Collide.push_out_near(grid, p, 0.1, 0.4) != p:
			check(false, "a weed inside something at %s" % p)


func test_she_sprays_by_the_clock() -> void:
	var w := _world()
	var seen := {}
	for _i in roundi(SpraySim.CYCLE * SimClock.HZ):
		w.spray.step(w)
		seen[w.spray.phase()] = true
	check_eq(seen.size(), 3, "looks, shakes, sprays")
	check_eq(w.spray.phase(), SpraySim.Phase.LOOK, "and round again")
	check_eq(w.spray.clean, 0, "nobody near: nothing to be proud of")


func test_a_human_in_the_cloud_gets_one_crack_and_reels_back() -> void:
	var w := _world()
	_until(w, SpraySim.Phase.SPRAY, w.spray.zone)
	for _i in 20:
		w.spray.step(w)
	check_eq(w.spray.hits[0], 1, "one crack a burst, however long they stand there")
	_until(w, SpraySim.Phase.LOOK, w.spray.zone)
	check_eq(w.spray.clean, 0, "and it is no save")


func test_kept_out_of_it_is_a_save() -> void:
	var w := _world()
	var aside := w.spray.zone + Vector3(SpraySim.RADIUS + 1.0, 0.0, 0.0)
	_until(w, SpraySim.Phase.SPRAY, aside)
	_until(w, SpraySim.Phase.LOOK, aside)
	check_eq(w.spray.hits[0], 0, "no crack")
	check_eq(w.spray.clean, 1, "a save")


func test_a_dog_in_the_cloud_leaves_colored_paws() -> void:
	var w := _world()
	var far := w.spray.zone + Vector3(20.0, 0.0, 0.0)
	w.dogs[0].position = w.spray.zone
	_until(w, SpraySim.Phase.SPRAY, far)
	w.spray.step(w)
	check(w.spray.dyed[0] > 0, "she took some of it with her")
	var view := SprayView.new()
	view.bind(w)
	check(view.wall != null, "the wall has its paint")
	for k in 8:
		w.dogs[0].position += Vector3(0.5, 0.0, 0.0)
		view.draw(0.0)
	check_eq(view.printed, 8, "a print every stride")
	view.free()


func _layout() -> Layout:
	return LayoutFiles.load_layout(LAYOUT, DataReader.new())


func _world() -> SimWorld:
	var w := SimWorld.new(3, 1, _layout())
	check(w.spray != null, "the muralist is at work")
	w.humans[0].position = w.spray.zone + Vector3(30.0, 0.0, 0.0)
	return w


## Steps her clock until the phase begins, the human standing at `at`.
func _until(w: SimWorld, phase: SpraySim.Phase, at: Vector3) -> void:
	for _i in roundi(SpraySim.CYCLE * 2.0 * SimClock.HZ):
		w.humans[0].position = at
		w.spray.step(w)
		if w.spray.phase() == phase:
			return
