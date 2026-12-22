extends TestCase
## R after a boss fight, by what the session does for it (docs/specs/bosses.md,
## rule 7): a lost one goes on from its part, a won one from the beginning.

const TIER := "bouts"
const BOUT := "res://data/bosses/el_gegant.json"


func test_a_lost_fight_comes_back_at_its_part() -> void:
	var next := _after(MissionSim.State.FAILED)
	check_eq(next.world.boss.part(), 2, "part two again")
	check_eq(next.world.mission.cracks[0], 0, "on a whole phone")
	check_eq(next.recording.part, 2, "and the recording says so")
	var back := Replay.from_bytes(next.recording.to_bytes())
	check(back != null and back.part == 2, "in its file too")
	check_eq(next.options[SessionFilms.WOKE], BOUT, "and he does not wake up twice")
	next.free()


func test_a_won_fight_comes_back_at_the_start() -> void:
	var next := _after(MissionSim.State.FINISHED)
	check_eq(next.world.boss.part(), 1, "from the parade")
	next.free()


func test_r_in_the_middle_of_a_fight_is_a_new_one_with_no_film() -> void:
	var next := _after(MissionSim.State.PLAYING)
	check_eq(next.world.boss.part(), 1, "from the beginning")
	check_eq(next.options[SessionFilms.WOKE], BOUT, "which has been seen")
	next.free()


func test_the_card_says_where_r_goes() -> void:
	var s := _session({"mission": BOUT, "part": "2"})
	s.world.mission.boss_part = 2
	s.world.mission.state = MissionSim.State.FAILED
	check(ResultsCard.again_for(s.world.mission).contains("part two"), "back to part two")
	s.world.mission.state = MissionSim.State.FINISHED
	check(ResultsCard.again_for(s.world.mission).contains("Walk again"), "or the walk again")
	s.free()


## The session R makes of one whose fight ended in part two.
func _after(end: MissionSim.State) -> Session:
	var s := _session({"mission": BOUT, "part": "1"})
	s.mission_path = BOUT
	s.world.mission.boss_part = 2
	s.world.mission.state = end
	var next := Session.new()
	SessionBoss.retry(s, next)
	s.free()
	_begin(next)
	return next


func _session(opts: Dictionary[String, String]) -> Session:
	var s := Session.new()
	s.options = opts
	s.own_options = true
	_begin(s)
	return s


## What Session._ready does up to the mission; the rest needs a window.
func _begin(s: Session) -> void:
	var got := MissionFiles.load_mission(s.options["mission"], DataReader.new())
	var m: Mission = got[0]
	var lay: Layout = got[1]
	s.world = SimWorld.new(1, 1, lay)
	s.recording = Replay.new()
	SessionBoss.start(s, m)
