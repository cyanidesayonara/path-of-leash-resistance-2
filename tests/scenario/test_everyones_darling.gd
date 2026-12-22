extends TestCase
## Lola's admirers (docs/specs/dog-traits.md): she stands still, people come
## over, and while they coo nobody gets past them.

const PLAZA := "res://data/layouts/gracia_loop.json"
const START := Vector3(62.0, 0.15, 279.0)


## Two passersby 3 m off, the rest far away.
func _world(kind: String) -> SimWorld:
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	var w := SimWorld.new(3, 1, lay)
	w.set_dog(0, kind)
	w.autopilots[0].enabled = false
	w.dogs[0].position = START
	w.humans[0].start(START - Vector3(1.6, 0.0, 0.0), [])
	w.reset_leash(0)
	var n := 0
	for i in w.crowd.size():
		if w.crowd.is_walker[i] == 1:
			continue
		w.crowd.pos[i] = START + (Vector3(3.0, 0.0, 0.8 * n) if n < 2 else Vector3(0, 0, 90))
		n += 1
	return w


static func _stand(w: SimWorld, seconds: float) -> void:
	for _t in roundi(seconds * SimClock.HZ):
		w.step([InputFrame.make(Vector2.ZERO)])


static func _cooing(w: SimWorld) -> int:
	return w.crowd.minds.mind.count(CrowdMinds.Mind.COOING)


func test_they_come_coo_and_go() -> void:
	var w := _world("bichon")
	_stand(w, 3.0)
	check_eq(_cooing(w), 2, "both of them")
	for i in w.crowd.size():
		if not w.crowd.minds.own(i):
			var gap := w.crowd.pos[i].distance_to(w.dogs[0].position)
			check(gap < CrowdMinds.LOST and gap > 0.8, "round her (%.2f m)" % gap)
	_stand(w, CrowdMinds.COOS_FOR + 1.0)
	check_eq(_cooing(w), 0, "that will do")
	_stand(w, 4.0)
	check_eq(_cooing(w), 0, "for a while")
	var millie := _world("mutt")
	_stand(millie, 3.0)
	check_eq(_cooing(millie), 0, "nobody crosses the plaza for Millie")


func test_trotting_past_calls_nobody_and_leaving_ends_it() -> void:
	var w := _world("bichon")
	w.dogs[0].velocity = Vector3(3.0, 0.0, 0.0)
	w.crowd.minds.step(w, SimClock.DT)
	check_eq(w.crowd.minds.mind.count(CrowdMinds.Mind.COMING), 0, "she has to stand")
	_stand(w, 3.0)
	w.dogs[0].position += Vector3(0.0, 0.0, -4.0)
	w.crowd.minds.step(w, SimClock.DT)
	check_eq(_cooing(w), 0, "gone, and so are they")


func test_your_human_has_to_go_round() -> void:
	var w := _world("bichon")
	_stand(w, 3.0)
	var h := w.humans[0]
	var i := w.crowd.minds.mind.find(CrowdMinds.Mind.COOING)
	var them := w.crowd.pos[i]
	h.start(them - Vector3(1.0, 0.0, 0.0), [them + Vector3(6.0, 0.0, 0.0)])
	var alone := HumanSim.WALK_SPEED * 2.0
	var from := h.position
	for _t in 2 * SimClock.HZ:
		h.step(SimClock.DT, w.solid_grid)
		w.crowd.minds._squeeze(w, h, SimClock.DT)
		check(h.position.distance_to(w.crowd.pos[i]) > 0.5, "never through")
	var got := h.position.x - from.x
	check(got > 1.0 and got < alone - 0.05, "past them, slower (%.2f of %.2f m)" % [got, alone])


func test_a_scooter_waits() -> void:
	var w := _world("bichon")
	_stand(w, 3.0)
	var hz := w.hazards
	var at := w.crowd.pos[w.crowd.minds.mind.find(CrowdMinds.Mind.COOING)]
	hz.pause[0] = 0.0
	hz.pos[0] = at + Vector3(6.0, 0.0, 0.0)
	hz.facing[0] = Vector3.LEFT
	hz.routes[0] = [hz.pos[0], at - Vector3(20.0, 0.0, 0.0)] as Array[Vector3]
	hz.seg[0] = 0
	var hits := hz.hits
	_stand(w, 3.0)
	check_eq(hz.held[0], 1, "it brakes")
	check(hz.pos[0].x > at.x + 1.5, "well short")
	check_eq(hz.hits, hits, "nobody hurt")
	for i in w.crowd.size():
		w.crowd.minds.mind[i] = CrowdMinds.Mind.OWN
		w.crowd.minds.sated[i] = 20.0
	w.dogs[0].position = Vector3(hz.pos[0].x - 2.0, 0.15, hz.pos[0].z)
	w.dogs[0].velocity = Vector3.ZERO
	hz.step(w.dogs, w.humans, SimClock.DT, w.crowd)
	check_eq(hz.held[0], 1, "nor does it start up into her")


func test_a_bark_clears_them() -> void:
	var w := _world("bichon")
	_stand(w, 3.0)
	w.crowd.minds.startle(w.crowd, w.dogs[0].position, Barking.CROWD)
	check_eq(_cooing(w), 0, "off they jump")
	check_eq(w.crowd.minds.mind.count(CrowdMinds.Mind.STARTLED), 2, "both")


func test_the_hash_has_them_in_it() -> void:
	var w := _world("bichon")
	var before := w.state_hash()
	w.crowd.minds.mind[0] = CrowdMinds.Mind.COOING
	check(w.state_hash() != before, "who is cooing")
