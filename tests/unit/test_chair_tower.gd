extends TestCase
## The chair seller's tower at Els Encants (docs/specs/poblenou.md): what each
## way of holding a leash round it does, and that a fall is fair.

const LAYOUT := "res://data/layouts/poblenou.json"
const FAR := Vector3(30.0, 0.15, 60.0)


## The human east of the tower, so it leans that way.
func _world(human := Vector3(4.0, 0.0, 0.0), dog := Vector3(6.0, 0.0, 0.0)) -> SimWorld:
	var lay := LayoutFiles.load_layout(LAYOUT, DataReader.new())
	var w := SimWorld.new(1, 1, lay)
	w.humans[0].position = w.chairs.at + human
	w.dogs[0].position = w.chairs.at + dog
	w.autopilots[0].enabled = false
	return w


func _post_of(w: SimWorld) -> int:
	for i in w.rope_obstacles.size():
		var c := w.rope_obstacles.center[i]
		if c.distance_to(Vector2(w.chairs.at.x, w.chairs.at.z)) < 0.1:
			return i
	return -1


## Runs only the tower, the leash held as it is told: round the post or not.
func _run(w: SimWorld, seconds: float, held := false, stretch := 1.1) -> void:
	w.ropes[0].touch = PackedInt32Array([_post_of(w)] if held else [])
	w.ropes[0].stretch = stretch
	for _t in roundi(seconds * SimClock.HZ):
		w.chairs.step(w)


func _leaning(w: SimWorld) -> void:
	var left := 20 * SimClock.HZ
	while w.chairs.lean < 0.3 and left > 0:
		w.chairs.step(w)
		left -= 1


func test_it_stands_while_nobody_is_near() -> void:
	var w := _world(FAR, FAR)
	_run(w, 30.0)
	check_eq(w.chairs.phase, ChairTower.Phase.STAND, "nobody to sell to")
	check_eq(w.chairs.falls, 0, "it stands")


func test_it_falls_with_no_leash_round_it() -> void:
	var w := _world()
	_leaning(w)
	check(w.chairs.way.dot(Vector3.RIGHT) > 0.99, "toward whoever is on the phone")
	_run(w, 5.0)
	check_eq(w.chairs.falls, 1, "down it comes")
	check_eq(w.chairs.saves, 0, "nobody held it")


func test_a_slack_leash_holds_nothing() -> void:
	var w := _world(Vector3(4.0, 0.0, 0.0), Vector3(-5.0, 0.0, 1.0))
	_leaning(w)
	w.humans[0].position = w.chairs.at + Vector3(-5.0, 0.0, -1.0)
	_run(w, 5.0, true, 1.0)
	check_eq(w.chairs.falls, 1, "round it but slack")


func test_a_tight_leash_the_other_way_saves_it() -> void:
	var w := _world()
	_leaning(w)
	w.dogs[0].position = w.chairs.at + Vector3(-5.0, 0.0, 1.0)
	w.humans[0].position = w.chairs.at + Vector3(-1.0, 0.0, 3.0)
	_run(w, 3.0, true)
	check_eq(w.chairs.saves, 1, "held up")
	check_eq(w.chairs.falls, 0, "it never came down")
	check_eq(w.chairs.phase, ChairTower.Phase.STAND, "upright again")


func test_she_can_hold_it_with_her_human_still_in_the_way() -> void:
	var w := _world()
	_leaning(w)
	w.dogs[0].position = w.chairs.at + Vector3(-2.0, 0.0, 0.0)
	_run(w, 3.0, true)
	check_eq(w.chairs.saves, 1, "she pulls, they only stand there")


func test_a_leash_pulled_with_the_lean_brings_it_down_sooner() -> void:
	var alone := _world()
	_leaning(alone)
	var pulled := _world()
	_leaning(pulled)
	var times: Array[int] = [0, 0]
	for k in 2:
		var w := pulled if k == 1 else alone
		w.ropes[0].touch = PackedInt32Array([_post_of(w)] if k == 1 else [])
		w.ropes[0].stretch = 1.1
		while w.chairs.falls == 0 and times[k] < 2000:
			w.chairs.step(w)
			times[k] += 1
	check(times[1] < times[0], "sooner: %d against %d ticks" % [times[1], times[0]])


func test_a_fall_hits_once_and_only_who_stayed() -> void:
	var under := _world(Vector3(2.0, 0.0, 0.0))
	_run(under, 14.0)
	check_eq(under.chairs.hits[0], under.chairs.falls, "one hit a fall")
	check_eq(under.chairs.hits[0], 1, "chairs, for somebody on the phone")
	var gone := _world(Vector3(2.0, 0.0, 0.0))
	_leaning(gone)
	gone.humans[0].position = gone.chairs.at + Vector3(0.0, 0.0, 3.0)
	_run(gone, 5.0)
	check_eq(gone.chairs.falls, 1, "it came down")
	check_eq(gone.chairs.hits[0], 0, "on nobody")


func test_it_warns_before_it_falls() -> void:
	var w := _world()
	var warned := 0
	while w.chairs.falls == 0 and warned < 3000:
		warned += 1 if w.chairs.warns() else 0
		w.chairs.step(w)
	check(warned > 2 * SimClock.HZ, "over two seconds: %d ticks" % warned)


func test_the_barri_has_its_parts() -> void:
	var lay := LayoutFiles.load_layout(LAYOUT, DataReader.new())
	for id: String in ["pob_chairs", "pob_torre", "pob_xemeneia", "pob_roof", "pob_ping_1"]:
		check(lay.solid(id) != null, "%s stands" % id)
	check_eq(LayoutAudit.routes(lay), [] as Array[String], "its walks are clear")
	check(_post_of(_world()) >= 0, "the leash knows the tower")
