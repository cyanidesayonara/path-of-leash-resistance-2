extends TestCase
## La Neteja, the first chase (docs/specs/chases.md): any dog can outrun it,
## one who does nothing is swept home in three goes, and a lost one goes on
## from its last jam.

const TIER := "bouts"
const CHASE := "res://data/chases/la_neteja.json"
const LONGEST := 150 * SimClock.HZ


func test_any_dog_outruns_it() -> void:
	for kind: String in ["mutt", "bulldog", "chihuahua", "galgo", "podenco"]:
		var w := _chase(kind)
		var bot := SweeperBot.new(w)
		_play(w, bot)
		check_eq(w.mission.state, MissionSim.State.FINISHED, "%s gets them home" % kind)
		check(_machine(w).hits[0] < 2, "%s keeps them out of the brushes" % kind)
		check(w.tick < 100 * SimClock.HZ, "%s in %d s" % [kind, w.tick / float(SimClock.HZ)])


func test_a_bold_dog_gets_all_three_stars() -> void:
	var w := _chase("mutt")
	var bot := SweeperBot.new(w)
	bot.greedy = true
	_play(w, bot)
	check_eq(w.mission.stars(), 3, "bins, spray and speed: %s" % w.mission.done)


func test_a_dog_who_does_nothing_loses() -> void:
	var w := _chase("mutt")
	_play(w, null)
	check_eq(w.mission.state, MissionSim.State.FAILED, "the phone gives up")
	check_eq(_machine(w).sweeps, 3, "after three goes through the brushes")


func test_a_lost_chase_goes_on_from_its_last_jam() -> void:
	for part: int in [2, 3]:
		var w := _chase("mutt", part)
		var g := _machine(w)
		check_eq(g.part(), part, "part %d" % part)
		check_eq(g.state, SweeperSim.State.JAM, "stuck where it was")
		check_near(g.nose(), g.jam_at(part - 2), 0.01, "at that jam")
		check(g.gap(0) > 4.0 and g.gap(0) < 9.0, "the pair a little way on: %.1f m" % g.gap(0))
		_play(w, SweeperBot.new(w))
		check_eq(w.mission.state, MissionSim.State.FINISHED, "home from part %d" % part)


## The machine is no one barri's: the same chase on other walks' ways, as a
## check of it, not as levels (those keep to narrow streets, test_chase.gd).
func test_it_works_in_other_barris() -> void:
	for id: String in ["eixample", "placa_del_sol"]:
		var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CHASE))
		doc["start_human"] = "spawn_human"
		doc["start_dog"] = "spawn_dog"
		doc["route"] = "route"
		var lay := LayoutFiles.load_layout("res://data/layouts/%s.json" % id, DataReader.new())
		var r := DataReader.new()
		var m := Mission.from_dict(doc, lay, id, r)
		check(r.errors.is_empty(), "%s: %s" % [id, r.errors])
		var w := SimWorld.new(1, 1, lay)
		w.start_mission(m)
		_play(w, SweeperBot.new(w))
		check_eq(w.mission.state, MissionSim.State.FINISHED, "home in %s" % id)


func test_the_same_chase_twice_is_the_same_chase() -> void:
	var ends: Array[String] = []
	for _n in 2:
		var w := _chase("mutt")
		var bot := SweeperBot.new(w)
		for _t in 30 * SimClock.HZ:
			w.step([bot.next()])
		ends.append(w.state_hash())
	check_eq(ends[0], ends[1], "no luck in it")


func _play(w: SimWorld, bot: SweeperBot) -> void:
	while w.mission.state == MissionSim.State.PLAYING and w.tick < LONGEST:
		w.step([bot.next() if bot != null else InputFrame.make(Vector2.ZERO)])


static func _chase(kind: String, part := 1) -> SimWorld:
	var got := MissionFiles.load_mission(CHASE, DataReader.new())
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(1, 1, lay)
	w.set_dog(0, kind)
	w.start_mission(m, part)
	return w


static func _machine(w: SimWorld) -> SweeperSim:
	return w.boss as SweeperSim
