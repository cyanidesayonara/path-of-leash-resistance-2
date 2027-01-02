extends TestCase
## Human look-up beats and campaign phone-away arc (docs/specs/human-mood.md):
## Caught Red-Handed scold + break-frees, Good Dog moments + boost + slack,
## Heroic Save + combo tricks, cartoon phone-juggle + bollard clearance,
## campaign bond progression, determinism, and conditional write_state.

const STREET := "res://data/layouts/test_street.json"
const PLAZA := "res://data/layouts/placa_del_sol.json"


func _world(path := STREET, seed_val := 7) -> SimWorld:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(path, r)
	check_eq(r.errors, [] as Array[String], "layout %s loads" % path)
	return SimWorld.new(seed_val, 1, lay)


func _step_world(w: SimWorld, seconds: float, intent: InputFrame = null) -> void:
	var frame := intent if intent != null else InputFrame.new()
	for _t in roundi(seconds * SimClock.HZ):
		w.step([frame])


func _place_pair(w: SimWorld, dog_p: Vector3, human_p: Vector3) -> void:
	w.dogs[0].position = dog_p
	w.dogs[0].velocity = Vector3.ZERO
	w.humans[0].start(human_p, [human_p, human_p + Vector3(20.0, 0.0, 0.0)])
	w.humans[0].next = 1
	w.autopilots[0].enabled = false
	w.reset_leash(0)


func test_pristine_write_state_writes_zero_bytes() -> void:
	var m := HumanMoodSim.new()
	var buf := StreamPeerBuffer.new()
	m.write_state(buf)
	check_eq(buf.get_size(), 0, "pristine HumanMoodSim writes 0 bytes")
	m.bond = 0.5
	m.write_state(buf)
	check(buf.get_size() > 0, "non-pristine HumanMoodSim writes state bytes")


func test_scold_warn_then_scold_braces_and_restores_rope() -> void:
	var w := _world(STREET, 11)
	var bed: Solid = w.solids.filter(func(s: Solid) -> bool: return s.id == "bed_plaza")[0]
	var dog_p := Vector3(bed.center.x - 0.8, bed.center.y, bed.center.z)
	var human_p := Vector3(bed.center.x - 3.5, bed.center.y, bed.center.z)
	_place_pair(w, dog_p, human_p)
	var base_rest := w.ropes[0].rest
	var ap := w.autopilots[0]
	# Dog starts digging at the flower bed while human is within 5.5 m.
	var dig := InputFrame.make(Vector2.ZERO, InputFrame.Act.DIG)
	w.step([dig])
	check_eq(ap.mood.beat, HumanMoodSim.Beat.SCOLD_WARN, "entered SCOLD_WARN")
	check_eq(CapsuleView.callout_of(ap), "Wait...", "scold warn callout")
	# Advance past 0.4 s telegraph into SCOLD.
	_step_world(w, HumanMoodSim.SCOLD_WARN_TIME + 0.1)
	check_eq(ap.mood.beat, HumanMoodSim.Beat.SCOLD, "entered SCOLD")
	check_eq(ap.mood.scolds, 1, "counted 1 scold")
	check_eq(CapsuleView.callout_of(ap), "Hey! No!", "scold callout at bond 0")
	check_near(w.tugs[0].scold_mass, HumanMoodSim.SCOLD_MASS_LO, 1e-3, "braced mass at bond 0")
	_step_world(w, 0.5)
	var target := ap.mood.scold_rest(base_rest)
	check(w.ropes[0].rest < base_rest - 0.2, "rope shortened during scold")
	check(w.ropes[0].rest >= target - 0.01, "rope stayed above scold target")
	# Let scold finish naturally.
	_step_world(w, HumanMoodSim.SCOLD_TIME_LO + 0.2)
	check_eq(ap.mood.beat, HumanMoodSim.Beat.NONE, "exited SCOLD")
	check_near(w.ropes[0].rest, base_rest, 1e-4, "rope.rest cleanly restored on exit")
	check_eq(ap.bumps, 0, "scold never bumps")
	check_eq(ap.falls, 0, "scold never falls")
	check(not ap.phone_broken, "scold never cracks phone")
	check(ap.mood.scold_cd > 5.0, "scold cooldown active after exit")


func test_scold_breaks_early_on_plant_immovable_and_pole_wrap() -> void:
	# 1. Hold PLANT for 0.45 s breaks scold early.
	var w := _world(STREET, 12)
	var bed: Solid = w.solids.filter(func(s: Solid) -> bool: return s.id == "bed_plaza")[0]
	_place_pair(w, bed.center + Vector3(-0.8, 0.0, 0.0), bed.center + Vector3(-3.2, 0.0, 0.0))
	var base_rest := w.ropes[0].rest
	w.step([InputFrame.make(Vector2.ZERO, InputFrame.Act.DIG)])
	_step_world(w, HumanMoodSim.SCOLD_WARN_TIME + 0.15)
	check_eq(w.autopilots[0].mood.beat, HumanMoodSim.Beat.SCOLD, "in SCOLD before plant")
	var plant := InputFrame.make(Vector2.ZERO, InputFrame.Act.PLANT)
	_step_world(w, 0.2, plant)
	check_eq(w.autopilots[0].mood.beat, HumanMoodSim.Beat.SCOLD, "still scolding at 0.2 s plant")
	_step_world(w, 0.3, plant)
	check_eq(w.autopilots[0].mood.beat, HumanMoodSim.Beat.NONE, "0.45 s plant broke scold")
	check_near(w.ropes[0].rest, base_rest, 1e-4, "restored rope.rest after plant break")

	# 2. Immovable dog breaks scold instantly.
	w = _world(STREET, 13)
	bed = w.solids.filter(func(s: Solid) -> bool: return s.id == "bed_plaza")[0]
	_place_pair(w, bed.center + Vector3(-0.8, 0.0, 0.0), bed.center + Vector3(-3.2, 0.0, 0.0))
	w.dogs[0].holds = true
	w.step([InputFrame.make(Vector2.ZERO, InputFrame.Act.DIG)])
	_step_world(w, HumanMoodSim.SCOLD_WARN_TIME + 0.1)
	check_eq(w.autopilots[0].mood.beat, HumanMoodSim.Beat.SCOLD, "in SCOLD before immovable plant")
	w.step([plant])
	check_eq(w.autopilots[0].mood.beat, HumanMoodSim.Beat.NONE, "immovable plant broke instantly")

	# 3. Wrapping a pole breaks scold immediately.
	w = _world(STREET, 14)
	bed = w.solids.filter(func(s: Solid) -> bool: return s.id == "bed_plaza")[0]
	_place_pair(w, bed.center + Vector3(-0.8, 0.0, 0.0), bed.center + Vector3(-3.2, 0.0, 0.0))
	base_rest = w.ropes[0].rest
	w.step([InputFrame.make(Vector2.ZERO, InputFrame.Act.DIG)])
	_step_world(w, HumanMoodSim.SCOLD_WARN_TIME + 0.1)
	check_eq(w.autopilots[0].mood.beat, HumanMoodSim.Beat.SCOLD, "in SCOLD before pole wrap")
	w.ropes[0].contacts = 1
	w.ropes[0].nearest_pole = 0
	w.autopilots[0].mood.step_pair(w, 0, InputFrame.new(), SimClock.DT)
	check_eq(w.autopilots[0].mood.beat, HumanMoodSim.Beat.NONE, "pole wrap broke scold")
	check_near(w.ropes[0].rest, base_rest, 1e-4, "restored rope.rest after pole break")


func test_good_dog_moment_boost_slack_combo_and_once_per_spot() -> void:
	var w := _world(PLAZA, 15)
	var ap := w.autopilots[0]
	ap.mood.add_musician("musician_busker", Vector3(20.0, 0.15, 20.0))
	_place_pair(w, Vector3(19.0, 0.15, 20.0), Vector3(21.0, 0.15, 20.0))
	var start_pos := w.humans[0].position
	w.step([InputFrame.new()])
	check_eq(ap.mood.beat, HumanMoodSim.Beat.GOOD_DOG, "musician triggered GOOD_DOG")
	check_eq(ap.mood.good_kind, HumanMoodSim.GoodKind.MUSICIAN, "kind is MUSICIAN")
	check_eq(ap.mood.good_dogs, 1, "good_dogs incremented")
	check(ap.mood.phone_pocketed(), "phone pocketed during GOOD_DOG")
	check_eq(CapsuleView.callout_of(ap), "Oh! Good dog!", "good dog callout")
	check_near(w.dogs[0].boost, HumanMoodSim.GOOD_BOOST_LO, 1e-3, "dog boost applied")
	check_near(w.tugs[0].slack_mult, HumanMoodSim.SLACK_MULT, 1e-3, "slack leash active")
	check_eq(w.combos[0].points, 150, "ComboSim awarded GOOD_DOG 150 pts")
	# Human stays paused during GOOD_PAUSE_TIME (1.6 s).
	_step_world(w, 0.8)
	check_vec_near(w.humans[0].position, start_pos, 0.05, "human paused during GOOD_PAUSE_TIME")
	# Wait until GOOD_DOG finishes and verify the same spot does not re-trigger.
	_step_world(w, HumanMoodSim.GOOD_TIME_LO + 0.2)
	check_eq(ap.mood.beat, HumanMoodSim.Beat.NONE, "GOOD_DOG finished")
	check_near(w.dogs[0].boost, 1.0, 1e-3, "boost cleared after beat")
	check_near(w.tugs[0].slack_mult, 1.0, 1e-3, "slack cleared after beat")
	_place_pair(w, Vector3(19.0, 0.15, 20.0), Vector3(21.0, 0.15, 20.0))
	w.step([InputFrame.new()])
	check_eq(ap.mood.good_dogs, 1, "same spot does not re-trigger")


func test_good_dog_triggers_for_landmark_bakery_and_friendly_npc_dog() -> void:
	# Landmark (fountain).
	var w := _world(STREET, 16)
	var ap := w.autopilots[0]
	var r0 := DataReader.new()
	var reg0 := LayoutFiles.load_registry(r0)
	var lm := Solid.make(
		"test_fountain",
		reg0.get_kind("fountain"),
		"test_street",
		Vector3(24.0, 0.6, 0.0),
		Vector3(1.2, 0.6, 1.2)
	)
	w.solids.append(lm)
	_place_pair(w, lm.center + Vector3(3.0, 0.0, 0.0), lm.center + Vector3(2.0, 0.0, 0.0))
	w.step([InputFrame.new()])
	check_eq(ap.mood.beat, HumanMoodSim.Beat.GOOD_DOG, "landmark triggered GOOD_DOG")
	check_eq(ap.mood.good_kind, HumanMoodSim.GoodKind.LANDMARK, "kind is LANDMARK")

	# Friendly NPC walker dog.
	var w2 := _world(PLAZA, 17)
	var ap2 := w2.autopilots[0]
	check(w2.crowd != null, "placa_del_sol has crowd")
	var walker_idx := -1
	for wi in w2.crowd.pos.size():
		if w2.crowd.is_walker[wi] == 1:
			walker_idx = wi
			break
	check(walker_idx >= 0, "crowd has an NPC dog walker")
	var npc_dog := w2.crowd.dog_pos[walker_idx]
	_place_pair(w2, npc_dog + Vector3(2.5, 0.0, 0.0), npc_dog + Vector3(1.2, 0.0, 0.0))
	w2.step([InputFrame.new()])
	check_eq(ap2.mood.beat, HumanMoodSim.Beat.GOOD_DOG, "NPC dog triggered GOOD_DOG")
	check_eq(ap2.mood.good_kind, HumanMoodSim.GoodKind.FRIENDLY_DOG, "kind is FRIENDLY_DOG")

	# Bakery spice_stall.
	var w3 := _world(STREET, 18)
	var r := DataReader.new()
	var reg := LayoutFiles.load_registry(r)
	var bakery := Solid.make(
		"test_bakery",
		reg.get_kind("spice_stall"),
		"test_street",
		Vector3(30.0, 1.3, 0.0),
		Vector3(1.3, 1.3, 0.75)
	)
	bakery.variant = "bakery"
	w3.solids.append(bakery)
	_place_pair(w3, Vector3(27.0, 0.15, 0.0), Vector3(28.0, 0.15, 0.0))
	w3.step([InputFrame.new()])
	check_eq(w3.autopilots[0].mood.beat, HumanMoodSim.Beat.GOOD_DOG, "bakery triggered GOOD_DOG")
	check_eq(w3.autopilots[0].mood.good_kind, HumanMoodSim.GoodKind.BAKERY, "kind is BAKERY")


func test_hero_save_forwarding_delays_events_and_awards_combo() -> void:
	var w := _world(STREET, 19)
	_place_pair(w, Vector3(12.0, 0.15, 0.0), Vector3(10.0, 0.15, 0.0))
	var ap := w.autopilots[0]
	var before_timer := ap.event_timer
	ap.trigger_hero_save(Vector3(14.0, 0.15, 0.0))
	w.step([InputFrame.new()])
	check_eq(ap.mood.beat, HumanMoodSim.Beat.HERO_SAVE, "entered HERO_SAVE via forwarding hook")
	check_eq(ap.mood.hero_saves, 1, "hero_saves incremented")
	check_eq(CapsuleView.callout_of(ap), "You caught them! Good dog!", "hero save callout")
	check(
		ap.event_timer >= before_timer + HumanMoodSim.HERO_EVENT_DELAY - 0.1,
		"event_timer delayed by +6.0 s"
	)
	check(w.dogs[0].boost > 1.2, "hero save boosts dog speed")
	check_near(w.tugs[0].slack_mult, HumanMoodSim.SLACK_MULT, 1e-3, "hero save gives slack leash")
	check_eq(w.combos[0].points, 500, "ComboSim awarded HERO_SAVE 500 pts")


func test_phone_juggle_raises_hand_and_clears_low_bollard_in_rope_sim() -> void:
	var w := _world(STREET, 20)
	var ap := w.autopilots[0]
	var h := w.humans[0]
	# Find bollard_1 on test_street (top around 0.90 m above sidewalk).
	var bollard: Solid = w.solids.filter(func(s: Solid) -> bool: return s.id == "bollard_1")[0]
	var bx := bollard.center.x
	var bz := bollard.center.z
	var y := bollard.bottom()
	_place_pair(w, Vector3(bx + 1.5, y, bz), Vector3(bx - 1.5, y, bz))
	var normal_hand_y := h.hand().y
	check_near(normal_hand_y, y + HumanSim.HAND_HEIGHT, 0.02, "normal hand at 0.90 m above feet")
	# Trigger hauled stumble -> phone juggle.
	ap.stumble_to(h, w.dogs[0].position, HumanAutopilot.HAUL_LURCH)
	w.step([InputFrame.new()])
	check(ap.mood.is_juggling(), "hauled stumble triggered phone juggle")
	check_eq(CapsuleView.callout_of(ap), "Whoa, my phone!", "juggle callout")
	check_near(h.juggle_up, HumanMoodSim.JUGGLE_HAND_UP, 1e-4, "juggle_up set to 0.55 m")
	check_near(
		h.hand().y,
		y + HumanSim.HAND_HEIGHT + HumanMoodSim.JUGGLE_HAND_UP,
		0.02,
		"hand raised from 0.90 m to 1.45 m"
	)
	# Step RopeSim across the low bollard while hand is raised: rope clears top!
	var rope := RopeSim.new()
	var dog_end := Vector3(bx + 0.5, y + 1.1, bz)
	var hand_end := Vector3(bx - 0.5, h.hand().y, bz)
	rope.reset(dog_end, hand_end)
	for _t in 10:
		rope.step(dog_end, hand_end, w.rope_obstacles)
	check_eq(rope.contacts, 0, "raised juggle rope clears low 0.90 m bollard natively in RopeSim")
	# Let juggle expire and verify hand returns to normal + cooldown activates.
	_step_world(w, HumanMoodSim.JUGGLE_TIME + 0.1)
	check(not ap.mood.is_juggling(), "juggle ended")
	check_near(h.juggle_up, 0.0, 1e-4, "juggle_up returned to 0")
	check(ap.mood.juggle_cd > 1.0, "juggle cooldown active")


func test_bond_scaling_and_session_humans_bond_of() -> void:
	var lo := HumanMoodSim.new()
	lo.bond = 0.0
	var hi := HumanMoodSim.new()
	hi.bond = 1.0
	check_near(lo.scold_duration(), 2.2, 1e-4, "scold duration at bond 0")
	check_near(hi.scold_duration(), 1.3, 1e-4, "scold duration at bond 1")
	check_near(lo.scold_mass(), 10.0, 1e-4, "scold mass at bond 0")
	check_near(hi.scold_mass(), 6.5, 1e-4, "scold mass at bond 1")
	check_near(lo.scold_rest(5.0), 3.6, 1e-4, "scold rest at bond 0")
	check_near(hi.scold_rest(5.0), 4.2, 1e-4, "scold rest at bond 1")
	check_near(lo.scold_rest(2.0), 1.8, 1e-4, "scold rest clamped to 1.8 m floor")
	check_near(lo.good_duration(), 4.2, 1e-4, "good dog duration at bond 0")
	check_near(hi.good_duration(), 6.5, 1e-4, "good dog duration at bond 1")
	check_near(lo.good_boost(), 1.20, 1e-4, "good dog boost at bond 0")
	check_near(hi.good_boost(), 1.26, 1e-4, "good dog boost at bond 1")
	check_near(lo.hero_duration(), 3.2, 1e-4, "hero save duration at bond 0")
	check_near(hi.hero_duration(), 4.8, 1e-4, "hero save duration at bond 1")

	# High bond softens scold callout.
	var ap := HumanAutopilot.new()
	ap.mood.beat = HumanMoodSim.Beat.SCOLD
	ap.mood.bond = 0.8
	check_eq(CapsuleView.callout_of(ap), "Hey, easy, buddy!", "softened scold callout at high bond")

	# SessionHumans.bond_of progression.
	var net := Progression.load_network()
	var save := SaveProgress.new()
	check_near(SessionHumans.bond_of(save, net), 0.0, 1e-4, "fresh save has bond 0.0")
	# Stamp Gracia (core walks only, no llista core).
	var gracia_core: Array[String] = net.barris["gracia"]["core"]
	for walk in gracia_core:
		save.record_walk(walk, 3)
	var mid := SessionHumans.bond_of(save, net)
	check(mid > 0.0 and mid < 1.0, "one stamped barri gives intermediate bond (%.3f)" % mid)
	# Stamp every barri.
	for id: String in net.barris:
		var core: Array[String] = net.barris[id]["core"]
		for walk in core:
			save.record_walk(walk, 3)
	save.llista = net.all_items_met()
	check_near(SessionHumans.bond_of(save, net), 1.0, 1e-4, "all stamped barris give bond 1.0")


func test_determinism_and_state_hash_across_beats() -> void:
	var a := _world(STREET, 21)
	var b := _world(STREET, 21)
	a.autopilots[0].mood.bond = 0.5
	b.autopilots[0].mood.bond = 0.5
	_place_pair(a, Vector3(12.0, 0.15, 0.0), Vector3(10.0, 0.15, 0.0))
	_place_pair(b, Vector3(12.0, 0.15, 0.0), Vector3(10.0, 0.15, 0.0))
	a.autopilots[0].trigger_hero_save(Vector3(14.0, 0.15, 0.0))
	b.autopilots[0].trigger_hero_save(Vector3(14.0, 0.15, 0.0))
	_step_world(a, 1.5, InputFrame.make(Vector2(1.0, 0.0), InputFrame.Act.SPRINT))
	_step_world(b, 1.5, InputFrame.make(Vector2(1.0, 0.0), InputFrame.Act.SPRINT))
	check_eq(a.state_hash(), b.state_hash(), "identical mood runs produce identical hashes")
	a.autopilots[0].mood.bond = 0.9
	check(a.state_hash() != b.state_hash(), "different bond changes state hash")


func test_look_up_pose_bond_shift_and_phone_hiding() -> void:
	var b0 := HumanBody.new()
	b0.build(HumanLook.usual(0), 0)
	b0.look_up.bond = 0.0
	var b1 := HumanBody.new()
	b1.build(HumanLook.usual(0), 0)
	b1.look_up.bond = 1.0
	for _t in 90:
		b0.tick(1.0 / 60.0)
		b1.tick(1.0 / 60.0)
	check(b1.phone.position.y < b0.phone.position.y - 0.05, "bond=1 holds phone lower")
	check(b1.look_up.phone_hidden(HumanBody.Mood.HERO_SAVE), "HERO_SAVE pockets phone")
	check(not b1.look_up.phone_hidden(HumanBody.Mood.SCOLD), "SCOLD keeps phone visible")
	b0.free()
	b1.free()
