extends TestCase
## Pep's bark (docs/specs/dog-traits.md): Mark pressed where there is nothing
## to mark. The crowd jumps back, birds leave and the human looks up.

const PLAZA := "res://data/layouts/gracia_loop.json"
const START := Vector3(62.0, 0.15, 279.0)
const MARK := InputFrame.Act.MARK


func _world(kind: String) -> SimWorld:
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	var w := SimWorld.new(3, 1, lay)
	w.set_dog(0, kind)
	w.autopilots[0].enabled = false
	w.dogs[0].position = START
	var at := START - Vector3(1.6, 0.0, 0.0)
	w.humans[0].start(at, [at + Vector3(30.0, 0.0, 0.0)])
	w.reset_leash(0)
	return w


static func _hold(w: SimWorld, bits: int, seconds: float) -> void:
	for _t in roundi(seconds * SimClock.HZ):
		w.step([InputFrame.make(Vector2.ZERO, bits)])


func test_one_press_is_one_bark() -> void:
	var w := _world("corgi")
	_hold(w, MARK, 2.0)
	check_eq(w.dogs[0].woofs, 1, "held is still one")
	_hold(w, 0, 0.1)
	_hold(w, MARK, 0.1)
	check_eq(w.dogs[0].woofs, 2, "pressed again")
	var millie := _world("mutt")
	_hold(millie, MARK, 1.0)
	check_eq(millie.dogs[0].woofs, 0, "Millie has nothing to say")


func test_at_a_lamppost_it_is_a_mark() -> void:
	var w := _world("corgi")
	var b := w.business
	for s in b.spots:
		if s.kind.id == "lamppost":
			w.dogs[0].position = Vector3(s.center.x + s.radius() + 0.35, 0.15, s.center.z)
			break
	Barking.step(w, 0, InputFrame.make(Vector2.ZERO, MARK), SimClock.DT)
	check_eq(w.dogs[0].woofs, 0, "he marks it")
	b.bladder[0] = 0.0
	w.dogs[0].mouthing = false
	Barking.step(w, 0, InputFrame.make(Vector2.ZERO, MARK), SimClock.DT)
	check_eq(w.dogs[0].woofs, 1, "with nothing left, he tells it so")


func test_people_jump_back_and_go_on() -> void:
	var w := _world("corgi")
	var c := w.crowd
	var near := c.is_walker.find(0)
	c.pos[near] = START + Vector3(0.0, 0.0, 2.0)
	_hold(w, MARK, 0.5)
	check(c.pos[near].distance_to(START) > 2.9, "back (%.1f m)" % c.pos[near].distance_to(START))
	check(c.facing[near].z < -0.9, "with an eye on him")
	_hold(w, 0, 0.5)
	check(c.minds.own(near), "and on with their day")


func test_pigeons_leave() -> void:
	var w := _world("corgi")
	for i in w.flock.birds.size():
		w.flock.birds[i] = START + Vector3(4.5, 0.0, 0.1 * i)
	_hold(w, MARK, 0.1)
	check_eq(w.flock.bursts, 1, "from 4.5 m")
	check_eq(w.flock.burst_by, 0, "his trick")


func test_the_human_looks_up_once() -> void:
	var w := _world("corgi")
	var ap := w.autopilots[0]
	ap.trigger_event(HumanAutopilot.State.TURN, w.humans[0], w.rope_obstacles)
	_hold(w, MARK, 0.1)
	check(ap.is_looking() and not ap.is_telegraphing(), "the text can wait")
	_hold(w, 0, HumanAutopilot.LOOK_TIME)
	check(not ap.is_looking(), "not for long")
	_hold(w, MARK, 0.1)
	check_eq(w.dogs[0].woofs, 2, "he barks again")
	check(not ap.is_looking(), "they have heard it")


func test_looking_they_miss_the_lamppost() -> void:
	var bumps: Array[int] = []
	for bits: int in [0, MARK]:
		var w := _world("corgi")
		w.rope_obstacles.add_post(w.humans[0].position + Vector3(2.4, 0.0, 0.05), 0.08, 4.0)
		_hold(w, bits, 0.1)
		var near := INF
		for _t in 3 * SimClock.HZ:
			w.step([InputFrame.make(Vector2.ZERO)])
			var at := Vector2(w.humans[0].position.x, w.humans[0].position.z)
			near = minf(near, at.distance_to(Vector2(START.x + 0.8, START.z + 0.05)))
		bumps.append(1 if near < HumanSim.RADIUS + 0.08 else 0)
	check_eq(bumps, [1, 0] as Array[int], "into it, and round it")
