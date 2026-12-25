extends TestCase
## Sitges (docs/specs/sitges.md): the map round the church's rock, and the
## wave that comes over the seawall by the clock, whoever is there.

const LAYOUT := "res://data/layouts/sitges.json"
const WALKS: Array[String] = ["sitges_walk", "sitges_back", "sitges_far"]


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


func test_the_church_stands_on_a_rock_over_the_town() -> void:
	var layout := _layout()
	var church := layout.solid("sitges_church_w")
	var foot := church.center.y - church.half.y
	check(foot > 5.0, "%.1f m up" % foot)
	var cache: Dictionary[String, Material] = {}
	var box := SitgesTown.mesh(church, cache).get_aabb()
	var top := church.center.y + box.end.y
	for s in layout.solids:
		if s.kind.id == "building" and s != church:
			check(top > s.top() + 8.0, "its tower is over %s" % s.id)
	check(Coast.land(layout).end.y < 80.0, "the land ends at the seawall, the beaches past it")


func test_the_wave_runs_by_the_clock() -> void:
	var w := _world()
	var seen := {}
	for _i in WaveSim.ROUND:
		w.wave.step(w)
		seen[w.wave.phase()] = true
	check_eq(seen.size(), 4, "calm, swell, wash, drain")
	check_eq(w.wave.phase(), WaveSim.Phase.CALM, "and round again")
	check_eq(w.wave.clean, 0, "nobody near: nothing to be proud of")
	var across := w.wave.ground.size.x / HumanSim.WALK_SPEED
	var clear := WaveSim.CALM_TIME + WaveSim.SWELL_TIME
	check(across < clear - 1.0, "there is time to cross: %.1f of %.1f s" % [across, clear])


func test_a_human_under_it_gets_one_soaking() -> void:
	var w := _world()
	var mid := _middle(w)
	_until(w, WaveSim.Phase.SWELL, mid)
	check_eq(w.wave.hits[0], 0, "the warning is dry")
	_until(w, WaveSim.Phase.DRAIN, mid)
	check_eq(w.wave.hits[0], 1, "one crack a wave, however long they stand there")
	check_eq(w.wave.clean, 0, "and it is no save")


func test_kept_out_of_it_is_a_save() -> void:
	var w := _world()
	var g := w.wave.ground
	var dry := Vector3(_middle(w).x, 0.15, g.position.y - 1.0)
	_until(w, WaveSim.Phase.WASH, dry)
	_until(w, WaveSim.Phase.DRAIN, dry)
	check_eq(w.wave.hits[0], 0, "no crack on the dry side")
	check_eq(w.wave.clean, 1, "a save")


func test_a_wet_dog_drips_and_comes_to_no_harm() -> void:
	var w := _world()
	w.dogs[0].position = _middle(w)
	_until(w, WaveSim.Phase.DRAIN, _far(w))
	check(w.wave.dripping[0] > 0.0, "she is wet")
	check_eq(w.wave.hits[0], 0, "and no phone was hurt")
	_until(w, WaveSim.Phase.CALM, _far(w))
	w.dogs[0].position = _far(w)
	for _i in roundi(WaveSim.DRIPS * SimClock.HZ):
		if w.wave.dripping[0] > 0.0:
			w.wave.step(w)
	check_eq(w.wave.dripping[0], 0.0, "she dries")


func test_the_view_shows_the_warning_and_the_water() -> void:
	var w := _world()
	var view := HazardView.new()
	view.bind(w)
	var waves := view.find_children("*", "WaveView", true, false)
	check_eq(waves.size(), 1, "it is drawn with the other hazards")
	_until(w, WaveSim.Phase.SWELL, _far(w))
	for _i in 60:
		w.wave.step(w)
	view.draw(0.0)
	var wave := WaveView.new()
	wave.bind(w)
	var swell: MeshInstance3D = wave.get_node("Swell")
	check(swell.visible, "the sea heaps up")
	_until(w, WaveSim.Phase.WASH, _far(w))
	for _i in 40:
		w.wave.step(w)
	wave.draw(0.0)
	var reach: float = wave.sheet.get_shader_parameter("reach")
	check(reach > 0.7, "the sheet has run up: %.2f" % reach)
	wave.free()
	view.free()


func _layout() -> Layout:
	return LayoutFiles.load_layout(LAYOUT, DataReader.new())


func _world() -> SimWorld:
	var w := SimWorld.new(3, 1, _layout())
	check(w.wave != null, "a wave breaks here")
	w.humans[0].position = _far(w)
	return w


static func _middle(w: SimWorld) -> Vector3:
	var g := w.wave.ground
	return Vector3(g.get_center().x, 0.15, g.get_center().y)


static func _far(w: SimWorld) -> Vector3:
	return _middle(w) + Vector3(-40.0, 0.0, 0.0)


## Steps its clock until the phase begins, the human standing at `at`.
func _until(w: SimWorld, phase: WaveSim.Phase, at: Vector3) -> void:
	for _i in WaveSim.ROUND * 2:
		var before := w.wave.phase()
		w.humans[0].position = at
		w.wave.step(w)
		if w.wave.phase() == phase and before != phase:
			return
