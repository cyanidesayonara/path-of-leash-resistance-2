extends TestCase
## The first walk (backlog 32, decision 19): seven lessons taught by doing
## across Plaça de la Vila and Plaça del Sol on gracia_loop.json.

const TIER := "full"  # a few seconds: the fast tier stays under 30 s

const FIRST_WALK := "res://data/missions/first_walk.json"


func test_first_walk_loads_audits_and_reaches_finish() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission(FIRST_WALK, r)
	check_eq(r.errors, [] as Array[String], "first_walk loads")
	var m: Mission = got[0]
	var lay: Layout = got[1]
	check_eq(m.goals.size(), 7, "seven lessons taught by doing")
	check_eq(LayoutAudit.routes(lay), [] as Array[String], "all routes clear of solids")
	var w := SimWorld.new(1, 1, lay)
	w.start_mission(m)
	w.ropes.clear()
	w.mission.done.fill(1)  # the lessons learned: nobody waits (test_lessons.gd)
	w.autopilots[0].enabled = false  # route walkability only, without autopilot stops/drifts
	var length := 0.0
	for i in range(1, m.route.size()):
		length += Vector2(m.route[i].x - m.route[i - 1].x, m.route[i].z - m.route[i - 1].z).length()
	var ticks := ceili(length / HumanSim.WALK_SPEED * SimClock.HZ) + 120
	for _t in ticks:
		w.step([InputFrame.make(Vector2.ZERO)])
		if w.mission.state != MissionSim.State.PLAYING:
			break
	check_eq(w.mission.state, MissionSim.State.FINISHED, "human finishes the two-plaza walk")
	check(w.mission.stars() >= 1, "at least one star on finish")
