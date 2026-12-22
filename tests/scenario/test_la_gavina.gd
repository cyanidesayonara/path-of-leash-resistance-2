extends TestCase
## La Gavina, the first boss, in grey box (docs/specs/bosses.md): a dog who
## reads her wins, one who does not loses, and no walk without her changes.

const TIER := "bouts"
const BOUT := "res://data/bosses/la_gavina.json"
const PLANT: int = InputFrame.Act.PLANT
const LONGEST := 150 * SimClock.HZ


func test_a_dog_who_reads_her_wins() -> void:
	for kind: String in [
		"mutt", "bulldog", "chihuahua", "galgo", "gos", "podenco", "ratonero", "corgi", "bichon"
	]:
		var w := _bout(kind)
		var bot := GullBot.new(w)
		while w.mission.state == MissionSim.State.PLAYING and w.tick < LONGEST:
			w.step([bot.next()])
		check_eq(w.mission.state, MissionSim.State.FINISHED, "%s gets them home" % kind)
		check_eq(w.mission.stars(), 3, "%s does all three parts" % kind)
		check_eq(_gull(w).state, GullSim.State.SETTLED, "she is settled")
		check(_gull(w).trips >= 2, "tripped by the leash (%d)" % _gull(w).trips)
		check(_gull(w).lifts >= 2, "and out-pulled (%d)" % _gull(w).lifts)


func test_a_dog_who_does_nothing_loses() -> void:
	var w := _bout("mutt")
	while w.mission.state == MissionSim.State.PLAYING and w.tick < LONGEST:
		w.step([InputFrame.make(Vector2.ZERO)])
	check_eq(w.mission.state, MissionSim.State.FAILED, "the phone breaks")
	check_eq(_gull(w).wear, 0, "and she is as fresh as ever")


## Nobody holds on: she carries them out over the water.
func test_a_lift_nobody_plants_under_ends_in_the_sea() -> void:
	var w := _bout("mutt")
	_until(w, GullSim.State.CIRCLE)
	_gull(w).wear = 3
	_until(w, GullSim.State.LIFT)
	check(_gull(w).holds(0), "she has them")
	# clear of the net, which would hold for her
	w.humans[0].position = _gull(w)._home + Vector3.BACK * 3.0
	w.dogs[0].position = _gull(w)._home
	w.reset_leash(0)
	var high := 0.0
	var ticks := 0
	while _gull(w).state == GullSim.State.LIFT and ticks < LONGEST:
		w.step([InputFrame.make(Vector2.ZERO)])
		high = maxf(high, w.humans[0].position.y)
		ticks += 1
	check(high > 1.0, "off their feet (%.2f m)" % high)
	check_eq(_gull(w).lifts, 0, "she wins this one")
	check_eq(_gull(w).hits[0], 1, "one wet phone")
	check(w.humans[0].position.y < 0.2, "and they stand on the ground again")


func test_mochi_gives_her_no_ground() -> void:
	var went: Array[float] = []
	for kind: String in ["mutt", "bulldog"]:
		var w := _bout(kind)
		_until(w, GullSim.State.CIRCLE)
		_gull(w).wear = 3
		_until(w, GullSim.State.LIFT)
		var from := w.dogs[0].position
		while _gull(w).state == GullSim.State.LIFT:
			w.step([InputFrame.make(Vector2.ZERO, PLANT)])
		check_eq(_gull(w).lifts, 1, "%s wins it" % kind)
		went.append(w.dogs[0].position.distance_to(from))
	check(went[1] < 1e-6, "Mochi does not move (%.3f m)" % went[1])
	check(went[0] > 0.1, "Millie skids (%.2f m)" % went[0])


func test_the_leash_is_free_of_her_leg_afterwards() -> void:
	var w := _bout("mutt")
	var bot := GullBot.new(w)
	while _gull(w).state != GullSim.State.SETTLED and w.tick < LONGEST:
		w.step([bot.next()])
	for _t in SimClock.HZ:
		w.step([bot.next()])
	check_eq(w.ropes[0].contacts, 0, "nothing holds the leash")


func test_a_bout_replays_to_the_same_end() -> void:
	var a := _bout("mutt")
	var bot := GullBot.new(a)
	var said: Array[InputFrame] = []
	while a.mission.state == MissionSim.State.PLAYING and a.tick < LONGEST:
		said.append(bot.next())
		a.step([said[-1]])
	var b := _bout("mutt")
	for f in said:
		b.step([f])
	check_eq(b.state_hash(), a.state_hash(), "tick for tick")


func test_two_pairs_and_wild_input_hold_together() -> void:
	var w := _bout("mutt", 2)
	var r := SimRng.for_system(5, "test-input")
	var inputs: Array[InputFrame] = []
	for t in 60 * SimClock.HZ:
		if t % 40 == 0:
			inputs = []
			for _p in 2:
				var m := Vector2(r.range_float(-1, 1), r.range_float(-1, 1))
				inputs.append(InputFrame.make(m, r.range_int(0, 3)))
		w.step(inputs)
		for h in w.humans:
			if not h.position.is_finite() or h.position.y > 3.0:
				check(false, "a human at %s, tick %d" % [h.position, t])
				return
	check(_gull(w).pos.is_finite(), "nobody left the world")


func test_every_state_has_something_to_say() -> void:
	var g := _gull(_bout("mutt"))
	for s: GullSim.State in GullSim.State.values():
		g.state = s
		var quiet := s == GullSim.State.CIRCLE or s == GullSim.State.LAND
		check_eq(BossBanner.gull_hint(g) == "", quiet, "state %d" % s)


func test_a_walk_without_her_has_no_gull() -> void:
	var got := MissionFiles.load_mission(
		"res://data/missions/barceloneta_walk.json", DataReader.new()
	)
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(1, 1, lay)
	w.start_mission(m)
	check(w.boss == null, "an ordinary beach")


func _gull(w: SimWorld) -> GullSim:
	return w.boss


func _until(w: SimWorld, s: GullSim.State) -> void:
	var ticks := 0
	while _gull(w).state != s and ticks < LONGEST:
		w.step([InputFrame.make(Vector2.ZERO)])
		ticks += 1


func _bout(kind: String, players := 1) -> SimWorld:
	var r := DataReader.new()
	var got := MissionFiles.load_mission(BOUT, r)
	check(r.errors.is_empty(), "the bout loads: %s" % str(r.errors))
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(1, players, lay)
	w.set_dog(0, kind)
	w.start_mission(m)
	return w
