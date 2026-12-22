extends TestCase
## Perla's digging (docs/specs/dog-traits.md): twice as fast at a flower
## bed, anywhere else too, and the dirt goes out behind her.

const PLAZA := "res://data/layouts/gracia_loop.json"
const START := Vector3(62.0, 0.15, 279.0)
const DIG := InputFrame.Act.DIG
const BEHIND := Vector3(-1.6, 0.0, 0.0)


func _world(kind: String, human_off := BEHIND, birds := Vector3.INF) -> SimWorld:
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	var w := SimWorld.new(3, 1, lay)
	w.set_dog(0, kind)
	w.autopilots[0].enabled = false
	w.dogs[0].position = START
	w.dogs[0].facing = Vector3.RIGHT
	w.humans[0].start(START + human_off, [START + human_off + Vector3(30.0, 0.0, 0.0)])
	w.reset_leash(0)
	if birds.is_finite():
		for i in w.flock.birds.size():
			w.flock.birds[i] = START + birds + Vector3(0.0, 0.0, 0.1 * i)
	return w


static func _hold(w: SimWorld, bits: int, seconds: float) -> void:
	for _t in roundi(seconds * SimClock.HZ):
		w.step([InputFrame.make(Vector2.ZERO, bits)])


func test_a_flower_bed_takes_her_half_as_long() -> void:
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	for kind: String in ["mutt", "ratonero"]:
		var w := SimWorld.new(3, 1, lay)
		w.set_dog(0, kind)
		var b := w.business
		var at := -1
		for k in b.spots.size():
			if b.spots[k].kind.business & DogBusiness.Act.DIG != 0:
				at = k
				break
		var p := b.spots[at].center
		for _t in roundi(DogBusiness.DIG_TIME / 1.8 * SimClock.HZ):
			b.step(0, p, 0.0, InputFrame.make(Vector2.ZERO, DIG), SimClock.DT)
		check_eq(b.digs, 1 if kind == "ratonero" else 0, "%s in 0.72 s" % kind)


func test_dirt_stops_whoever_is_behind_her() -> void:
	var w := _world("ratonero")
	_hold(w, DIG, 0.75)
	check_eq(w.dogs[0].throws, 1, "it flew")
	check(w.autopilots[0].is_dusted(), "they wipe their phone")
	check_eq(w.autopilots[0].bumps, 0, "which is not a bump")
	var from := w.humans[0].position
	_hold(w, 0, 1.0)
	check_near(w.humans[0].position.distance_to(from), 0.0, 0.02, "and stand there")
	_hold(w, 0, 2.0)
	check(not w.autopilots[0].is_dusted(), "not for long")
	check(w.humans[0].position.x > from.x + 0.5, "and walk on")


func test_not_whoever_is_in_front() -> void:
	var w := _world("ratonero", -BEHIND)
	_hold(w, DIG, 0.75)
	check_eq(w.dogs[0].throws, 1, "it flew")
	check(not w.autopilots[0].is_dusted(), "the other way")


func test_millie_in_the_open_only_stands_there() -> void:
	var w := _world("mutt")
	_hold(w, DIG, 3.0)
	check_eq(w.dogs[0].throws, 0, "no dirt")
	check(not w.autopilots[0].is_dusted(), "nobody in it")


func test_pigeons_behind_her_leave_and_she_gets_the_trick() -> void:
	var far := Vector3(-2.4, 0.0, 0.0)
	var w := _world("ratonero", Vector3(0.0, 0.0, 2.5), far)
	_hold(w, DIG, 0.6)
	check_eq(w.flock.bursts, 0, "standing there does not send them up")
	_hold(w, DIG, 0.15)
	check_eq(w.flock.bursts, 1, "the dirt does")
	check_eq(w.flock.burst_by, 0, "and it was her")


func test_let_go_or_dragged_and_the_hole_is_not_dug() -> void:
	var w := _world("ratonero")
	for _k in 4:
		_hold(w, DIG, 0.5)
		_hold(w, 0, 0.05)
	check_eq(w.dogs[0].throws, 0, "half a hole four times is none")
	Digging.step(w, 0, InputFrame.make(Vector2.ZERO, DIG), 2.0, 1.0)
	check_eq(w.dogs[0].throws, 0, "nor while she is dragged")


func test_an_open_hole_is_no_errand() -> void:
	var w := _world("ratonero")
	_hold(w, DIG, 2.0)
	check(w.dogs[0].throws >= 2, "she digs on")
	check_eq(w.business.digs, 0, "the job is in a flower bed")


func test_the_hash_has_the_hole_in_it() -> void:
	var a := _world("ratonero")
	var b := _world("ratonero")
	b.dogs[0].dug = 0.2
	check(a.state_hash() != b.state_hash(), "how far along it is")
