extends TestCase
## The Raval and its skater (docs/specs/raval.md): what a leash across the line
## does at each height, that the walk by itself is safe to learn from, and that
## the barri has what makes it itself.

const LAYOUT := "res://data/layouts/raval.json"


func _world(human: Vector3, dog: Vector3) -> SimWorld:
	var lay := LayoutFiles.load_layout(LAYOUT, DataReader.new())
	var w := SimWorld.new(1, 1, lay)
	w.humans[0].position = human
	w.dogs[0].position = dog
	w.autopilots[0].enabled = false
	return w


## Lays the leash straight between two points, `high` off the ground.
func _lay(w: SimWorld, a: Vector3, b: Vector3, high: float) -> void:
	var points := w.ropes[0].points
	for k in points.size():
		var p := a.lerp(b, float(k) / (points.size() - 1))
		points[k] = Vector3(p.x, w.skater.from.y + high, p.z)
	w.ropes[0].points = points


## Runs only the skater against a leash held still at `high`, once along.
func _pass(high: float) -> SimWorld:
	var far := Vector3(84.0, 0.15, 40.0)
	var w := _world(far, Vector3(84.0, 0.15, 48.0))
	_lay(w, far, Vector3(84.0, 0.15, 48.0), high)
	for _t in roundi(12.0 * SimClock.HZ):
		w.skater.step(w)
	return w


func test_a_leash_on_the_ground_is_rolled_over() -> void:
	var w := _pass(0.05)
	check_eq(w.skater.jumped, 0, "nothing to jump")
	check_eq(w.skater.falls, 0, "nobody falls")


func test_a_low_leash_is_ollied() -> void:
	var w := _pass(0.4)
	check_eq(w.skater.jumped, 1, "one ollie")
	check_eq(w.skater.falls, 0, "nobody falls")


func test_a_leash_too_high_takes_them_down_and_the_human_with_them() -> void:
	var w := _pass(0.9)
	check_eq(w.skater.jumped, 0, "not cleared")
	check_eq(w.skater.falls, 1, "one fall")
	check_eq(w.skater.hits[0], 1, "and it pulls the human along")


func test_the_skater_calls_before_they_ride() -> void:
	var w := _world(Vector3(20.0, 0.15, 60.0), Vector3(21.0, 0.15, 60.0))
	var called := 0
	while w.skater.phase == SkaterSim.Phase.WAIT and called < 2000:
		called += 1 if w.skater.calling() else 0
		w.skater.step(w)
	check(called > SimClock.HZ, "over a second of warning")


func test_the_barri_has_its_parts() -> void:
	var lay := LayoutFiles.load_layout(LAYOUT, DataReader.new())
	for id: String in ["rav_museu", "rav_gat", "pati_font", "rav_sant_pau_camp", "palm_rav_w_3"]:
		check(lay.solid(id) != null, "%s stands" % id)
	check_eq(LayoutAudit.routes(lay), [] as Array[String], "its walks are clear")


func test_an_ollie_is_not_a_kickflip() -> void:
	var shown: Array[bool] = []
	for leap in range(1, 7):
		shown.append(SkaterView.showy(leap))
	check_eq(shown, [false, false, true, false, false, true] as Array[bool], "each third one")
	var far := Vector3(84.0, 0.15, 40.0)
	var world := _world(far, Vector3(84.0, 0.15, 48.0))
	_lay(world, far, Vector3(84.0, 0.15, 48.0), 0.4)
	var view := SkaterView.new()
	view.bind(world)
	var most := 0.0
	var least_up := 1.0
	for t in 1200:
		view.before_step()
		world.skater.step(world)
		view.draw(1.0)
		if world.skater.phase == SkaterSim.Phase.OLLIE:
			most = maxf(most, view.board.basis.z.y)
			least_up = minf(least_up, view.board.basis.y.normalized().y)
	check(most > 0.4, "the nose comes up (%.2f)" % most)
	check(least_up > 0.7, "and the wheels stay under it (%.2f)" % least_up)
	view.free()
