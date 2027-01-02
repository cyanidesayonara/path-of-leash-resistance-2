extends TestCase
## The Barceloneta's small scenes (docs/specs/street-scenes.md): each won as
## the spec's table says, and not won done wrong.

const WALK := "res://data/missions/barceloneta_walk.json"
const FAR := "res://data/missions/barceloneta_far.json"
const BACK := "res://data/missions/barceloneta_back.json"


func _world(path: String) -> SimWorld:
	var r := DataReader.new()
	var got := MissionFiles.load_mission(path, r)
	check(r.errors.is_empty(), "%s loads: %s" % [path, r.errors])
	var mission: Mission = got[0]
	var layout: Layout = got[1]
	var w := SimWorld.new(5, 1, layout)
	w.start_mission(mission)
	return w


## Her at `p`, her human a leash away and standing, as long as it takes.
func _put(w: SimWorld, p: Vector3) -> void:
	w.dogs[0].position = p
	w.dogs[0].velocity = Vector3.ZERO
	w.humans[0].position = p + Vector3(0.0, 0.0, -3.0)
	w.humans[0].waiting = true
	w.autopilots[0].enabled = false
	w.reset_leash(0)


func _run(w: SimWorld, s: float, bits := 0) -> void:
	var f: Array[InputFrame] = [InputFrame.make(Vector2.ZERO, bits)]
	for _i in roundi(s * SimClock.HZ):
		w.step(f)


func _until(w: SimWorld, done: Callable, most := 30.0) -> bool:
	for _i in roundi(most * SimClock.HZ):
		if done.call():
			return true
		_run(w, SimClock.DT)
	return false


func _is_done(w: SimWorld, id: String) -> bool:
	for i in w.mission.mission.goals.size():
		if w.mission.mission.goals[i].id == id:
			return w.mission.done[i] == 1
	check(false, "no goal %s" % id)
	return false


func test_a_sardine_behind_his_back() -> void:
	var w := _world(WALK)
	var g: GrillScene = w.scenes.all["grill"]
	check(_until(w, func() -> bool: return g.phase == GrillScene.Phase.LOOK), "he looks round")
	_until(w, func() -> bool: return g.phase == GrillScene.Phase.BUSY)
	_put(w, g.at + Vector3(0.0, 0.0, -0.7))
	_run(w, GrillScene.TAKE * 0.8)
	check_eq(g.wins, 0, "not at once")
	_run(w, GrillScene.TAKE * 0.4)
	check_eq(g.wins, 1, "she has one")
	check(_is_done(w, "steal_sardine"), "and the goal")
	check(ComboSim.Trick.SARDINE in w.combos[0].tricks, "and the trick")
	check_eq(g.phase, GrillScene.Phase.COUNT, "he counts them")


func test_seen_at_the_grill_she_starts_over() -> void:
	var w := _world(WALK)
	var g: GrillScene = w.scenes.all["grill"]
	_until(w, func() -> bool: return g.phase == GrillScene.Phase.LOOK)
	_put(w, g.at + Vector3(0.0, 0.0, -0.7))
	_run(w, 0.1)
	check_eq(g.caught, 1, "seen")
	check_eq(g.phase, GrillScene.Phase.SHOO, "he minds the grill")
	_run(w, GrillScene.SHOO - 0.3)
	check_eq(g.wins, 0, "nothing taken")


func test_three_heaps_bury_him() -> void:
	var w := _world(WALK)
	var s: BuryScene = w.scenes.all["bury"]
	check_eq(s.heaps.size(), 3, "three heaps")
	for n in s.heaps.size():
		check_eq(s.wins, 0, "not yet")
		_put(w, w.business.spots[s.heaps[n]].center * Vector3(1.0, 0.0, 1.0))
		_run(w, DogBusiness.DIG_TIME * 2.0, InputFrame.Act.DIG)
		check_eq(s.on_him.size(), n + 1, "heap %d on him" % (n + 1))
	check_eq(s.wins, 1, "covered")
	check(_is_done(w, "bury_father"), "the goal")
	_run(w, BuryScene.WAKES + 0.1)
	check_eq(s.phase, BuryScene.Phase.AWAKE, "he wakes up")


func test_the_gull_seen_off_three_times() -> void:
	var w := _world(FAR)
	var s: LunchScene = w.scenes.all["lunch"]
	_run(w, 5.0)
	check_eq(s.phase, LunchScene.Phase.AWAY, "nobody about, no gull")
	_put(w, s.at + Vector3(0.9, 0.0, 0.9))
	for n in LunchScene.GUARDS:
		check(_until(w, func() -> bool: return s.down(), 6.0), "she comes down")
		_until(w, func() -> bool: return not s.down(), 6.0)
		check_eq(s.guards, n + 1, "seen off by standing at it")
	check_eq(s.wins, 1, "three times")
	check(_is_done(w, "guard_lunch"), "the goal")
	check_eq(s.lost, 0, "and the sandwich is there")


func test_a_bark_sees_her_off_and_nobody_loses_it() -> void:
	var w := _world(FAR)
	var s: LunchScene = w.scenes.all["lunch"]
	_put(w, s.at + Vector3(5.0, 0.0, 0.5))
	w.dogs[0].position = s.at + Vector3(5.0, 0.0, 0.5)
	_until(w, func() -> bool: return s.phase == LunchScene.Phase.HOP)
	w.dogs[0].woofs += 1
	_run(w, 0.05)
	check_eq(s.guards, 1, "a bark is enough")
	check(_until(w, func() -> bool: return s.lost == 1), "left alone, she has it")
	check_eq(s.guards, 0, "and the count starts over")


func test_the_dog_can_have_the_sandwich() -> void:
	var w := _world(FAR)
	var s: LunchScene = w.scenes.all["lunch"]
	_put(w, s.at + Vector3(0.6, 0.0, 0.0))
	_run(w, LunchScene.EATS + 0.2, InputFrame.Act.SNIFF)
	check_eq(s.ate[0], 1, "gone")
	check_eq(s.wins, 0, "no help with the goal")
	check(ComboSim.Trick.SNACK in w.combos[0].tricks, "a snack")


func test_in_the_picture_at_the_flash() -> void:
	var w := _world(BACK)
	var s: PhotoScene = w.scenes.all["photo"]
	_run(w, PhotoScene.PLACES + PhotoScene.COUNT + 0.1)
	check_eq(s.taken, 1, "one taken")
	check_eq(s.wins, 0, "without her")
	_until(w, func() -> bool: return s.phase == PhotoScene.Phase.COUNT)
	_put(w, s.at.lerp(s.places["phone"], 0.4))
	_run(w, PhotoScene.COUNT + 0.1)
	check_eq(s.wins, 1, "with her")
	check(_is_done(w, "photobomb"), "the goal")


func test_what_is_in_the_picture() -> void:
	var w := _world(BACK)
	var s: PhotoScene = w.scenes.all["photo"]
	var lens := s.places["phone"]
	var way := (s.at - lens).normalized()
	var aside := way.cross(Vector3.UP)
	check(s.in_it(s.at + way * 1.5), "behind them")
	check(not s.in_it(s.at + way * 4.0), "too far off")
	check(not s.in_it(lens - way), "behind the phone")
	check(not s.in_it(lens + way * 1.5 + aside * 1.5), "beside it")


func test_none_for_a_boss_and_all_in_the_hash() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission("res://data/bosses/la_gavina.json", r)
	check(r.errors.is_empty(), "La Gavina loads: %s" % str(r.errors))
	var bout: Mission = got[0]
	var layout: Layout = got[1]
	var w := SimWorld.new(5, 1, layout)
	check(w.scenes != null, "in the free walk")
	check_eq(w.scenes.all.size(), StreetScenes.NEEDS.size(), "all four")
	var was := w.state_hash()
	for what in w.scenes.all:
		w.scenes.all[what].phase += 1
		check(w.state_hash() != was, "%s is in the hash" % what)
		w.scenes.all[what].phase -= 1
	check_eq(w.state_hash(), was, "and back")
	w.start_mission(bout)
	check(w.scenes == null, "not with La Gavina about")


func test_a_mission_needs_the_scene_it_asks_for() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/barceloneta.json", DataReader.new())
	var r := DataReader.new()
	var d := {"id": "x", "kind": "scene", "label": "X", "what": "opera"}
	check(MissionGoal.from_dict(d, lay, "test", r) == null, "no such scene")
	check(not r.errors.is_empty(), "and it says so")
