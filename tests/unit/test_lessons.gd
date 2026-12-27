extends TestCase
## The first walk's lessons (docs/specs/first-walk.md): the trick shown ends in
## a whirl, the human waits for a lesson and not for ever, and no phone breaks.

const TIER := "full"
const WALK := "res://data/missions/first_walk.json"


func _world() -> SimWorld:
	var r := DataReader.new()
	var got := MissionFiles.load_mission(WALK, r)
	check_eq(r.errors, [] as Array[String], "the walk loads")
	var lay: Layout = got[1]
	var m: Mission = got[0]
	var w := SimWorld.new(1, 1, lay)
	w.start_mission(m)
	return w


func _stand(w: SimWorld, seconds: float) -> void:
	for _t in roundi(seconds * SimClock.HZ):
		w.step([InputFrame.make(Vector2.ZERO)])


func test_the_trick_shown_ends_in_a_whirl_and_leaves_the_walk_alone() -> void:
	var r := DataReader.new()
	var lay: Layout = MissionFiles.load_mission(WALK, r)[1]
	var w := _world()
	var shown := 0
	var before := w.state_hash()
	for g in w.mission.mission.goals:
		if g.shown == null:
			continue
		shown += 1
		var demo := DemoTrick.new(lay, g.shown, w.humans[0].position)
		var whirled := false
		while demo.phase != DemoTrick.Phase.OVER:
			demo.step()
			whirled = whirled or demo.world.whirls[0].is_active()
		check(whirled, "%s: the human is whirled" % g.id)
		check(demo.world.tick < 10 * SimClock.HZ, "%s: within ten seconds" % g.id)
	check(shown >= 2, "the leash's lessons are shown")
	check_eq(w.state_hash(), before, "the walk has not moved")


func test_the_lesson_is_the_first_goal_not_met() -> void:
	var w := _world()
	check_eq(w.mission.lesson(), 0, "the first to begin with")
	w.mission.done[0] = 1
	w.mission.done[2] = 1
	check_eq(w.mission.lesson(), 1, "the second, though the third is met")
	w.mission.done.fill(1)
	check_eq(w.mission.lesson(), -1, "none when all are met")


func test_the_human_waits_by_the_lamp_until_the_lessons_are_met() -> void:
	var w := _world()
	w.ropes.clear()
	_stand(w, 12.0)
	var h := w.humans[0]
	check(h.waiting, "standing")
	check(not w.autopilots[0].enabled, "with nothing on their mind")
	var at := h.position
	_stand(w, 5.0)
	check(h.position.distance_to(at) < 0.05, "still there")
	for g in w.mission.mission.goals.size():
		if w.mission.mission.goals[g].waits >= 0:
			w.mission.done[g] = 1
	_stand(w, 5.0)
	check(not h.waiting, "off again")
	check(h.position.distance_to(at) > 2.0, "and walking")


## The leash's own talk ends a pause every calm tick: with her on it they used
## to walk on (found by the bot on the night of the Dimoni, 2026-12-27).
func test_the_human_waits_with_the_leash_on_too() -> void:
	var w := _world()
	_stand(w, 12.0)
	check(w.humans[0].waiting, "standing")
	var at := w.humans[0].position
	_stand(w, 5.0)
	check(w.humans[0].position.distance_to(at) < 0.4, "still there")


func test_nobody_waits_for_ever() -> void:
	var w := _world()
	w.ropes.clear()
	_stand(w, 12.0)
	check(w.humans[0].waiting, "waiting")
	w.mission._waited[0] = roundi((MissionSim.WAIT_MOST - 1.0) * SimClock.HZ)
	_stand(w, 3.0)
	check(not w.humans[0].waiting, "they walk on without it")


func test_a_phone_cracks_and_does_not_break() -> void:
	var w := _world()
	w.autopilots[0].bumps += 9
	_stand(w, 0.1)
	check_eq(w.mission.state, MissionSim.State.PLAYING, "still walking")
	check_eq(w.mission.cracks[0], w.mission.mission.cracks - 1, "cracked as far as it goes")
