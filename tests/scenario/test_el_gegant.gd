extends TestCase
## El Gegant, the second boss, in grey box (docs/specs/bosses.md).

const TIER := "bouts"
const BOUT := "res://data/bosses/el_gegant.json"
const LONGEST := 130 * SimClock.HZ


func test_every_dog_with_a_body_of_its_own_can_win() -> void:
	for kind: String in [
		"mutt", "bulldog", "chihuahua", "galgo", "gos", "podenco", "ratonero", "corgi", "bichon"
	]:
		var w := _bout(kind)
		var bot := GegantBossBot.new(w)
		while w.mission.state == MissionSim.State.PLAYING and w.tick < LONGEST:
			w.step([bot.next()])
		var g := _giant(w)
		check_eq(w.mission.state, MissionSim.State.FINISHED, "%s gets them home" % kind)
		check_eq(w.mission.stars(), 3, "%s does all three parts" % kind)
		check(g.trips >= 1, "tripped by the leash (%d)" % g.trips)
		check(g.dances >= 2, "and out-danced (%d)" % g.dances)


func test_a_dog_who_does_nothing_loses() -> void:
	var w := _bout("mutt")
	while w.mission.state == MissionSim.State.PLAYING and w.tick < LONGEST:
		w.step([InputFrame.make(Vector2.ZERO)])
	check_eq(w.mission.state, MissionSim.State.FAILED, "the phone breaks")


func test_he_has_left_the_parade() -> void:
	check(_bout("mutt").gegant == null, "one giant in the plaza, not two")


func test_a_lamppost_stops_a_charge() -> void:
	var w := _bout("mutt")
	var g := _giant(w)
	var lamp: Solid
	for s in w.solids:
		if s.id == "vila_lamp_c":
			lamp = s
	g.pos = Vector3(lamp.center.x, g.pos.y, lamp.center.z + 3.0)
	g.facing = Vector3.FORWARD
	g.mark = g.pos + Vector3.FORWARD * 7.0
	g.state = GegantBossSim.State.AIM
	g.timer = 0.0
	for _t in SimClock.HZ:
		w.step([InputFrame.make(Vector2.ZERO)])
	check_eq(g.bonks, 1, "he runs into it")
	check_eq(g.wear, 1, "and it counts")


## Nobody keeps up: the leash winds them in.
func test_a_dance_nobody_runs_costs_the_phone() -> void:
	var w := _bout("mutt")
	var g := _dance(w)
	while g.state == GegantBossSim.State.DANCE and w.tick < LONGEST:
		w.step([InputFrame.make(Vector2.ZERO)])
	check_eq(g.dances, 0, "he wins this one")
	check_eq(g.hits[0], 1, "one crack")


func test_the_leash_is_free_of_him_afterwards() -> void:
	var w := _bout("mutt")
	var g := _dance(w)
	var bot := GegantBossBot.new(w)
	while g.state == GegantBossSim.State.DANCE and w.tick < LONGEST:
		w.step([bot.next()])
	check_eq(g.dances, 1, "danced off his feet")
	for _t in SimClock.HZ:
		w.step([bot.next()])
	check_eq(w.ropes[0].contacts, 0, "nothing holds the leash")


func test_a_bout_replays_to_the_same_end() -> void:
	var a := _bout("mutt")
	var bot := GegantBossBot.new(a)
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
	var bot := GegantBossBot.new(w)
	var danced_first := false
	while w.mission.state == MissionSim.State.PLAYING and w.tick < LONGEST:
		w.step([bot.next()])
		danced_first = danced_first or (w.boss.wear == 3 and w.boss.holds(0))
	check(danced_first, "straight to the dance")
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
	var g := _giant(_bout("mutt"))
	for s: GegantBossSim.State in GegantBossSim.State.values():
		g.state = s
		var quiet := s == GegantBossSim.State.STALK or s == GegantBossSim.State.REST
		check_eq(BossBanner.gegant_hint(g) == "", quiet, "state %d" % s)


## Into the first dance, on a fresh phone.
func _dance(w: SimWorld) -> GegantBossSim:
	var g := _giant(w)
	g.wear = g.parts()[0]
	while g.state != GegantBossSim.State.DANCE and w.tick < LONGEST:
		w.step([InputFrame.make(Vector2.ZERO)])
	g.hits[0] = 0
	return g


func _giant(w: SimWorld) -> GegantBossSim:
	return w.boss


func _bout(kind: String, players := 1, part := 1) -> SimWorld:
	var r := DataReader.new()
	var got := MissionFiles.load_mission(BOUT, r)
	check(r.errors.is_empty(), "the bout loads: %s" % str(r.errors))
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(1, players, lay)
	w.set_dog(0, kind)
	w.start_mission(m, part)
	return w
