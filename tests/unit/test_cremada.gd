extends TestCase
## The night the Dimoni burns (docs/specs/cremada.md).

const NIGHT := "res://data/missions/badalona_cremada.json"
const D := CremadaSim.Devil


func _night(players := 1) -> SimWorld:
	var got := MissionFiles.load_mission(NIGHT, DataReader.new())
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(1, players, lay)
	check(w.cremada == null, "nothing burns on an ordinary day")
	var folk := w.crowd.size()
	w.start_mission(m)
	check(w.crowd.size() > folk + 20, "they have come to see it (%d)" % (w.crowd.size() - folk))
	return w


## Everybody far from every devil and from the fire.
func _far(w: SimWorld) -> void:
	for d in w.dogs:
		d.position = Vector3(20.0, 0.15, 20.0)
	for h in w.humans:
		h.position = Vector3(21.0, 0.15, 20.0)


func _run(w: SimWorld, seconds: float) -> void:
	for _t in roundi(seconds * SimClock.HZ):
		w.cremada.step(w, SimClock.DT)


## The whole world, leash and all.
func _live(w: SimWorld, seconds: float) -> void:
	for _t in roundi(seconds * SimClock.HZ):
		w.step([InputFrame.make(Vector2.ZERO)] as Array[InputFrame])


## Steps until devil 0 is in `state`; the seconds it took, or -1.
func _until(w: SimWorld, state: CremadaSim.Devil, most := 12.0) -> float:
	for t in roundi(most * SimClock.HZ):
		if w.cremada.state[0] == state:
			return t * SimClock.DT
		w.cremada.step(w, SimClock.DT)
	return -1.0


func test_they_dance_on_their_spot_and_through_no_wall() -> void:
	var w := _night()
	_far(w)
	var c := w.cremada
	check(c.at.size() >= 3, "%d devils" % c.at.size())
	var in_wall := ""
	var farthest := 0.0
	for _k in 120:
		_run(w, 0.25)
		for i in c.at.size():
			farthest = maxf(farthest, CremadaSim._flat(c.at[i], c.home[i]))
			var out := Collide.push_out(w.solid_grid.solids, c.at[i], 0.0, CremadaSim.TALL)
			if out != c.at[i]:
				in_wall = "%d at %s" % [i, c.at[i]]
			check_eq(c.state[i], D.DANCE, "no shower with nobody there")
	check_eq(in_wall, "", "never inside a wall")
	check(farthest < CremadaSim.RING + 0.4, "near their spot (%.2f m)" % farthest)
	check_eq(c.fire, CremadaSim.Fire.WAITS, "the Dimoni waits for them")


func test_the_fork_warns_before_it_showers_a_human_once() -> void:
	var w := _night()
	_far(w)
	var c := w.cremada
	w.humans[0].position = c.at[0] + Vector3(-1.2, 0.0, 0.0)
	check(_until(w, D.RAISE) >= 0.0, "the fork goes up")
	check_eq(c.knocks[0], 0, "a warning does no harm")
	var warned := _until(w, D.SHOWER)
	check(warned > 1.0, "a second to get away (%.2f s)" % warned)
	w.humans[0].position = c.at[0] + Vector3(-1.2, 0.0, 0.0)
	_run(w, CremadaSim.SHOWER_TIME - 0.1)
	check_eq(c.knocks[0], 1, "one crack a shower")
	check_eq(w.autopilots[0].state, HumanAutopilot.State.STUMBLE, "and they drop back")
	_run(w, 1.0)
	check_eq(c.state[0], D.DANCE, "then it rests")
	check(c.rest[0] > 5.0, "a good while (%.1f s)" % c.rest[0])


func test_a_dog_dances_under_the_sparks_unharmed() -> void:
	var w := _night()
	_far(w)
	var c := w.cremada
	w.humans[0].position = c.at[0] + Vector3(-4.0, 0.0, 0.0)
	_until(w, D.SHOWER)
	w.dogs[0].position = c.at[0] + Vector3(1.0, 0.0, 0.0)
	_run(w, CremadaSim.DANCED_TIME * 0.6)
	check_eq(c.dances[0], 0, "running through is no dance")
	_run(w, CremadaSim.DANCED_TIME)
	check_eq(c.dances[0], 1, "a second of it is, once a shower")
	check_eq(c.knocks[0], 0, "nobody is hurt")


func test_a_dog_can_ask_for_a_shower_alone() -> void:
	var w := _night()
	_far(w)
	w.dogs[0].position = w.cremada.at[0] + Vector3(1.4, 0.0, 0.0)
	check(_until(w, D.SHOWER) > 0.0, "with their human nowhere near")
	check_eq(w.cremada.knocks[0], 0, "and the phone safe")


func test_a_taut_leash_sits_a_devil_down() -> void:
	var w := _night()
	_far(w)
	var c := w.cremada
	w.humans[0].position = c.at[0] + Vector3(-4.0, 0.0, 0.0)
	_until(w, D.SHOWER)
	var rope := w.ropes[0]
	rope.reset(c.at[0] + Vector3(-3.0, 0.3, 0.0), c.at[0] + Vector3(3.0, 0.3, 0.0))
	rope.stretch = 1.0
	_run(w, 0.1)
	check_eq(c.state[0], D.SIT, "down they go")
	check_eq(c.tumbles[0], 1, "once")
	_run(w, CremadaSim.SIT_TIME - 0.4)
	check_eq(c.tumbles[0], 1, "and not again where they sit")


func test_he_burns_when_somebody_comes_and_a_dog_sees_it() -> void:
	for sees: bool in [true, false]:
		var w := _night()
		_far(w)
		var c := w.cremada
		w.humans[0].position = c.dimoni + Vector3(-10.0, 0.0, 4.0)
		if sees:
			w.dogs[0].position = c.dimoni + Vector3(-9.0, 0.0, 5.0)
		_run(w, 0.1)
		check_eq(c.fire, CremadaSim.Fire.SHOW, "the drones go up")
		check(c.sky().is_finite(), "something to look up at")
		check_eq(c.burnt(), 0.0, "and he is whole")
		_run(w, CremadaSim.SHOW_TIME)
		check_eq(c.fire, CremadaSim.Fire.BURNS, "lit")
		check(not c.watched, "not seen until he falls in")
		_run(w, CremadaSim.BURN_TIME)
		check_eq(c.fire, CremadaSim.Fire.ASHES, "down to ashes")
		check_eq(c.watched, sees, "a dog has to be there")


func test_the_human_stands_on_the_sand_until_he_has_burned() -> void:
	var w := _night()
	var goals := w.mission.mission.goals
	var last := goals[goals.size() - 1]
	check_eq(last.kind, MissionGoal.Kind.CREMADA, "the burning is the last of it")
	var h := w.humans[0]
	h.position = h.route[last.waits - 1]
	h.next = last.waits
	w.dogs[0].position = h.position + Vector3(1.0, 0.0, 1.0)
	w.ropes[0].reset(w.dogs[0].position + Vector3.UP * 0.4, h.hand())
	_live(w, CremadaSim.SHOW_TIME)
	check_eq(h.next, last.waits + 1, "there, and no further")
	check_eq(w.mission.state, MissionSim.State.PLAYING, "the walk is not over")
	_live(w, CremadaSim.BURN_TIME + 8.0)
	check(w.cremada.watched, "seen to the end")
	check(h.next > last.waits + 1 or h.arrived, "and then on")


func test_the_drones_draw_each_figure_within_its_frame() -> void:
	for f in DroneShow.ORDER:
		var pts := DroneFigures.points(f, DroneShow.DRONES)
		check_eq(pts.size(), DroneShow.DRONES, "every drone has a place")
		var box := Rect2(Vector2.ZERO, Vector2.ZERO)
		for p in pts:
			var at: Vector2 = p["at"]
			box = box.expand(at)
		check(box.position.x > -1.05 and box.end.x < 1.05, "%s: %s" % [f, box])
		check(box.position.y > -0.75 and box.end.y < 0.8, "%s: %s" % [f, box])
		check(box.size.x > 0.8 and box.size.y > 0.8, "%s is large enough: %s" % [f, box])


func test_nobody_who_watches_stands_in_a_solid_or_in_the_fire() -> void:
	var w := _night()
	var lay: Layout = MissionFiles.load_mission(NIGHT, DataReader.new())[1]
	for id in lay.anchors:
		if lay.anchor_kinds[id] != "watch":
			continue
		var at := lay.anchors[id]
		var out := Collide.push_out(w.solid_grid.solids, at, CrowdSim.HUMAN_RADIUS, 1.7)
		check(out.distance_to(at) < 0.01, "%s stands clear" % id)
		var far := CremadaSim._flat(at, w.cremada.dimoni)
		check(far > 6.5, "%s is not too near the fire (%.1f m)" % [id, far])


func test_the_night_is_the_same_twice() -> void:
	var a := _night(2)
	var b := _night(2)
	for _t in 600:
		a.step([InputFrame.make(Vector2(0.4, 1.0)), InputFrame.make(Vector2(0.0, 1.0))])
		b.step([InputFrame.make(Vector2(0.4, 1.0)), InputFrame.make(Vector2(0.0, 1.0))])
	check_eq(a.state_hash(), b.state_hash(), "same steps, same night")
