extends TestCase
## Telegraphed human on the plaza (docs/specs/human-autopilot.md):
## walking into a lamppost cracks the phone unless the dog steers them clear,
## and slamming into a wall in a hard fling falls and breaks the phone.

const TIER := "full"  # run_tests.sh --fast skips this file

const LAP := "res://data/missions/plaza_lap.json"
const LAP_RADIUS := 1.0  # m round a pole


func _mission_world() -> SimWorld:
	var r := DataReader.new()
	var got := MissionFiles.load_mission(LAP, r)
	check_eq(r.errors, [] as Array[String], "plaza lap loads")
	var lay: Layout = got[1]
	var w := SimWorld.new(1, 1, lay)
	var m: Mission = got[0]
	w.start_mission(m)
	return w


static func _place(w: SimWorld, dog: Vector3, human: Vector3) -> void:
	w.dogs[0].position = dog
	w.dogs[0].velocity = Vector3.ZERO
	w.humans[0].position = human
	w.humans[0].velocity = Vector3.ZERO
	w.reset_leash(0)


func test_lamppost_bonk_cracks_phone_unless_steered_clear() -> void:
	var w := _mission_world()
	var lamp := w.solids[0]
	for s in w.solids:
		if s.id == "lamp_centre":
			lamp = s
			break
	var start := Vector3(lamp.center.x - 3.0, lamp.center.y, lamp.center.z)
	var dest := Vector3(lamp.center.x + 6.0, lamp.center.y, lamp.center.z)
	# Unsteered: dog stands aside, human walks straight into lamp_centre.
	w.humans[0].start(start, [start, dest])
	w.humans[0].next = 1
	w.autopilots[0].event_timer = 99.0
	_place(w, start + Vector3(0.0, 0.0, 2.0), start)
	for _t in roundi(3.5 * SimClock.HZ):
		w.step([InputFrame.make(Vector2.ZERO)])
		if w.autopilots[0].bumps > 0:
			break
	check_eq(w.autopilots[0].bumps, 1, "unsteered human bonked into the lamppost")
	check_eq(w.mission.cracks[0], 1, "lamppost bonk cracked the phone once")

	# Steered clear: dog pulls sideways when the telegraph warns.
	var w2 := _mission_world()
	w2.humans[0].start(start, [start, dest])
	w2.humans[0].next = 1
	w2.autopilots[0].event_timer = 99.0
	_place(w2, start + Vector3(0.0, 0.0, 3.5), start)
	for _t in roundi(4.0 * SimClock.HZ):
		var move := Vector2(0.0, 1.0) if w2.autopilots[0].bump_warn else Vector2.ZERO
		var bits := InputFrame.Act.SPRINT if w2.autopilots[0].bump_warn else 0
		w2.step([InputFrame.make(move, bits)])
	check_eq(w2.autopilots[0].bumps, 0, "steered human missed the lamppost")
	check_eq(w2.mission.cracks[0], 0, "phone stays whole when steered clear")


func test_hard_fall_breaks_phone_and_fails_mission() -> void:
	var w := _mission_world()
	# Simulate a high-speed fling directly into the north building wall (z = 8.0).
	var wall_spot := Vector3(16.0, 0.15, 9.2)
	_place(w, wall_spot + Vector3(0.0, 0.0, 2.5), wall_spot)
	w.whirls[0].state = WhirlSim.State.FLUNG
	w.whirls[0].fling_vel = Vector3(0.0, 0.0, -6.5)
	w.whirls[0].timer = 0.0
	for _t in roundi(0.6 * SimClock.HZ):
		w.step([InputFrame.make(Vector2.ZERO)])
		if w.autopilots[0].falls > 0:
			break
	check_eq(w.autopilots[0].falls, 1, "hard wall impact caused a fall")
	check(w.autopilots[0].is_fallen(), "human is fallen")
	check(w.autopilots[0].phone_broken, "phone is broken")
	check_eq(w.mission.state, MissionSim.State.FAILED, "hard fall fails the mission")
	check_eq(w.mission.cracks[0], w.mission.mission.cracks, "cracks maxed on hard fall")


func test_soft_fling_in_open_space_does_not_break_phone() -> void:
	var w := _mission_world()
	var open := Vector3(32.0, 0.15, 28.0)
	_place(w, open + Vector3(2.0, 0.0, 0.0), open)
	w.whirls[0].state = WhirlSim.State.FLUNG
	w.whirls[0].fling_vel = Vector3(-5.0, 0.0, 0.0)
	w.whirls[0].timer = 0.0
	for _t in roundi(2.2 * SimClock.HZ):
		w.step([InputFrame.make(Vector2.ZERO)])
	check_eq(w.autopilots[0].falls, 0, "open-space fling does not fall")
	check(not w.autopilots[0].phone_broken, "phone stays whole")
	check_eq(w.mission.state, MissionSim.State.PLAYING, "mission still playing")


## Missing check from PR 44 playtest (item 4): flinging from a plaza pole
## across a realistic ~1.5 m gap into a solid (tree/wall/bench) still carries
## enough speed to trigger FALLEN and break the phone.
func test_whirl_fling_from_plaza_edge_pole_into_wall_breaks_phone() -> void:
	var w := _mission_world()
	# Just south of north_w wall (z = 8.0) at a realistic fling distance (~1.5 m).
	var launch := Vector3(14.0, 0.15, 9.8)
	_place(w, launch + Vector3(0.0, 0.0, 2.2), launch)
	w.whirls[0].state = WhirlSim.State.FLUNG
	w.whirls[0].fling_vel = Vector3(0.0, 0.0, -6.5)
	w.whirls[0].timer = 0.0
	for _t in roundi(0.8 * SimClock.HZ):
		w.step([InputFrame.make(Vector2.ZERO)])
		if w.autopilots[0].falls > 0:
			break
	check_eq(w.autopilots[0].falls, 1, "fling across 1.5 m into wall triggers fall")
	check(w.autopilots[0].phone_broken, "phone breaks on plaza-distance wall hit")
	check_eq(w.mission.state, MissionSim.State.FAILED, "mission fails on hard fall")
