extends TestCase
## The rising bollards of the Gòtic (docs/specs/pilones.md): by the clock,
## walked over while down, a post for bodies and the leash while up.

const LAYOUT := "res://data/layouts/gotic.json"


static func _middle() -> Vector3:
	for s in LayoutFiles.load_layout(LAYOUT, DataReader.new()).solids:
		if s.id == "ferran_pilona_2":
			return Vector3(s.center.x, 0.15, s.center.z)
	return Vector3.INF


func _world() -> SimWorld:
	return SimWorld.new(1, 1, LayoutFiles.load_layout(LAYOUT, DataReader.new()))


func _run_to(w: SimWorld, phase: PilonaSim.Phase) -> void:
	var none: Array[InputFrame] = [InputFrame.new()]
	for i in PilonaSim.ROUND * 2:
		if w.pilones.phase() == phase:
			return
		w.step(none)
	check(false, "the phase never came")


func test_three_stand_across_carrer_de_ferran() -> void:
	var w := _world()
	check_eq(w.pilones.posts.size(), 3, "a row of three")
	check(
		PilonaSim.none_in(
			LayoutFiles.load_layout(LAYOUT.replace("gotic", "sitges"), DataReader.new()).solids
		),
		"none in Sitges"
	)


func test_down_they_are_paving_and_up_they_are_posts() -> void:
	var middle := _middle()
	var w := _world()
	var body := middle + Vector3(0.1, 0.0, 0.0)
	var past := Collide.push_out_near(w.solid_grid, body, HumanSim.RADIUS, HumanSim.HEIGHT)
	check(past == body, "walked over while down")
	_run_to(w, PilonaSim.Phase.UP)
	past = Collide.push_out_near(w.solid_grid, body, HumanSim.RADIUS, HumanSim.HEIGHT)
	check(past.distance_to(middle) > 0.43, "pushed off one that stands")
	var o := w.rope_obstacles.center.find(Vector2(middle.x, middle.z))
	check_near(w.rope_obstacles.top[o], 1.15, 0.001, "and the leash meets it")
	check(
		HumanAutopilot.pole_ahead(middle - Vector3(1.0, 0.0, 0.0), Vector3.RIGHT, w.rope_obstacles),
		"tall enough to walk into"
	)
	_run_to(w, PilonaSim.Phase.DOWN)
	check_near(w.rope_obstacles.top[o], 0.15, 0.001, "and lets it go again")


func test_the_layout_keeps_its_own_posts() -> void:
	var lay := LayoutFiles.load_layout(LAYOUT, DataReader.new())
	SimWorld.new(1, 1, lay)
	for s in lay.solids:
		if s.kind.id == PilonaSim.KIND:
			check_near(s.bottom(), 0.15, 0.001, "%s was not moved" % s.id)


func test_one_coming_up_under_a_human_trips_them_once() -> void:
	var middle := _middle()
	var w := _world()
	_run_to(w, PilonaSim.Phase.STROBE)
	var none: Array[InputFrame] = [InputFrame.new()]
	for i in PilonaSim.ROUND:
		if w.pilones.phase() == PilonaSim.Phase.STROBE:
			w.humans[0].position = middle + Vector3(0.05, 0.0, 0.0)
		w.step(none)
		if w.pilones.phase() == PilonaSim.Phase.UP:
			break
	check_eq(w.pilones.hits[0], 1, "one trip")
	check(w.humans[0].position.distance_to(middle) > 0.4, "and they are off it")


func test_the_clock_alone_decides() -> void:
	var a := _world()
	var b := _world()
	var none: Array[InputFrame] = [InputFrame.new()]
	var run: Array[InputFrame] = [InputFrame.make(Vector2.LEFT, InputFrame.Act.SPRINT)]
	for i in 1500:
		a.step(none)
		b.step(run)
		if a.pilones.up() != b.pilones.up():
			check(false, "the dog moved the clock at %d" % i)
			return
	check(a.pilones.until_rise() >= 0.0, "in step")
