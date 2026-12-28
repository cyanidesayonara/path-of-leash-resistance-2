extends TestCase
## El Drac, the mosaic salamander of Park Güell (docs/specs/bosses.md).

const TIER := "bouts"
const BOUT := "res://data/bosses/el_drac.json"
const LONGEST := 130 * SimClock.HZ


func test_a_dog_who_does_nothing_loses() -> void:
	var w := _bout("mutt")
	while w.mission.state == MissionSim.State.PLAYING and w.tick < LONGEST:
		w.step([InputFrame.make(Vector2.ZERO)])
	check_eq(w.mission.state, MissionSim.State.FAILED, "the phone breaks")


## The lane stops at the first column, and what stops close comes back.
func test_a_column_in_the_way_gives_him_his_water_back() -> void:
	for near: bool in [true, false]:
		var w := _bout("mutt")
		var g := _still(w)
		var c := _column(w, "hall_3_0") if near else Vector3.INF
		var from := c + Vector3(0.0, 0.0, 4.0) if near else Vector3(60.0, g.pos.y, 104.5)
		_put(g, from, -PI * 0.5 if near else 0.0)
		g._measure(w)
		check_eq(g.covered, near, "a column is in the way: %s" % near)
		if near:
			check(g.reach < 4.0, "the water stops at it (%.2f m)" % g.reach)
		g._go(DracSim.State.SPRAY, 0.0)
		g.step(w, SimClock.DT)
		var then := DracSim.State.WET if near else DracSim.State.REST
		check_eq(g.state, then, "and in his face: %s" % near)
		check_eq(g.splashes, int(near), "counted")
		if near:
			w.dogs[0].position = g.nose()
			g.step(w, SimClock.DT)
			check_eq(g.wear, 1, "a boop then wears him")


func test_the_water_is_only_your_humans_business_on_a_tight_leash() -> void:
	for tight: bool in [false, true]:
		var w := _bout("mutt")
		var g := _still(w)
		_put(g, Vector3(60.0, g.pos.y, 104.5), 0.0)
		g._measure(w)
		w.dogs[0].position = g.pos + g.facing * 3.0
		w.humans[0].position = g.pos + g.facing * 3.0 + Vector3(0.0, 0.0, -3.0)
		w.ropes[0].stretch = 1.0 if tight else 0.6
		g._go(DracSim.State.SPRAY, DracSim.SPRAY_TIME)
		var from := w.dogs[0].position.x
		for _i in 20:
			g.step(w, SimClock.DT)
			w.ropes[0].stretch = 1.0 if tight else 0.6
		check(w.dogs[0].position.x - from > 0.5, "she is washed along")
		check_eq(g.hits[0], int(tight), "tight %s" % tight)


func test_a_statue_across_the_way_trips_them_unless_he_is_booped() -> void:
	for boop: bool in [false, true]:
		var w := _bout("mutt")
		var g := _still(w)
		_put(g, Vector3(70.0, g.pos.y, 104.5), 0.0)
		g._go(DracSim.State.LIE, DracSim.LIE_TIME)
		var across := g.spine[DracSim.LIE_JOINT]
		if boop:
			w.dogs[0].position = g.nose() + g.facing * 0.5
		else:
			w.humans[0].position = across + Vector3(0.0, 0.0, 0.5)
		g.step(w, SimClock.DT)
		check_eq(g.trips, int(not boop), "booped %s" % boop)
		check_eq(g.hits[0], int(not boop), "it costs a fall")
		check_eq(g.wear, int(boop), "or wears him")


## He goes where she has been, and past your human as if nobody was there.
func test_he_follows_her_prints_into_a_knot() -> void:
	var w := _bout("mutt", 1, 2)
	var g := _still(w)
	var c := _column(w, "hall_4_0")
	_put(g, c + Vector3(4.0, 0.0, 2.0), PI)
	g.scent = PackedVector3Array()
	for k in 60:
		var a := k * 0.25
		g.scent.append(c + Vector3(cos(a), 0.0, sin(a)) * 1.0)
	w.dogs[0].position = c + Vector3(-9.0, 0.0, 3.0)
	w.humans[0].position = c + Vector3(-9.0, 0.0, 2.0)
	g._go(DracSim.State.CHASE, DracSim.CHASE_TIME)
	var worn := g.wear
	while g.state == DracSim.State.CHASE:
		g.step(w, SimClock.DT)
	check_eq(g.state, DracSim.State.KNOT, "round and round it")
	check(absf(g.body.wound(c)) >= DracSim.KNOT, "with all of him")
	check_eq(g.wear, worn + 1, "and it counts")


func test_a_dog_who_stands_there_is_caught() -> void:
	var w := _bout("mutt", 1, 2)
	var g := _still(w)
	_put(g, Vector3(66.0, g.pos.y, 104.5), 0.0)
	w.dogs[0].position = Vector3(71.0, g.pos.y, 104.5)
	g.scent = PackedVector3Array()
	for k in 20:
		g.scent.append(Vector3(66.0 + k * 0.25, g.pos.y, 104.5))
	g._go(DracSim.State.CHASE, DracSim.CHASE_TIME)
	for _i in 4 * SimClock.HZ:
		if g.state == DracSim.State.CHASE:
			g.step(w, SimClock.DT)
	check_eq(g.hits[0], 1, "his nose gets there, and your human pays")


## Wherever the second part ends, he has to be able to get to his column.
func test_he_gets_up_his_column_from_anywhere() -> void:
	var w := _bout("mutt", 1, 3)
	var g := _still(w)
	var y := DracSim.YARD
	for x in range(int(y.position.x) + 1, int(y.end.x), 3):
		for z in range(int(y.position.y) + 1, int(y.end.y), 3):
			var at := g.column() + Vector3(x, 0.0, z)
			for turn: float in [0.0, PI * 0.5, PI, -PI * 0.5]:
				_put(g, at, turn)
				g._go(DracSim.State.HOME, 0.0)
				var n := 0
				while g.state != DracSim.State.HUG and n < 20 * SimClock.HZ:
					g.step(w, SimClock.DT)
					n += 1
				check_eq(g.state, DracSim.State.HUG, "up from %d, %d facing %.1f" % [x, z, turn])


func test_the_leash_round_his_column_brings_him_down() -> void:
	var w := _bout("mutt", 1, 3)
	var g := _drac(w)
	var bot := DracBot.new(w)
	var high := 0.0
	while not g.settled() and w.tick < LONGEST:
		w.step([bot.next()])
		high = maxf(high, g.spine[0].y - g.column().y)
	check(g.settled(), "settled")
	check(high > 1.5, "he was up there (%.1f m)" % high)
	check(g.tied, "and it was the leash")
	for _t in 6 * SimClock.HZ:
		w.step([bot.next()])
	check(g.bronze, "a fountain again")
	check(g.pos.distance_to(g._home) < 1.2, "where he always is (%s)" % g.pos)


func test_a_bout_replays_to_the_same_end() -> void:
	var a := _bout("mutt")
	var bot := DracBot.new(a)
	var said: Array[InputFrame] = []
	while a.mission.state == MissionSim.State.PLAYING and a.tick < LONGEST:
		said.append(bot.next())
		a.step([said[-1]])
	var b := _bout("mutt")
	for f in said:
		b.step([f])
	check_eq(b.state_hash(), a.state_hash(), "tick for tick")


func test_a_lost_fight_goes_on_from_its_part() -> void:
	var w := _bout("mutt", 1, 2)
	check_eq(w.boss.part(), 2, "part two")
	var bot := DracBot.new(w)
	var first := DracSim.State.WAKE
	while w.mission.state == MissionSim.State.PLAYING and w.tick < LONGEST:
		w.step([bot.next()])
		if first == DracSim.State.WAKE and w.boss.warning() > 0.0:
			first = _drac(w).state
	check_eq(first, DracSim.State.SCENT, "straight to the chase")
	check_eq(w.mission.stars(), 3, "and home")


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
			if not h.position.is_finite():
				check(false, "a human at %s, tick %d" % [h.position, t])
				return
	check(w.boss.pos.is_finite(), "nobody left the world")


func test_every_state_has_something_to_say() -> void:
	var g := _drac(_bout("mutt"))
	for s: DracSim.State in DracSim.State.values():
		g.state = s
		var quiet := s in [DracSim.State.PROWL, DracSim.State.REST, DracSim.State.DOWN]
		check_eq(BossBanner.drac_hint(g) == "", quiet, "state %d" % s)


## Him, with a pair who leave him to it.
func _still(w: SimWorld) -> DracSim:
	var g := _drac(w)
	w.autopilots[0].enabled = false
	w.humans[0].start(Vector3(90.0, g.pos.y, 106.0), [] as Array[Vector3])
	w.dogs[0].position = Vector3(91.0, g.pos.y, 106.0)
	return g


## Laid out straight, at `at` and looking along `yaw`.
func _put(g: DracSim, at: Vector3, yaw: float) -> void:
	g.pos = Vector3(at.x, g.column().y, at.z)
	g._look(yaw)
	g.body = LongBody.new(DracSim.JOINTS, DracSim.GAP, g.pos, -g.facing)
	g.slid = 0.0
	g._follow()


func _column(w: SimWorld, id: String) -> Vector3:
	for s in w.solids:
		if s.id == id:
			return Vector3(s.center.x, w.boss.pos.y, s.center.z)
	check(false, "there is a %s" % id)
	return Vector3.ZERO


func _drac(w: SimWorld) -> DracSim:
	return w.boss


func _bout(kind: String, players := 1, part := 1) -> SimWorld:
	var r := DataReader.new()
	var got := MissionFiles.load_mission(BOUT, r)
	check(r.errors.is_empty(), "the bout loads: %s" % str(r.errors))
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(1, players, lay)
	w.start_mission(m, part)
	w.set_dog(0, kind)
	return w
