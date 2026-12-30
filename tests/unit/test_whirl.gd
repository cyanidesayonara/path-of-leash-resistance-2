extends TestCase
## WhirlSim alone (docs/specs/whirl.md): arming, orbiting, fling speed and
## free_slip, timeout safety, cooldown, and write_state coverage.


func test_coiled_pole_with_tension_arms_whirls_flings_and_cools_down() -> void:
	var pole := _pole("lamp", Vector3.ZERO, 0.08)
	var obs := RopeObstacles.from_solids([pole])
	var empty_solids := SolidGrid.new()
	var whirl := WhirlSim.new()
	var human := HumanSim.new()
	var rope := RopeSim.new()
	var tug := TugSim.new()
	human.start(Vector3(-0.8, 0.0, 0.0), [] as Array[Vector3])
	rope.reset(Vector3(3.0, 0.35, 0.0), human.hand())
	# Mock a wound pole with sustained tension and a straining dog.
	rope.nearest_pole = 0
	rope.nearest_pole_coil = TAU * 1.5
	tug.tension = 20.0
	var saw_whirl := false
	var saw_flung := false
	var saw_cool := false
	var peak_speed := 0.0
	var was_super := false
	var slip_on_fling := 0.0
	for _t in roundi(6.0 * SimClock.HZ):
		whirl.step(human, rope, tug, true, obs, empty_solids, SimClock.DT)
		if whirl.state == WhirlSim.State.WHIRLING:
			saw_whirl = true
			check(rope.whirl, "rope.whirl set while whirling")
			var dist := Vector2(human.position.x, human.position.z).length()
			check(dist >= 0.08 + HumanSim.RADIUS - 0.02, "orbits outside pole (%.2f)" % dist)
		elif whirl.state == WhirlSim.State.FLUNG and not saw_flung:
			saw_flung = true
			peak_speed = whirl.fling_vel.length()
			was_super = whirl.super_spin
			slip_on_fling = rope.free_slip
			check(not rope.whirl, "rope.whirl cleared on fling")
		elif whirl.state == WhirlSim.State.COOLDOWN:
			saw_cool = true
		elif saw_cool and whirl.state == WhirlSim.State.IDLE:
			break
	check(saw_whirl, "entered WHIRLING")
	check(saw_flung, "launched into FLUNG")
	check(saw_cool, "entered COOLDOWN")
	check_eq(whirl.state, WhirlSim.State.IDLE, "returned to IDLE after cooldown")
	var max_speed := WhirlSim.SUPER_FLING_MAX if was_super else WhirlSim.FLING_MAX
	check(
		peak_speed >= WhirlSim.FLING_MIN - 0.1 and peak_speed <= max_speed + 0.1,
		"fling speed in spec range (%.2f m/s)" % peak_speed
	)
	check(slip_on_fling >= WhirlSim.FREE_SLIP_TIME - 0.05, "free_slip set on fling")


func test_whirl_timeout_always_ends_in_fling() -> void:
	var pole := _pole("lamp", Vector3.ZERO, 0.08)
	var obs := RopeObstacles.from_solids([pole])
	var whirl := WhirlSim.new()
	var human := HumanSim.new()
	var rope := RopeSim.new()
	var tug := TugSim.new()
	human.start(Vector3(-0.8, 0.0, 0.0), [] as Array[Vector3])
	rope.reset(Vector3(3.0, 0.35, 0.0), human.hand())
	whirl.state = WhirlSim.State.WHIRLING
	whirl.pole_id = 0
	whirl.pole_center = Vector2.ZERO
	whirl.orbit_r = WhirlSim.ORBIT_RADIUS
	whirl.turn_budget = 999.0  # force timeout instead of turn budget
	whirl.omega = 0.5
	for _t in roundi((WhirlSim.WHIRL_TIMEOUT + 0.1) * SimClock.HZ):
		whirl.step(human, rope, tug, true, obs, SolidGrid.new(), SimClock.DT)
		if whirl.state == WhirlSim.State.FLUNG:
			break
	check_eq(whirl.state, WhirlSim.State.FLUNG, "timeout forces fling")


func test_thick_pole_uses_clear_orbit_and_cooldown_blocks_rearm() -> void:
	var tree := _pole("tree", Vector3.ZERO, 0.35)
	var obs := RopeObstacles.from_solids([tree])
	var whirl := WhirlSim.new()
	var human := HumanSim.new()
	var rope := RopeSim.new()
	var tug := TugSim.new()
	human.start(Vector3(-1.0, 0.0, 0.0), [] as Array[Vector3])
	rope.reset(Vector3(3.0, 0.35, 0.0), human.hand())
	rope.nearest_pole = 0
	rope.nearest_pole_coil = -TAU * 1.5
	tug.tension = 20.0
	for _t in roundi((WhirlSim.ARM_TIME + 0.05) * SimClock.HZ):
		whirl.step(human, rope, tug, true, obs, SolidGrid.new(), SimClock.DT)
	check_eq(whirl.state, WhirlSim.State.WHIRLING, "armed on negative coil")
	check_near(whirl.spin_dir, 1.0, 1e-6, "negative coil unwinds in +1 direction")
	check(
		whirl.orbit_r >= 0.35 + HumanSim.RADIUS + WhirlSim.ORBIT_PAD - 1e-4,
		"thick pole expands orbit radius (%.2f)" % whirl.orbit_r
	)
	# Force COOLDOWN and verify sustained coil + tension does not re-arm early.
	whirl.state = WhirlSim.State.COOLDOWN
	whirl.timer = 0.0
	tug.tension = 20.0
	for _t in roundi(0.5 * SimClock.HZ):
		whirl.step(human, rope, tug, true, obs, SolidGrid.new(), SimClock.DT)
	check_eq(whirl.state, WhirlSim.State.COOLDOWN, "cooldown blocks early re-arm")


## Soak seed 14, one pair, tick 6721: a whirl armed during a yank kept the
## yank's eased reel, and the next tug step made it the leash's length.
func test_whirl_armed_mid_yank_gives_the_reel_back() -> void:
	var pole := _pole("lamp", Vector3.ZERO, 0.08)
	var obs := RopeObstacles.from_solids([pole])
	var whirl := WhirlSim.new()
	var human := HumanSim.new()
	var rope := RopeSim.new()
	var tug := TugSim.new()
	human.start(Vector3(-0.8, 0.0, 0.0), [] as Array[Vector3])
	rope.reset(Vector3(3.0, 0.35, 0.0), human.hand())
	rope.nearest_pole = 0
	rope.nearest_pole_coil = TAU * 1.5
	tug.state = TugSim.Conv.YANK
	tug.base_rest = RopeSim.REST
	rope.rest = RopeSim.REST * TugSim.YANK_SHORTEN
	tug.tension = 20.0
	for _t in roundi((WhirlSim.ARM_TIME + 0.05) * SimClock.HZ):
		whirl.step(human, rope, tug, true, obs, SolidGrid.new(), SimClock.DT)
	check_eq(whirl.state, WhirlSim.State.WHIRLING, "armed during the yank")
	check_near(rope.rest, RopeSim.REST, 1e-9, "the reel is back")
	check_near(tug.base_rest, RopeSim.REST, 1e-9, "and the tug keeps it")


func test_a_coil_pulled_taut_without_the_dog_straining_never_arms() -> void:
	var pole := _pole("lamp", Vector3.ZERO, 0.08)
	var obs := RopeObstacles.from_solids([pole])
	var whirl := WhirlSim.new()
	var human := HumanSim.new()
	var rope := RopeSim.new()
	var tug := TugSim.new()
	human.start(Vector3(-0.8, 0.0, 0.0), [] as Array[Vector3])
	rope.reset(Vector3(3.0, 0.35, 0.0), human.hand())
	rope.nearest_pole = 0
	rope.nearest_pole_coil = TAU * 2.0
	tug.tension = TugSim.TENSION_CAP
	for _t in roundi(2.0 * SimClock.HZ):
		whirl.step(human, rope, tug, false, obs, SolidGrid.new(), SimClock.DT)
	check_eq(whirl.state, WhirlSim.State.IDLE, "two turns at the cap, dog not pulling: idle")
	for _t in roundi((WhirlSim.ARM_TIME - 0.1) * SimClock.HZ):
		whirl.step(human, rope, tug, true, obs, SolidGrid.new(), SimClock.DT)
	check_eq(whirl.state, WhirlSim.State.IDLE, "a strain shorter than ARM_TIME: idle")
	for _t in roundi(0.2 * SimClock.HZ):
		whirl.step(human, rope, tug, true, obs, SolidGrid.new(), SimClock.DT)
	check_eq(whirl.state, WhirlSim.State.WHIRLING, "held past ARM_TIME: whirling")


func test_a_light_wrap_or_a_soft_pull_never_arms() -> void:
	var pole := _pole("lamp", Vector3.ZERO, 0.08)
	var obs := RopeObstacles.from_solids([pole])
	var light := WhirlSim.ARM_TURNS - 0.15
	var soft := WhirlSim.ARM_TENSION - 1.0
	for case: Vector2 in [Vector2(light, TugSim.TENSION_CAP), Vector2(2.0, soft)]:
		var whirl := WhirlSim.new()
		var human := HumanSim.new()
		var rope := RopeSim.new()
		var tug := TugSim.new()
		human.start(Vector3(-0.8, 0.0, 0.0), [] as Array[Vector3])
		rope.reset(Vector3(3.0, 0.35, 0.0), human.hand())
		rope.nearest_pole = 0
		rope.nearest_pole_coil = TAU * case.x
		tug.tension = case.y
		for _t in roundi(2.0 * SimClock.HZ):
			whirl.step(human, rope, tug, true, obs, SolidGrid.new(), SimClock.DT)
		check_eq(whirl.state, WhirlSim.State.IDLE, "%.1f turns at %.1f: idle" % [case.x, case.y])


func test_the_dog_strains_only_pulling_away_from_her_rope() -> void:
	var dog := DogSim.new()
	dog.position = Vector3.ZERO
	var rope := RopeSim.new()
	rope.reset(dog.collar(), Vector3(4.0, 0.9, 0.0))
	check(
		WhirlSim.dog_strains(dog, InputFrame.make(Vector2(-1.0, 0.0)), rope),
		"away from it: strains"
	)
	check(
		WhirlSim.dog_strains(dog, InputFrame.make(Vector2(-0.6, 0.6)), rope),
		"45 degrees off away: strains"
	)
	check(
		not WhirlSim.dog_strains(dog, InputFrame.make(Vector2(1.0, 0.0)), rope),
		"towards her human: no"
	)
	check(not WhirlSim.dog_strains(dog, InputFrame.make(Vector2(0.0, 1.0)), rope), "sideways: no")
	check(not WhirlSim.dog_strains(dog, InputFrame.make(Vector2(-0.4, 0.0)), rope), "a dawdle: no")
	check(not WhirlSim.dog_strains(dog, InputFrame.make(Vector2.ZERO), rope), "standing: no")
	dog.planted = true
	check(
		not WhirlSim.dog_strains(dog, InputFrame.make(Vector2(-1.0, 0.0)), rope),
		"planted: she holds, the human pulls"
	)


## On a wound post the rope leaves the collar towards the post, not towards
## the human: straining is away from that first stretch.
func test_the_dog_strains_against_where_the_rope_leaves_her() -> void:
	var dog := DogSim.new()
	dog.position = Vector3.ZERO
	var rope := RopeSim.new()
	rope.reset(dog.collar(), Vector3(4.0, 0.9, 0.0))
	var collar := dog.collar()
	for k in range(1, 4):
		rope.points[k] = collar + Vector3(0.0, 0.0, -0.2 * k)
	check(
		WhirlSim.dog_strains(dog, InputFrame.make(Vector2(0.0, 1.0)), rope),
		"rope leaves north, she moves south: strains"
	)
	check(
		not WhirlSim.dog_strains(dog, InputFrame.make(Vector2(-1.0, 0.0)), rope),
		"away from the human but across her rope: no"
	)


func test_a_pull_that_eases_off_a_little_keeps_arming() -> void:
	var pole := _pole("lamp", Vector3.ZERO, 0.08)
	var obs := RopeObstacles.from_solids([pole])
	var whirl := WhirlSim.new()
	var human := HumanSim.new()
	var rope := RopeSim.new()
	var tug := TugSim.new()
	human.start(Vector3(-0.8, 0.0, 0.0), [] as Array[Vector3])
	rope.reset(Vector3(3.0, 0.35, 0.0), human.hand())
	rope.nearest_pole = 0
	rope.nearest_pole_coil = TAU * 1.5
	var between := (WhirlSim.ARM_TENSION + WhirlSim.ARM_TENSION_HOLD) * 0.5
	tug.tension = between
	for _t in roundi(1.0 * SimClock.HZ):
		whirl.step(human, rope, tug, true, obs, SolidGrid.new(), SimClock.DT)
	check_eq(whirl.state, WhirlSim.State.IDLE, "a pull that never got hard does not start arming")
	tug.tension = WhirlSim.ARM_TENSION
	whirl.step(human, rope, tug, true, obs, SolidGrid.new(), SimClock.DT)
	tug.tension = between
	for _t in roundi(WhirlSim.ARM_TIME * SimClock.HZ):
		whirl.step(human, rope, tug, true, obs, SolidGrid.new(), SimClock.DT)
	check_eq(
		whirl.state, WhirlSim.State.WHIRLING, "a hard pull easing to %.1f still arms" % between
	)


func test_whirl_state_covers_every_field() -> void:
	var a := WhirlSim.new()
	var b := WhirlSim.new()
	check_eq(_state(a), _state(b), "identical whirls, identical bytes")
	var base := _state(a)
	var changes: Dictionary[String, Callable] = {
		"state": func(w: WhirlSim) -> void: w.state = WhirlSim.State.WHIRLING,
		"arm_timer": func(w: WhirlSim) -> void: w.arm_timer = 0.1,
		"timer": func(w: WhirlSim) -> void: w.timer = 0.5,
		"pole_id": func(w: WhirlSim) -> void: w.pole_id = 3,
		"pole_center": func(w: WhirlSim) -> void: w.pole_center = Vector2(1.0, 2.0),
		"orbit_r": func(w: WhirlSim) -> void: w.orbit_r = 0.8,
		"angle": func(w: WhirlSim) -> void: w.angle = 1.2,
		"spin_dir": func(w: WhirlSim) -> void: w.spin_dir = -1.0,
		"omega": func(w: WhirlSim) -> void: w.omega = 10.0,
		"turn_budget": func(w: WhirlSim) -> void: w.turn_budget = 2.0,
		"turns_done": func(w: WhirlSim) -> void: w.turns_done = 0.5,
		"fling_vel": func(w: WhirlSim) -> void: w.fling_vel = Vector3(5.0, 0.0, 2.0),
		"super_spin": func(w: WhirlSim) -> void: w.super_spin = true,
		"spin_angle": func(w: WhirlSim) -> void: w.spin_angle = 3.2,
		"hit_boss": func(w: WhirlSim) -> void: w.hit_boss = true,
		"aim_snapped": func(w: WhirlSim) -> void: w.aim_snapped = true,
		"release_held": func(w: WhirlSim) -> void: w.release_held = true,
	}
	for field: String in changes:
		var c := WhirlSim.new()
		changes[field].call(c)
		check(_state(c) != base, "%s is in write_state" % field)


func _state(w: WhirlSim) -> PackedByteArray:
	var buf := StreamPeerBuffer.new()
	w.write_state(buf)
	return buf.data_array


func test_hammer_throw_release_launches_early_along_aim_heading() -> void:
	var pole := _pole("lamp", Vector3.ZERO, 0.08)
	var obs := RopeObstacles.from_solids([pole])
	var whirl := WhirlSim.new()
	var human := HumanSim.new()
	var rope := RopeSim.new()
	var tug := TugSim.new()
	human.start(Vector3(-0.8, 0.0, 0.0), [] as Array[Vector3])
	rope.reset(Vector3(3.0, 0.35, 0.0), human.hand())
	whirl.state = WhirlSim.State.WHIRLING
	whirl.pole_id = 0
	whirl.pole_center = Vector2.ZERO
	whirl.orbit_r = WhirlSim.ORBIT_RADIUS
	whirl.turn_budget = 2.5
	whirl.omega = WhirlSim.OMEGA_START
	# Before MIN_RELEASE_TURNS, holding or tapping Plant does not launch yet.
	whirl.step(human, rope, tug, true, obs, SolidGrid.new(), SimClock.DT, true)
	check_eq(whirl.state, WhirlSim.State.WHIRLING, "holds before MIN_RELEASE_TURNS")
	# Keeping Plant held across MIN_RELEASE_TURNS does not abort the whirl.
	while whirl.turns_done < WhirlSim.MIN_RELEASE_TURNS + 0.05:
		whirl.step(human, rope, tug, true, obs, SolidGrid.new(), SimClock.DT, true)
	check_eq(whirl.state, WhirlSim.State.WHIRLING, "holding Plant continuously does not launch")
	# Release Plant, then tap fresh to launch along aim_heading.
	whirl.step(human, rope, tug, true, obs, SolidGrid.new(), SimClock.DT, false)
	var expected_dir := whirl.aim_heading()
	whirl.step(human, rope, tug, true, obs, SolidGrid.new(), SimClock.DT, true)
	check_eq(whirl.state, WhirlSim.State.FLUNG, "fresh Plant tap launches early")
	check(not whirl.super_spin, "early release before SUPER_TURNS is a normal fling")
	var got_dir := Vector2(whirl.fling_vel.x, whirl.fling_vel.z).normalized()
	check(got_dir.dot(expected_dir) > 0.99, "launched along aim_heading")


func test_super_whirl_charges_past_super_turns_and_spins_fast() -> void:
	var pole := _pole("lamp", Vector3.ZERO, 0.08)
	var obs := RopeObstacles.from_solids([pole])
	var whirl := WhirlSim.new()
	var human := HumanSim.new()
	var rope := RopeSim.new()
	var tug := TugSim.new()
	human.start(Vector3(-0.8, 0.0, 0.0), [] as Array[Vector3])
	rope.reset(Vector3(3.0, 0.35, 0.0), human.hand())
	whirl.state = WhirlSim.State.WHIRLING
	whirl.pole_id = 0
	whirl.pole_center = Vector2.ZERO
	whirl.orbit_r = WhirlSim.ORBIT_RADIUS
	whirl.turn_budget = WhirlSim.TURN_BUDGET_MAX
	whirl.omega = WhirlSim.OMEGA_START
	while whirl.turns_done < WhirlSim.SUPER_TURNS + 0.05:
		whirl.step(human, rope, tug, true, obs, SolidGrid.new(), SimClock.DT)
	check(whirl.is_super_ready(), "super whirl is charged past SUPER_TURNS")
	# Release via Plant tap (release = true) even while still straining.
	whirl.step(human, rope, tug, true, obs, SolidGrid.new(), SimClock.DT, true)
	check_eq(whirl.state, WhirlSim.State.FLUNG, "Plant tap launches immediately")
	check(whirl.super_spin, "launched as Super Whirl")
	check(
		whirl.fling_vel.length() > WhirlSim.FLING_MAX,
		"Super Whirl launches faster than normal FLING_MAX (%.2f)" % whirl.fling_vel.length()
	)
	var before_spin := whirl.spin_angle
	whirl.step(human, rope, tug, false, obs, SolidGrid.new(), SimClock.DT)
	check(whirl.spin_angle > before_spin + 0.1, "spin_angle advances rapidly while super_spin")


func test_soft_magnetism_snaps_within_cone_and_range_only() -> void:
	var raw := Vector2(1.0, 0.0)
	var from := Vector3.ZERO
	# Target dead-center (0 deg) still reports snapped (no bullseye flicker).
	var bullseye := Vector3(5.0, 0.0, 0.0)
	check(
		WhirlSim.aim_snap(raw, from, [bullseye] as Array[Vector3]) != Vector2.ZERO,
		"dead-center bullseye stays snapped"
	)
	# Target 10 degrees off, 6 m away -> snaps onto it.
	var near_target := Vector3(6.0, 0.0, 1.05)
	var aimed := WhirlSim.snap_heading(raw, from, [near_target] as Array[Vector3])
	var want := Vector2(near_target.x, near_target.z).normalized()
	check(aimed.dot(want) > 0.999, "target inside cone and range is snapped")
	# Target 45 degrees off -> ignored.
	var wide_target := Vector3(5.0, 0.0, 5.0)
	var kept := WhirlSim.snap_heading(raw, from, [wide_target] as Array[Vector3])
	check(kept.dot(raw) > 0.999, "target outside cone is ignored")
	# Target out of range -> ignored.
	var far_target := Vector3(WhirlSim.AIM_MAGNET_RANGE + 5.0, 0.0, 1.0)
	var kept_far := WhirlSim.snap_heading(raw, from, [far_target] as Array[Vector3])
	check(kept_far.dot(raw) > 0.999, "target beyond AIM_MAGNET_RANGE is ignored")


func test_super_whirl_hits_boss_once_and_bounces_without_hard_hit() -> void:
	var boss := _DummyBoss.new()
	boss.pos = Vector3(1.5, 0.0, 0.0)
	var whirl := WhirlSim.new()
	var human := HumanSim.new()
	human.start(Vector3(0.5, 0.0, 0.0), [] as Array[Vector3])
	whirl.state = WhirlSim.State.FLUNG
	whirl.super_spin = true
	whirl.fling_vel = Vector3.RIGHT * WhirlSim.SUPER_FLING_MAX
	for _t in 10:
		whirl.step(
			human,
			RopeSim.new(),
			TugSim.new(),
			false,
			RopeObstacles.new(),
			SolidGrid.new(),
			SimClock.DT,
			false,
			boss
		)
	check_eq(boss.wear, 1, "Super Whirl dealt 1 wear to the boss")
	check(whirl.hit_boss, "hit_boss set so it cannot double-hit")
	check(not whirl.hard_hit, "bouncing off a boss does not crack the phone")
	check(whirl.fling_vel.x < 0.0, "human bounced back off the boss")


func test_boss_spin_guards_gull_midair_and_reaches_gat_past_keep_off() -> void:
	var lay := Layout.new()
	lay.anchors["gull_home"] = Vector3.ZERO
	lay.anchors["gull_sea"] = Vector3(0.0, 0.0, 10.0)
	lay.anchors["gat_home"] = Vector3.ZERO
	var gull := GullSim.new(lay, 1)
	gull.state = GullSim.State.WARN
	gull.pos = Vector3(0.0, 3.5, 0.0)
	check(not gull.spin_target().is_finite(), "GullSim in mid-air WARN is unhittable")
	gull.state = GullSim.State.LAND
	gull.pos = Vector3.ZERO
	check(gull.spin_target().is_finite(), "GullSim on ground in LAND is hittable")
	var gat := GatSim.new(lay, 1)
	gat.state = GatSim.State.PROWL
	gat.pos = Vector3.ZERO
	gat.facing = Vector3.FORWARD
	var front := gat.pos + gat.facing * (GatSim.ALONG[0] + GatSim.BODY + HumanSim.RADIUS + 0.1)
	check(gat.hit_by_spin(front, WhirlSim.SUPER_HIT_RADIUS), "GatSim hittable past _keep_off nose")


func test_a_fling_back_into_its_own_pole_is_no_hard_fall() -> void:
	# volta_de_gracia, bot seed 2: the leash dragged the flung human round
	# the post they had orbited, the fling drove them into it, and a clean
	# whirl in open paving broke the phone
	var lamp := _pole("lamp", Vector3.ZERO, 0.08)
	var grid := SolidGrid.new([lamp] as Array[Solid])
	var obs := RopeObstacles.from_solids([lamp] as Array[Solid])
	for case: Array in [
		[Vector2.ZERO, false, "its own pole"], [Vector2(5.0, 5.0), true, "any other"]
	]:
		var whirl := WhirlSim.new()
		var human := HumanSim.new()
		human.start(Vector3(0.39, 0.0, 0.0), [] as Array[Vector3])
		whirl.state = WhirlSim.State.FLUNG
		whirl.pole_center = case[0]
		whirl.orbit_r = WhirlSim.ORBIT_RADIUS
		whirl.fling_vel = Vector3.LEFT * WhirlSim.FLING_MAX
		whirl.step(human, RopeSim.new(), TugSim.new(), false, obs, grid, SimClock.DT)
		check_eq(whirl.hard_hit, case[1], "a fling into a post, whirled round %s" % case[2])
	# a second post just inside the orbit radius is no part of the whirled
	# one: driven into it, the phone breaks (review of the fix)
	var near := _pole("near", Vector3(0.9, 0.0, 0.0), 0.08)
	var both := [lamp, near] as Array[Solid]
	var whirl2 := WhirlSim.new()
	var human2 := HumanSim.new()
	human2.start(Vector3(0.5, 0.0, 0.0), [] as Array[Vector3])
	whirl2.state = WhirlSim.State.FLUNG
	whirl2.pole_center = Vector2.ZERO
	whirl2.orbit_r = WhirlSim.ORBIT_RADIUS
	whirl2.fling_vel = Vector3.RIGHT * WhirlSim.FLING_MAX
	whirl2.step(
		human2,
		RopeSim.new(),
		TugSim.new(),
		false,
		RopeObstacles.from_solids(both),
		SolidGrid.new(both),
		SimClock.DT
	)
	check(whirl2.hard_hit, "a fling into a post beside the whirled one breaks the phone")


static func _pole(id: String, at: Vector3, radius: float) -> Solid:
	var k := KindRecord.new()
	k.id = id
	k.shape = KindRecord.Shape.POLE
	k.rope = KindRecord.Rope.WRAP
	return Solid.make(id, k, "", at + Vector3(0.0, 2.0, 0.0), Vector3(radius, 2.0, radius))


class _DummyBoss:
	extends BossSim

	func spin_target() -> Vector3:
		return pos

	func _worn(_in_part: int) -> void:
		wear += 1
