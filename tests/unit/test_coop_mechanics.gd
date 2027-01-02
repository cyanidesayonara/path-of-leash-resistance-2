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


## A pickpocket after human 0, and the two leashes drawn across them in turn.
func _thief() -> SimWorld:
	var w := _walk("res://data/missions/gotic_back.json", 2)
	var pick := w.pests.kinds.find(PestSim.Kind.PICKPOCKET)
	var at := w.pests.pos[pick]
	w.pests.state[pick] = PestSim.State.STALK
	w.pests.target_pair[pick] = 0
	for i in 2:
		_put(w, i, at + Vector3(20.0 + i, 0.0, 0.0), at + Vector3(21.0 + i, 0.0, 0.0))
	w.humans[0].position = at + Vector3(0.0, 0.0, 3.0)
	return w


## Pair `i`'s leash lies taut across the pickpocket for one step of the rules.
func _across(w: SimWorld, i: int, dt := SimClock.DT) -> void:
	var at := w.pests.pos[w.pests.kinds.find(PestSim.Kind.PICKPOCKET)]
	var rope := w.ropes[i]
	rope.reset(at + Vector3(-3.0, 0.4, 0.0), at + Vector3(3.0, 0.7, 0.0))
	rope.stretch = 1.0
	w.pests.step(w, dt)
	w.coop.step(w, dt)
	rope.reset(at + Vector3(20.0, 0.4, 0.0), at + Vector3(21.0, 0.7, 0.0))


func test_a_pickpocket_between_two_leashes_is_tied_up() -> void:
	var w := _thief()
	var pick := w.pests.kinds.find(PestSim.Kind.PICKPOCKET)
	_across(w, 0)
	check_eq(w.pests.state[pick], PestSim.State.TRIPPED, "one leash trips them")
	_across(w, 0)
	check_eq(w.coop.catches, 0, "the same leash again is no catch")
	check_eq(w.pests.state[pick], PestSim.State.TRIPPED, "and they will be up again")
	_across(w, 1)
	check_eq(w.coop.catches, 1, "the other pair's leash ties them up")
	check_eq(w.pests.state[pick], PestSim.State.TIED, "tied")
	_across(w, 1)
	_across(w, 0)
	check_eq(w.coop.catches, 1, "once")


## Pair 1's dog has dug and is being told off, with pair 0 `away` from them.
func _told_off(away: float) -> SimWorld:
	var w := _world(STREET)
	var bed: Solid = w.solids.filter(func(s: Solid) -> bool: return s.id == "bed_plaza")[0]
	var by := Vector3(bed.center.x - 0.8, bed.center.y, bed.center.z)
	var human := by + Vector3(-2.7, 0.0, 0.0)
	_put(w, 1, by, human)
	_put(w, 0, human + Vector3(0.0, 0.0, away), human + Vector3(-1.5, 0.0, away))
	w.business.dig_rate[1] = 20.0
	var dig := InputFrame.make(Vector2.ZERO, InputFrame.Act.DIG)
	for _t in 3 * SimClock.HZ:
		w.step([InputFrame.new(), dig])
		if w.autopilots[1].mood.beat == HumanMoodSim.Beat.SCOLD:
			break
	check_eq(w.autopilots[1].mood.beat, HumanMoodSim.Beat.SCOLD, "pair 1's dog is told off")
	return w


func test_the_other_dog_runs_up_and_ends_a_scolding() -> void:
	var w := _told_off(3.0)
	var mood := w.autopilots[1].mood
	var steps := 0
	while mood.is_scolding() and steps < 3 * SimClock.HZ:
		w.step([InputFrame.make(Vector2(0.0, -1.0), InputFrame.Act.SPRINT), InputFrame.new()])
		steps += 1
	check_eq(w.coop.bails, 1, "she is bailed out")
	check(steps * SimClock.DT < mood.scold_duration(), "before they were done")
	check_eq(mood.beat, HumanMoodSim.Beat.GOOD_DOG, "her human is charmed")
	check_eq(mood.good_dogs, 0, "which is no Good Dog of hers")
	check(w.combos[0].tricks.has(ComboSim.Trick.PUPPY_EYES), "pair 0 scores it")
	check(w.combos[1].tricks.has(ComboSim.Trick.PUPPY_EYES), "and pair 1")


func test_a_dog_who_stays_away_bails_nobody_out() -> void:
	var w := _told_off(6.0)
	var mood := w.autopilots[1].mood
	_hold(w, mood.scold_duration() * 0.8)
	check(mood.is_scolding(), "still told off")
	check_eq(w.coop.bails, 0, "nobody came")


## The bonus a walk asks for can be had there: a pickpocket, or something to
## be told off at, by the way their humans go.
func test_every_bonus_can_be_had_on_its_walk() -> void:
	var asked: Dictionary[String, int] = {}
	for f in DirAccess.get_files_at("res://data/missions"):
		var doc: Dictionary = JSON.parse_string(
			FileAccess.get_file_as_string("res://data/missions/" + f)
		)
		for g: Dictionary in doc.get("coop_goals", []):
			var what: String = g["what"]
			asked[what] = asked.get(what, 0) + 1
			if what in ["team_save", "caught", "bail"]:
				var gap := _nearest_on_the_way("res://data/missions/" + f, what)
				check(gap < 5.0, "%s: %s is %.1f m off the way" % [f, what, gap])
	for what in MissionGoal.COOP_WHATS:
		check(what == "" or asked.has(what), "some walk asks for %s" % what)


func _nearest_on_the_way(path: String, what: String) -> float:
	var w := _walk(path, 2)
	var way: Array[Vector3] = [w.humans[0].position]
	way.append_array(w.humans[0].route)
	var best := INF
	for k in range(1, way.size()):
		var steps := ceili(way[k].distance_to(way[k - 1]))
		for s in steps:
			var p := way[k - 1].lerp(way[k], float(s) / steps)
			if what != "bail":
				check(w.pests != null, "%s has pickpockets" % path)
				for i in w.pests.size():
					if w.pests.kinds[i] == PestSim.Kind.PICKPOCKET:
						best = minf(best, p.distance_to(w.pests.homes[i]))
				continue
			for solid in w.solids:
				if solid.kind != null and solid.kind.id in HumanMoodSim.SCOLD_KINDS:
					best = minf(best, Collide.gap(solid, p))
	return best
