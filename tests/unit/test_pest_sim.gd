extends TestCase
## Street Pests (docs/specs/street-pests.md): Pickpockets, Unfriendly Dogs,
## bark/trip/shove/dodge/tie counters, Heroic Save, Aimed Super Whirl magnetism
## and KO bounce, determinism, and first_walk / quiet suppression.

const EMPTY_INPUT := 0


func _make_world(spawns: Array[Dictionary], extra_solids: Array[Solid] = []) -> SimWorld:
	var w := SimWorld.new(7, 1)
	w.solids = extra_solids
	w.solid_grid = SolidGrid.new(extra_solids)
	w.rope_obstacles = RopeObstacles.from_solids(extra_solids)
	w.way_round = WayRound.new(w.solid_grid)
	var h := HumanSim.new()
	h.start(Vector3(0.0, 0.0, 0.0), [] as Array[Vector3])
	w.humans.append(h)
	w.dogs[0].position = Vector3(-2.5, 0.0, 0.0)
	var rope := RopeSim.new()
	rope.reset(w.dogs[0].collar(), h.hand())
	w.ropes.append(rope)
	w.tugs.append(TugSim.new())
	w.whirls.append(WhirlSim.new())
	var ap := HumanAutopilot.new(SimRng.for_system(7, "human_0"))
	ap.enabled = false
	w.autopilots.append(ap)
	w.pests = PestSim.new(spawns, 1)
	w.combos.append(ComboSim.new(0, w))
	return w


func _pole(id: String, at: Vector3, r := 0.12) -> Solid:
	var k := KindRecord.new()
	k.id = "lamppost"
	k.shape = KindRecord.Shape.POLE
	k.rope = KindRecord.Rope.WRAP
	k.body = KindRecord.Body.SOLID
	k.radius = r
	k.height = 4.5
	return Solid.make(id, k, "test", at + Vector3(0.0, 2.25, 0.0), Vector3(r, 2.25, r))


func _pickpocket(at: Vector3, id := "pick_0") -> Dictionary:
	return {"id": id, "kind": PestSim.Kind.PICKPOCKET, "pos": at, "yaw": 0.0}


func _pest_dog(at: Vector3, id := "dog_0") -> Dictionary:
	return {"id": id, "kind": PestSim.Kind.UNFRIENDLY_DOG, "pos": at, "yaw": 0.0}


func test_pickpocket_stalk_warn_and_swipe_cracks_phone() -> void:
	var w := _make_world([_pickpocket(Vector3(4.0, 0.0, 0.0))])
	w.dogs[0].position = Vector3(-4.0, 0.0, 0.0)
	w.ropes[0].reset(w.dogs[0].collar(), w.humans[0].hand())
	var saw_stalk := false
	var saw_warn := false
	var idle: Array[InputFrame] = [InputFrame.make(Vector2.ZERO, EMPTY_INPUT)]
	for _t in roundi(4.5 * SimClock.HZ):
		w.step(idle)
		var st := w.pests.state[0]
		saw_stalk = saw_stalk or st == PestSim.State.STALK
		saw_warn = saw_warn or st == PestSim.State.WARN
		if w.pests.hits[0] > 0 and st == PestSim.State.FLEE:
			break
	check(saw_stalk, "pickpocket stalked distracted human")
	check(saw_warn, "pickpocket telegraphed WARN before swiping")
	check_eq(w.pests.hits[0], 1, "unopposed swipe cracked phone once")
	check_eq(w.autopilots[0].state, HumanAutopilot.State.STUMBLE, "human stumbled on swipe")
	check_eq(w.pests.state[0], PestSim.State.FLEE, "pickpocket fled after swipe")


func test_any_dog_bark_and_pep_reach_trigger_heroic_save() -> void:
	var w := _make_world([_pickpocket(Vector3(3.0, 0.0, 0.0))])
	w.dogs[0].position = Vector3(0.0, 0.0, 2.0)  # ~3.6 m from pickpocket (< 5.5 m)
	w.ropes[0].reset(w.dogs[0].collar(), w.humans[0].hand())
	var idle: Array[InputFrame] = [InputFrame.make(Vector2.ZERO, EMPTY_INPUT)]
	for _t in 10:
		w.step(idle)
	check_eq(w.pests.state[0], PestSim.State.STALK, "pickpocket stalking before bark")
	var bark_input: Array[InputFrame] = [InputFrame.make(Vector2.ZERO, InputFrame.Act.MARK)]
	w.step(bark_input)
	w.step(idle)
	check_eq(w.pests.state[0], PestSim.State.FLEE, "any dog bark within 5.5 m scares pickpocket")
	check_eq(w.pests.scares[0], 1, "scare counted")
	check_eq(w.pests.saves[0], 1, "Heroic Save awarded")
	check_eq(w.autopilots[0].heroic_saves, 1, "autopilot recorded heroic save")
	check(w.autopilots[0].look_t > 3.0, "human looks up for 3.2 s")
	check(w.autopilots[0].is_looking(), "is_looking true during Heroic Save")
	check(w.combos[0].tricks.has(ComboSim.Trick.HERO_SAVE), "ComboSim scored HEROIC SAVE")
	# Pep (corgi) reaches up to 8.0 m.
	var w2 := _make_world([_pickpocket(Vector3(6.2, 0.0, 0.0))])
	w2.set_dog(0, "corgi")
	w2.dogs[0].position = Vector3(-0.8, 0.0, 0.0)  # 7.0 m from pickpocket (> 5.5 m, < 8.0 m)
	w2.ropes[0].reset(w2.dogs[0].collar(), w2.humans[0].hand())
	for _t in 5:
		w2.step(idle)
	w2.step(bark_input)
	w2.step(idle)
	check_eq(w2.pests.state[0], PestSim.State.FLEE, "Pep barks off pickpocket at 7.0 m")
	check_eq(w2.pests.saves[0], 1, "Pep gets Heroic Save from 7.0 m")


## A bark is heard by the step's first positions and answered by its last: at
## the very edge of its reach it sounded and nobody ran.
func test_a_bark_that_sounds_always_scares() -> void:
	var run: Array[InputFrame] = [InputFrame.make(Vector2.RIGHT, InputFrame.Act.SPRINT)]
	var bark: Array[InputFrame] = [InputFrame.make(Vector2.RIGHT, InputFrame.Act.MARK)]
	var sounded := 0
	for cm in 8:
		var w := _make_world([_pickpocket(Vector3(3.0, 0.0, 0.0))])
		w.dogs[0].position = Vector3(5.0 + cm / 100.0, 0.0, 0.0)
		w.humans[0].position.x = 5.0
		w.ropes[0].reset(w.dogs[0].collar(), w.humans[0].hand())
		while w.tick < 240 and w.dogs[0].position.x - w.pests.pos[0].x < Barking.PEST - 0.14:
			w.step(run)
		w.step(bark)
		w.step(run)  # they hear it a step later
		sounded += w.dogs[0].woofs
		check_eq(w.pests.scares[0], w.dogs[0].woofs, "a bark on the run, %d" % cm)
	check(sounded > 0, "some of them sounded")


func test_a_pickpocket_goals_scent_leads_to_no_dog() -> void:
	var thief := Vector3(9.0, 0.0, 0.0)
	var w := _make_world([_pest_dog(Vector3(-8.0, 0.0, 0.0)), _pickpocket(thief)])
	var g := MissionGoal.new()
	g.kind = MissionGoal.Kind.PEST
	g.what = "pickpocket"
	check_vec_near(Scents.whereabouts(g, w), thief, 0.01, "past the nearer dog")
	g.what = "dog"
	check_vec_near(Scents.whereabouts(g, w), Vector3(-8.0, 0.0, 0.0), 0.01, "the dog goal's")


func test_pickpocket_taut_leash_trip_and_sprint_shove_heroic_save() -> void:
	# Taut leash trip across stalking pickpocket.
	var w := _make_world([_pickpocket(Vector3(1.5, 0.0, 0.0))])
	w.dogs[0].position = Vector3(3.0, 0.0, 0.0)
	w.humans[0].position = Vector3(0.0, 0.0, 0.0)
	w.pests.state[0] = PestSim.State.STALK
	w.pests.target_pair[0] = 0
	w.ropes[0].reset(w.dogs[0].collar(), w.humans[0].hand())
	w.ropes[0].stretch = 0.96
	for k in w.ropes[0].points.size():
		w.ropes[0].points[k].y = 0.35
	w.pests.step(w, SimClock.DT)
	check_eq(w.pests.state[0], PestSim.State.TRIPPED, "taut leash trips pickpocket")
	check_eq(w.pests.trips[0], 1, "trip counted")
	check_eq(w.pests.saves[0], 1, "taut trip grants Heroic Save")
	check_eq(w.autopilots[0].heroic_saves, 1, "human triggered Heroic Save on trip")
	# Sprint shove during WARN.
	var w2 := _make_world([_pickpocket(Vector3(1.0, 0.0, 0.0))])
	w2.pests.state[0] = PestSim.State.WARN
	w2.pests.timer[0] = 0.5
	w2.pests.target_pair[0] = 0
	w2.dogs[0].position = Vector3(1.4, 0.0, 0.0)
	w2.dogs[0].velocity = Vector3(-4.2, 0.0, 0.0)
	w2.pests.step(w2, SimClock.DT)
	check_eq(w2.pests.state[0], PestSim.State.TRIPPED, "sprint shove trips warning pickpocket")
	check_eq(w2.pests.saves[0], 1, "sprint shove grants Heroic Save")


func test_unfriendly_dog_warn_lock_lunge_and_pole_dodge() -> void:
	var pole := _pole("dodge_pole", Vector3(2.2, 0.0, 0.0), 0.25)
	var w := _make_world([_pest_dog(Vector3(4.5, 0.0, 0.0))], [pole])
	w.humans[0].position = Vector3(-6.0, 0.0, 0.0)
	w.dogs[0].position = Vector3(0.4, 0.0, 0.0)  # 4.1 m from dog (< 4.8 m), behind pole
	w.ropes[0].reset(w.dogs[0].collar(), w.humans[0].hand())
	var idle: Array[InputFrame] = [InputFrame.make(Vector2.ZERO, EMPTY_INPUT)]
	var saw_warn := false
	var saw_lock := false
	var locked_dir := Vector3.ZERO
	for _t in roundi(2.5 * SimClock.HZ):
		w.step(idle)
		if w.pests.state[0] == PestSim.State.WARN:
			saw_warn = true
			if w.pests.is_lunge_locked(0):
				if not saw_lock:
					saw_lock = true
					locked_dir = w.pests.lunge_dir[0]
					# Step aside after lunge line locks so the dog hits the pole.
					w.dogs[0].position = Vector3(0.4, 0.0, 2.5)
				else:
					check(
						w.pests.lunge_dir[0].is_equal_approx(locked_dir),
						"lunge line stays locked during final 0.25 s"
					)
		if w.pests.state[0] == PestSim.State.TRIPPED:
			break
	check(saw_warn, "unfriendly dog entered WARN")
	check(saw_lock, "unfriendly dog locked lunge line for final 0.25 s")
	check_eq(w.pests.state[0], PestSim.State.TRIPPED, "lunge into pole dazed unfriendly dog")
	check_eq(w.pests.dodges[0], 1, "pole dodge counted")
	check(w.combos[0].tricks.has(ComboSim.Trick.TUMBLE), "pole dodge scored TUMBLE")


func test_unfriendly_dog_wrap_tie_and_bark_back() -> void:
	# Wrap / tie with >= 0.75 turns around unfriendly dog.
	var w := _make_world([_pest_dog(Vector3(3.0, 0.0, 0.0))])
	w.pests.state[0] = PestSim.State.WARN
	w.pests.timer[0] = 0.8
	var pts := PackedVector3Array()
	for k in RopeSim.N:
		var a := TAU * 0.9 * float(k) / float(RopeSim.N - 1)
		pts.append(Vector3(3.0 + SimMath.cos(a) * 0.7, 0.35, SimMath.sin(a) * 0.7))
	w.ropes[0].points = pts
	w.pests.step(w, SimClock.DT)
	check_eq(w.pests.state[0], PestSim.State.TIED, "leash wrap >= 0.75 turns ties dog")
	check_near(w.pests.timer[0], PestSim.TIE_TIME, 0.05, "tied duration is 4.0 s")
	check_eq(w.pests.trips[0], 1, "tie counted in trips")
	# Bark back scares unfriendly dog.
	var w2 := _make_world([_pest_dog(Vector3(3.0, 0.0, 0.0))])
	w2.dogs[0].position = Vector3(0.0, 0.0, 0.0)
	w2.ropes[0].reset(w2.dogs[0].collar(), w2.humans[0].hand())
	var idle: Array[InputFrame] = [InputFrame.make(Vector2.ZERO, EMPTY_INPUT)]
	for _t in 10:
		w2.step(idle)
	check_eq(w2.pests.state[0], PestSim.State.WARN, "unfriendly dog warning player dog")
	var bark_in: Array[InputFrame] = [InputFrame.make(Vector2.ZERO, InputFrame.Act.MARK)]
	w2.step(bark_in)
	w2.step(idle)
	check_eq(w2.pests.state[0], PestSim.State.FLEE, "barking back scares unfriendly dog")
	check_eq(w2.pests.scares[0], 1, "bark scare counted")


func test_aimed_super_whirl_magnetism_and_safe_ko_bounce() -> void:
	var pest_pos := Vector3(5.0, 0.0, 0.0)
	var w := _make_world([_pickpocket(pest_pos)])
	w.pests.state[0] = PestSim.State.WARN
	w.pests.timer[0] = 0.8
	w.pests.target_pair[0] = 0
	var targets := WhirlSim.targets_of(null, w.pests)
	check_eq(targets.size(), 1, "live pest appears in WhirlSim.targets_of")
	var raw := Vector2(SimMath.cos(deg_to_rad(12.0)), SimMath.sin(deg_to_rad(12.0)))
	var aimed := WhirlSim.aim_snap(raw, Vector3.ZERO, targets)
	check(aimed.distance_to(Vector2(1.0, 0.0)) < 0.01, "soft magnetism locks within 18 deg, 7.5 m")
	# Launch Super Whirl straight into the warning pickpocket.
	var whirl := w.whirls[0]
	whirl.pair_id = 0
	whirl.state = WhirlSim.State.FLUNG
	whirl.super_spin = true
	whirl.fling_vel = Vector3(10.0, 0.0, 0.0)
	w.humans[0].position = Vector3(2.5, 0.0, 0.0)
	for _t in roundi(0.5 * SimClock.HZ):
		whirl.step(
			w.humans[0],
			w.ropes[0],
			w.tugs[0],
			false,
			w.rope_obstacles,
			w.solid_grid,
			SimClock.DT,
			false,
			null,
			w.pests
		)
		w.pests.flush_saves(w.autopilots)
		if w.pests.state[0] == PestSim.State.KO:
			break
	check_eq(w.pests.state[0], PestSim.State.KO, "Super Whirl KO'd pickpocket")
	check_near(w.pests.timer[0], PestSim.KO_TIME, 0.1, "KO lasts 5.0 s")
	check_eq(w.pests.kos[0], 1, "KO counted")
	check_eq(w.pests.saves[0], 1, "KO during WARN also awards Heroic Save")
	check_eq(w.autopilots[0].heroic_saves, 1, "human looks up grinning after spin KO save")
	check(not whirl.hard_hit, "bouncing off pest causes no hard_hit")
	check(whirl.fling_vel.x < 0.0, "human bounced back cleanly from pest")
	w.combos[0].step(w, SimClock.DT)
	check(w.combos[0].tricks.has(ComboSim.Trick.KNOCKOUT), "ComboSim scored KNOCKOUT")
	check(w.combos[0].tricks.has(ComboSim.Trick.HERO_SAVE), "ComboSim scored HEROIC SAVE")


func test_determinism_and_mission_suppression() -> void:
	var a := _make_world([_pickpocket(Vector3(3.5, 0.0, 0.0)), _pest_dog(Vector3(-4.0, 0.0, 2.0))])
	var b := _make_world([_pickpocket(Vector3(3.5, 0.0, 0.0)), _pest_dog(Vector3(-4.0, 0.0, 2.0))])
	var move: Array[InputFrame] = [InputFrame.make(Vector2(0.4, 0.2), EMPTY_INPUT)]
	for _t in 180:
		a.step(move)
		b.step(move)
	check_eq(a.state_hash(), b.state_hash(), "identical pest runs share exact state_hash")
	# first_walk.json (lessons=true) suppresses pests.
	var r := DataReader.new()
	var fw := MissionFiles.load_mission("res://data/missions/first_walk.json", r)
	check_eq(r.errors, [] as Array[String], "first_walk loads cleanly")
	var fw_m: Mission = fw[0]
	var fw_l: Layout = fw[1]
	var fw_world := SimWorld.new(1, 1, fw_l)
	check(fw_world.pests != null, "gracia_loop has pests in free walk")
	fw_world.start_mission(fw_m)
	check(fw_world.pests == null, "first_walk suppresses street pests")
	# Demo barri missions load with pests and valid pest goals.
	for path: String in [
		"res://data/missions/volta_de_gracia.json",
		"res://data/missions/gotic_back.json",
		"res://data/missions/barceloneta_back.json",
	]:
		var mr := DataReader.new()
		var got := MissionFiles.load_mission(path, mr)
		check_eq(mr.errors, [] as Array[String], "%s loads cleanly" % path)
		var mm: Mission = got[0]
		var ml: Layout = got[1]
		var mw := SimWorld.new(1, 1, ml)
		mw.start_mission(mm)
		check(mw.pests != null and mw.pests.size() == 4, "%s starts with 4 pests" % path)
