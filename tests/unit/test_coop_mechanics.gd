extends TestCase
## What two leashes do together (CoopSim, docs/specs/coop.md), played by
## input wherever input can do it: each trick counts when the pairs do it,
## once, and not for what only looks like it.

const PLAZA := "res://data/layouts/placa_del_sol.json"
const STREET := "res://data/layouts/test_street.json"
const VOLTA := "res://data/missions/volta_de_gracia.json"
const LAMP := Vector3(32.0, 0.15, 22.0)  # coord-ok: the plaza's center lamp
const OPEN := Vector3(12.0, 0.15, 21.0)  # coord-ok: open paving, west
const LAP_RADIUS := 1.5  # m
const LAP_SPEED := 1.6  # rad/s


func _world(path := PLAZA) -> SimWorld:
	return SimWorld.new(1, 2, LayoutFiles.load_layout(path, DataReader.new()))


## A mission's world for `players`, started.
func _walk(id: String, players: int) -> SimWorld:
	var r := DataReader.new()
	var got := MissionFiles.load_mission(id, r)
	check_eq(r.errors, [] as Array[String], "%s loads" % id)
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(5, players, lay)
	w.start_mission(m)
	return w


## Pair `i`'s human stands at `human`, their dog at `dog`, leash between.
func _put(w: SimWorld, i: int, dog: Vector3, human: Vector3) -> void:
	w.humans[i].start(human, [])
	w.autopilots[i].enabled = false
	w.dogs[i].position = dog
	w.dogs[i].velocity = Vector3.ZERO
	w.reset_leash(i)


func _hold(w: SimWorld, seconds: float, a := Vector2.ZERO, b := Vector2.ZERO) -> void:
	for _t in roundi(seconds * SimClock.HZ):
		w.step([InputFrame.make(a), InputFrame.make(b)])


## The dogs in `who` run round the lamp for `seconds`, opposite each other.
func _lap(w: SimWorld, seconds: float, who: Array[int]) -> void:
	for t in roundi(seconds * SimClock.HZ):
		var frames: Array[InputFrame] = [InputFrame.new(), InputFrame.new()]
		for i in who:
			var th := t * SimClock.DT * LAP_SPEED + PI * i + 0.7
			var at := LAMP + Vector3(cos(th), 0.0, sin(th)) * LAP_RADIUS
			var d := at - w.dogs[i].position
			frames[i] = InputFrame.make(Vector2(d.x, d.z).normalized())
		w.step(frames)


func _at_the_lamp() -> SimWorld:
	var w := _world()
	_put(w, 0, LAMP + Vector3(1.4, 0.0, 0.0), LAMP + Vector3(3.6, 0.0, 0.0))
	_put(w, 1, LAMP + Vector3(-1.4, 0.0, 0.0), LAMP + Vector3(-3.6, 0.0, 0.0))
	return w


func test_alone_there_is_none_of_it() -> void:
	var w := _walk(VOLTA, 1)
	check(w.coop == null, "no CoopSim with one pair")
	check_eq(w.mission.mission.bonus, 0, "no bonus goals")
	check_eq(w.mission.done.size(), w.mission.mission.goals.size(), "the mission's own goals only")


func test_both_dogs_round_one_lamp_is_a_maypole_once() -> void:
	var w := _at_the_lamp()
	_lap(w, 5.0, [0, 1])
	check_eq(w.coop.maypoles, 1, "both leashes wound round the lamp")
	for i in 2:
		check(w.combos[i].score + w.combos[i].points > 0, "pair %d scores it" % i)
	_hold(w, CoopSim.MAYPOLE_COOLDOWN + 2.0)
	check_eq(w.coop.maypoles, 1, "a coil left on the lamp does not score again")


func test_one_leash_wound_and_one_against_the_lamp_is_no_maypole() -> void:
	var w := _at_the_lamp()
	# pair 1's leash runs straight past the lamp and touches it
	_put(w, 1, LAMP + Vector3(0.1, 0.0, 1.5), LAMP + Vector3(0.1, 0.0, -1.5))
	_lap(w, 5.0, [0])
	check(absf(MissionSim.turns_round(w.ropes[0], LAMP)) > 1.0, "pair 0 is wound")
	check(absf(MissionSim.turns_round(w.ropes[1], LAMP)) < CoopSim.WOUND, "pair 1 is not")
	check_eq(w.coop.maypoles, 0, "no maypole")


func test_crossed_leashes_count_when_both_pull() -> void:
	var w := _world()
	_put(w, 0, OPEN + Vector3(0.0, 0.0, 1.3), OPEN + Vector3(0.0, 0.0, -1.3))
	_put(w, 1, OPEN + Vector3(1.3, 0.0, 0.2), OPEN + Vector3(-1.3, 0.0, 0.2))
	_hold(w, 2.0)
	check(w.cross.pairs_close > 0, "the leashes lie across each other")
	check_eq(w.coop.cross_holds, 0, "slack, they hold nothing")
	_hold(w, 2.0, Vector2(0.0, 1.0), Vector2(1.0, 0.0))
	check_eq(w.coop.cross_holds, 1, "pulled tight they hold, once")


func test_a_passer_bys_leash_is_not_the_other_players() -> void:
	var ropes: Array[RopeSim] = []
	for at: Vector3 in [Vector3.ZERO, Vector3(20.0, 0.0, 0.0), Vector3.ZERO]:
		var rope := RopeSim.new()
		var along := Vector3(1.5, 0.0, 0.0) if ropes.size() < 2 else Vector3(0.0, 0.0, 1.5)
		rope.reset(at - along + Vector3.UP, at + along + Vector3.UP)
		ropes.append(rope)
	var cross := RopeCross.new(ropes.size())
	cross.step(ropes)
	check(cross.held[0] > 0 and cross.held[2] > 0, "player 1's is across a walker's")
	check_eq(cross.pairs_close, 0, "which is not across player 2's")


func test_two_whirls_at_once_count_once() -> void:
	var w := _world()
	w.whirls[0].state = WhirlSim.State.WHIRLING
	w.coop.step(w, SimClock.DT)
	check_eq(w.coop.sync_whirls, 0, "one is not two")
	w.whirls[1].state = WhirlSim.State.WHIRLING
	for _t in 10 * SimClock.HZ:
		w.coop.step(w, SimClock.DT)
	check_eq(w.coop.sync_whirls, 1, "however long they last")
	w.whirls[0].state = WhirlSim.State.IDLE
	w.coop.step(w, SimClock.DT)
	w.whirls[0].state = WhirlSim.State.FLUNG
	w.coop.step(w, SimClock.DT)
	check_eq(w.coop.sync_whirls, 2, "and again when they meet again")


## Pair `saver`'s dog barks a pickpocket off human 0.
func _bark_off(saver: int) -> SimWorld:
	var w := _walk("res://data/missions/gotic_back.json", 2)
	var pick := w.pests.kinds.find(PestSim.Kind.PICKPOCKET)
	check(pick >= 0, "a pickpocket in the Gotic")
	var at := w.pests.pos[pick]
	w.pests.state[pick] = PestSim.State.STALK
	w.pests.target_pair[pick] = 0
	for i in 2:
		var by := at + Vector3(2.0 if i == saver else 12.0, 0.0, 0.0)
		_put(w, i, by, by + Vector3(1.0, 0.0, 0.0))
	w.humans[0].position = at + Vector3(0.0, 0.0, 3.0)
	for i in 2:
		w.dogs[i].woofs += 1 if i == saver else 0
	w.step([InputFrame.new(), InputFrame.new()])
	check_eq(w.pests.saves[saver], 1, "pair %d's bark saves the phone" % saver)
	return w


func test_a_team_save_is_the_other_pairs() -> void:
	check_eq(_bark_off(1).coop.team_saves, 1, "pair 1 saves pair 0's human")
	check_eq(_bark_off(0).coop.team_saves, 0, "saving your own is no team save")


func test_the_extras_are_a_bonus() -> void:
	var w := _walk(VOLTA, 2)
	var ms := w.mission
	var core := ms.mission.core_goals()
	check_eq(ms.mission.goals.size(), core + ms.mission.coop_goals.size(), "listed at the end")
	check(ms.mission.bonus > 0, "la Volta has one")
	for g in core:
		ms.done[g] = 1
	check(ms.all_done(), "the walk is done without them")
	ms.state = MissionSim.State.FINISHED
	check_eq(ms.stars(), 3, "with three stars")
	ms.done.fill(0)
	ms.done[core] = 1
	check_eq(ms.goals_done(), 0, "and one alone is no goal")
	check_eq(ms.stars(), 1, "and no star")
	check(MissionHud.describe(ms).contains(Words.t("BONUS FOR TWO DOGS")), "the list says so")


func test_a_maypole_ticks_its_goal() -> void:
	var w := _walk(VOLTA, 2)
	w.coop.maypoles = 1
	w.mission.step(w)
	check_eq(w.mission.done[w.mission.mission.core_goals()], 1, "ticked")


func test_each_walk_starts_from_nothing() -> void:
	var w := _walk(VOLTA, 2)
	var fresh := w.state_hash()
	w.coop.maypoles = 1
	check(w.state_hash() != fresh, "what they did is in the state hash")
	w.start_mission(w.mission.mission)
	check_eq(w.coop.tally(""), 0, "the next walk counts again")


func test_a_human_scolds_only_their_own_dog() -> void:
	var w := _world(STREET)
	var bed: Solid = w.solids.filter(func(s: Solid) -> bool: return s.id == "bed_plaza")[0]
	var by := Vector3(bed.center.x - 0.8, bed.center.y, bed.center.z)
	_put(w, 1, by, by + Vector3(-2.7, 0.0, 0.0))
	# as near the bed as the digger, doing nothing
	_put(w, 0, by + Vector3(-0.4, 0.0, 1.2), by + Vector3(-2.7, 0.0, 1.2))
	w.business.dig_rate[1] = 20.0  # done before the leash drags her off it
	var dig := InputFrame.make(Vector2.ZERO, InputFrame.Act.DIG)
	for _t in roundi((DogBusiness.DIG_TIME + 1.0) * SimClock.HZ):
		w.step([InputFrame.new(), dig])
	check(w.business.digs > 0, "pair 1's dog dug")
	check(w.autopilots[1].mood.scolds > 0, "and was told off")
	check_eq(w.autopilots[0].mood.scolds, 0, "pair 0's dog did nothing")
	check_eq(w.autopilots[0].mood.beat, HumanMoodSim.Beat.NONE, "and hears nothing")
