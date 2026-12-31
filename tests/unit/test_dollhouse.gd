extends TestCase
## 2.5D Dollhouse Cross-Section engine & stage unit tests (docs/specs/dollhouse.md):
## (a) upper-deck pole does not snag ground-floor leash (pole_bottom),
## (b) sloped awning interpolates Y and grants downhill slide_boost,
## (c) drop gravity fall_vel descends smoothly over multiple ticks & autopilot clamps edge drops,
## (d) side_lock camera locks yaw/pitch during whirl, zooms out, and frames vertical pairs,
## (e) dollhouse_gracia layout & mission load cleanly and pass LayoutAudit and LedgeAudit.

const LAYOUT_PATH := "res://data/layouts/dollhouse_gracia.json"
const MISSION_PATH := "res://data/missions/dollhouse_gracia.json"


func test_upper_deck_pole_does_not_snag_ground_floor_leash() -> void:
	var reg := LayoutFiles.load_registry(DataReader.new())
	var ground := Solid.make(
		"g0", reg.get_kind("ground"), "d", Vector3(0.0, -0.1, 0.0), Vector3(10.0, 0.1, 10.0)
	)
	var deck := Solid.make(
		"d1", reg.get_kind("deck"), "d", Vector3(0.0, 3.25, 0.0), Vector3(10.0, 0.1, 10.0)
	)
	# Pole standing on the upper deck at y = 3.35..6.05 directly over (0, 0).
	var upper_pole := Solid.make(
		"p1", reg.get_kind("lamppost"), "d", Vector3(0.0, 4.7, 0.0), Vector3(0.08, 1.35, 0.08)
	)
	var obs := RopeObstacles.from_solids([ground, deck, upper_pole])
	# Walk a taut ground-floor leash straight across (0, 0): must pass under with zero contacts.
	var low_rope := RopeSim.new()
	low_rope.reset(Vector3(-2.6, 0.35, -0.4), Vector3(2.6, 0.9, -0.4))
	for k in 120:
		var z := lerpf(-0.4, 0.6, float(k) / 119.0)
		low_rope.step(Vector3(-2.6, 0.35, z), Vector3(2.6, 0.9, z), obs)
	check_eq(low_rope.contacts, 0, "ground leash under upper-deck pole has zero contacts")
	var mid_low := low_rope.points[floori(RopeSim.N * 0.5)]
	check(mid_low.z > 0.3, "ground leash crossed under pole cleanly (z=%.2f)" % mid_low.z)
	# Same taut sweep on the upper deck MUST catch the upper pole.
	var hi_rope := RopeSim.new()
	hi_rope.reset(Vector3(-2.6, 3.7, -0.4), Vector3(2.6, 4.25, -0.4))
	for k in 120:
		var z := lerpf(-0.4, 0.6, float(k) / 119.0)
		hi_rope.step(Vector3(-2.6, 3.7, z), Vector3(2.6, 4.25, z), obs)
	check(hi_rope.contacts > 0, "upper-deck leash wraps the upper-deck pole")


func test_sloped_awning_interpolates_y_and_grants_downhill_slide_boost() -> void:
	var reg := LayoutFiles.load_registry(DataReader.new())
	var awning := Solid.make(
		"aw", reg.get_kind("deck"), "d", Vector3(15.0, 1.9, 10.0), Vector3(5.0, 0.1, 2.0)
	)
	awning.slope_axis = 1
	awning.slope_at0 = 3.35  # high end at x = 10
	awning.slope_at1 = 0.65  # low end at x = 20
	awning.slide_boost = 1.5
	awning.drop_ok = true
	var street := Solid.make(
		"st", reg.get_kind("ground"), "d", Vector3(15.0, 0.05, 10.0), Vector3(15.0, 0.1, 10.0)
	)
	var solids: Array[Solid] = [street, awning]
	var grid := SolidGrid.new(solids)
	var y_hi := Collide.floor_y(solids, Vector3(10.0, 3.35, 10.0), -1.0)
	var y_mid := Collide.floor_near(grid, Vector3(15.0, 2.05, 10.0), -1.0)
	var y_lo := Collide.floor_near(grid, Vector3(20.0, 0.7, 10.0), -1.0)
	check_near(y_hi, 3.35, 1e-4, "high end of sloped awning")
	check_near(y_mid, 2.0, 1e-4, "midpoint of sloped awning")
	check_near(y_lo, 0.65, 1e-4, "low end of sloped awning")
	# Standing underneath on street ignores the overhead awning and gets zero slide.
	check_near(
		Collide.floor_near(grid, Vector3(12.0, 0.15, 10.0), -1.0), 0.15, 1e-4, "under awning"
	)
	check_eq(Collide.slide_near(grid, Vector3(12.0, 0.15, 10.0)), Vector3.ZERO, "no slide under")
	# Standing on the awning grants downhill (+x) slide_boost.
	var slide := Collide.slide_near(grid, Vector3(15.0, 2.0, 10.0))
	check_near(slide.x, 1.5, 1e-4, "downhill slide boost along +x")
	check_near(slide.z, 0.0, 1e-4, "no lateral slide boost")
	# Dog standing still on the awning zips downhill smoothly.
	var dog := DogSim.new()
	dog.position = Vector3(11.0, 3.08, 10.0)
	for _t in 60:
		dog.collide(grid, SimClock.DT)
	check(dog.position.x > 11.6, "dog slid downhill (x=%.2f)" % dog.position.x)
	check(dog.position.y < 3.0, "dog descended along slope (y=%.2f)" % dog.position.y)


func test_drop_gravity_descends_smoothly_over_multiple_ticks_and_autopilot_clamps() -> void:
	var reg := LayoutFiles.load_registry(DataReader.new())
	var street := Solid.make(
		"st", reg.get_kind("ground"), "d", Vector3(0.0, 0.05, 0.0), Vector3(15.0, 0.1, 15.0)
	)
	var ledge := Solid.make(
		"lg", reg.get_kind("deck"), "d", Vector3(0.0, 3.25, 0.0), Vector3(3.0, 0.1, 3.0)
	)
	ledge.drop_ok = true
	var grid := SolidGrid.new([street, ledge])
	# Place dog just past the ledge edge at y = 3.35 over street at y = 0.15.
	var dog := DogSim.new()
	dog.position = Vector3(3.5, 3.35, 0.0)
	var mid_ticks := 0
	for _t in 180:
		dog.collide(grid, SimClock.DT)
		if dog.position.y > 0.2 and dog.position.y < 3.3:
			mid_ticks += 1
	check(mid_ticks >= 30, "drop took multiple ticks in midair (%d ticks)" % mid_ticks)
	check_near(dog.position.y, 0.15, 1e-4, "landed on street")
	check_near(dog.fall_vel, 0.0, 1e-6, "fall_vel reset on landing")
	# HumanAutopilot TURN must clamp rather than walking off the drop edge.
	var human := HumanSim.new()
	human.start(Vector3(2.95, 3.35, 0.0), [Vector3(0.0, 3.35, 0.0)])
	var ap := HumanAutopilot.new(SimRng.for_system(1, "test"))
	var obs := RopeObstacles.from_solids([street, ledge])
	ap.state = HumanAutopilot.State.TURN
	ap.state_t = 1.0
	ap._move_dir = Vector3.RIGHT
	for _t in 60:
		ap.step(human, obs, grid, false, SimClock.DT)
	check_near(human.position.y, 3.35, 0.05, "autopilot did not walk off drop edge")


func test_side_lock_camera_locks_yaw_pitch_on_whirl_and_frames_vertical_pairs() -> void:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(LAYOUT_PATH, r)
	check_eq(r.errors, [] as Array[String], "dollhouse layout loads")
	var world := SimWorld.new(1, 1, lay)
	var rig := CameraRig.new()
	rig.configure_side_lock(lay.camera_spec)
	check(rig.side_lock.active, "side_lock activated from layout.camera_spec")
	check_eq(rig.mode, CameraRig.Mode.SIDE, "mode set to SIDE")
	check_near(rig.fov_deg, 42.0, 1e-3, "telephoto FOV applied")
	rig.snap_world(world)
	var base_dist := rig.target_distance
	# Simulate active whirl around a Tier 1 pole.
	world.whirls[0].state = WhirlSim.State.WHIRLING
	world.whirls[0].pole_id = 0
	for _f in 60:
		rig.step_world(world, 1.0 / 60.0)
	check_near(rig.yaw, 0.0, 1e-4, "yaw stayed locked during whirl")
	check_near(rig.pitch_deg, 7.0, 0.5, "pitch stayed capped at ~7 deg during whirl")
	check(
		rig.target_distance > base_dist + 1.0,
		(
			"whirl zoomed distance out instead of pitching up (%.2f vs %.2f)"
			% [rig.target_distance, base_dist]
		)
	)
	# Vertically separated pair: _group_radius must grow with vertical separation.
	world.whirls[0].state = WhirlSim.State.IDLE
	world.dogs[0].position = Vector3(28.0, 0.15, 10.6)
	world.humans[0].position = Vector3(28.0, 9.75, 10.6)
	world.reset_leash(0)
	rig.snap_world(world)
	var tall_dist := rig.target_distance
	world.humans[0].position = Vector3(28.0, 0.15, 10.6)
	world.reset_leash(0)
	rig.snap_world(world)
	var flat_dist := rig.target_distance
	check(
		tall_dist > flat_dist + 1.0,
		"vertical pair zooms out to frame both tiers (%.2f vs %.2f)" % [tall_dist, flat_dist]
	)


func test_dollhouse_gracia_layout_and_mission_pass_audits() -> void:
	for id: String in ["dollhouse_gracia", "dollhouse_sagrada", "dollhouse_metro"]:
		var r := DataReader.new()
		var got := MissionFiles.load_mission(id, r)
		check_eq(r.errors, [] as Array[String], "%s loads without errors" % id)
		var m: Mission = got[0]
		var lay: Layout = got[1]
		check(m != null and lay != null, "%s mission and layout loaded" % id)
		check_eq(m.goals.size(), 5, "%s five mission goals resolved" % id)
		var built := GreyboxBuilder.build(lay)
		check_eq(LedgeAudit.problems(lay), [] as Array[String], "%s LedgeAudit clean" % id)
		check_eq(LayoutAudit.audit(lay, built), [] as Array[String], "%s LayoutAudit clean" % id)
		built.free()
