extends TestCase
## The test mission on the plaza (docs/specs/missions.md, Tests): played
## with inputs from the start to three stars, teleporting the pair to the
## goals that sit off the route, and a replay of a mission session plays
## back to the same hashes.

const TIER := "full"  # run_tests.sh --fast skips this file

const LAP := "res://data/missions/plaza_lap.json"
## Seconds the walk may take: the lap is about 136 m at 1.35 m/s.
const WALK_LIMIT := 200.0
## The dog keeps about this far ahead of her human along the route.
const LEAD := 1.5  # m
const LAP_RADIUS := 1.0  # m round the lamp
const LAMP_SIDE := Vector3(-3.0, 0.0, 1.0)  # the human, off the lamp


func _world() -> SimWorld:
	var r := DataReader.new()
	var got := MissionFiles.load_mission(LAP, r)
	check_eq(r.errors, [] as Array[String], "the lap loads")
	var lay: Layout = got[1]
	var w := SimWorld.new(2, 1, lay)
	var m: Mission = got[0]
	w.start_mission(m)
	return w


## The dog's input to walk just ahead of her human, towards where they
## are going: no tug, so the human keeps to the route.
static func _heel(w: SimWorld) -> InputFrame:
	var h := w.humans[0]
	if w.autopilots[0].bump_warn:
		var side := Vector2(-h.facing.z, h.facing.x)
		if side.length_squared() > 1e-6:
			return InputFrame.make(side.normalized(), InputFrame.Act.SPRINT)
	var ahead := h.position
	if not h.arrived and h.next < h.route.size():
		ahead += (h.route[h.next] - h.position).normalized() * LEAD
	var to := ahead - w.dogs[0].position
	var flat := Vector2(to.x, to.z)
	if flat.length() < 0.5:
		return InputFrame.make(Vector2.ZERO)
	return InputFrame.make(flat.normalized())


## Moves the dog and the human (keeping their route) and lays the leash.
static func _place(w: SimWorld, dog: Vector3, human: Vector3) -> void:
	w.dogs[0].position = dog
	w.dogs[0].velocity = Vector3.ZERO
	w.humans[0].position = human
	w.humans[0].velocity = Vector3.ZERO
	w.reset_leash(0)


static func _goal(w: SimWorld, id: String) -> MissionGoal:
	for g in w.mission.mission.goals:
		if g.id == id:
			return g
	return null


static func _done(w: SimWorld, id: String) -> bool:
	for g in w.mission.mission.goals.size():
		if w.mission.mission.goals[g].id == id:
			return w.mission.done[g] == 1
	return false


## Walks at heel until the human is past `x` (or `seconds` run out).
static func _walk_until(w: SimWorld, x: float, seconds: float) -> void:
	for _t in roundi(seconds * SimClock.HZ):
		if w.humans[0].position.x >= x or w.mission.state != MissionSim.State.PLAYING:
			return
		w.step([_heel(w)])


## Laps the lamp 1.5 times with the human standing off it, then pulls
## away: the lamp wound and the human whirled (as test_whirl_and_fling).
func _wind_and_whirl(w: SimWorld) -> void:
	var c := _goal(w, "lamp").at
	c.y = w.humans[0].position.y
	var h := w.humans[0]
	h.paused = true
	_place(w, c + Vector3(0.0, 0.0, LAP_RADIUS), c + LAMP_SIDE)
	var swept := 0.0
	var last := atan2(w.dogs[0].position.z - c.z, w.dogs[0].position.x - c.x)
	for _t in roundi(10.0 * SimClock.HZ):
		var move := Vector2(1.0, 0.0)
		if absf(swept) < TAU * 1.5:
			var to := w.dogs[0].position - c
			var tangent := Vector2(-to.z, to.x).normalized()
			var radial := (
				Vector2(to.x, to.z).normalized() * (LAP_RADIUS - Vector2(to.x, to.z).length())
			)
			move = (tangent + radial * 2.0).limit_length(1.0)
		w.step([InputFrame.make(move)])
		var now := atan2(w.dogs[0].position.z - c.z, w.dogs[0].position.x - c.x)
		swept += wrapf(now - last, -PI, PI)
		last = now
		if w.whirls[0].state == WhirlSim.State.COOLDOWN:
			break
	h.paused = false


func test_the_lap_plays_from_start_to_three_stars() -> void:
	var w := _world()
	_walk_until(w, 24.0, 40.0)
	check(w.humans[0].position.x >= 24.0, "walked to the lamp's side of the plaza")
	_wind_and_whirl(w)
	check(_done(w, "lamp"), "the big lamp wound")
	check(_done(w, "whirl"), "the human whirled round it")
	if not _done(w, "pigeons"):
		var spot := w.flock.spots[w.flock.spot]
		_place(w, spot + Vector3(5.0, 0.0, 0.0), spot + Vector3(7.0, 0.0, 0.0))
		for _t in roundi(3.0 * SimClock.HZ):
			w.step([InputFrame.make(Vector2(-1.0, 0.0))])
	check(_done(w, "pigeons"), "the pigeons scattered")
	for id: String in ["terrace", "bin"]:
		var at := _goal(w, id).at
		_place(w, at, at + Vector3(2.0, 0.0, 0.0))
		w.step([InputFrame.make(Vector2.ZERO)])
		check(_done(w, id), "visited %s" % id)
	# a dog that dodges and unwinds: who is about differs from day to day (StreetDay)
	var home := MissionBot.new(w, w.mission.mission.layout, 0)
	for _t in roundi(WALK_LIMIT * SimClock.HZ):
		if w.mission.state != MissionSim.State.PLAYING:
			break
		w.step([home.next()])
	check_eq(w.mission.state, MissionSim.State.FINISHED, "home")
	check_eq(w.mission.goals_done(), 5, "every goal done")
	check_eq(w.mission.stars(), 3, "three stars")
	check_eq(w.mission.cracks[0], 0, "the phone whole")


func test_a_mission_session_replays_to_the_same_hashes() -> void:
	var w := _world()
	var replay := Replay.new()
	replay.world_seed = w.world_seed
	replay.players = 1
	replay.mission_id = LAP
	for _t in 1800:
		var inputs: Array[InputFrame] = [_heel(w)]
		replay.record(inputs)
		w.step(inputs)
		replay.maybe_checkpoint(w)
	check(replay.checkpoints.size() >= 3, "checkpoints taken")
	var back := Replay.from_bytes(replay.to_bytes())
	check_eq(back.mission_id, LAP, "the replay names its mission")
	check_eq(back.verify(_world()), -1, "it plays back to every checkpoint")
	var bare := SimWorld.new(
		1, 1, LayoutFiles.load_layout(_world().mission.mission.layout_path, DataReader.new())
	)
	check(back.verify(bare) != -1, "without the mission it does not")
