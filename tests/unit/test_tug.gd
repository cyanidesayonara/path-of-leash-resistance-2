extends TestCase
## TugSim alone (docs/specs/tug.md): shield and pulley curves, round_pole_dir,
## the leash conversation state machine (CALM -> WAIT -> WARN -> YANK -> GRACE),
## slack cancel during WARN, and write_state coverage.


func test_shield_and_pulley_curves() -> void:
	check_near(TugSim.pole_shield(0), 1.0, 1e-6, "no contacts, full pull")
	check_near(TugSim.pole_shield(2), 1.0 / 1.6, 1e-6, "two contacts shield the human")
	check(TugSim.pole_shield(3) < TugSim.pole_shield(1), "more contacts shield more")
	check_near(TugSim.pulley_mult(0.0), 1.0, 1e-6, "no winding, 1x pulley")
	check_near(TugSim.pulley_mult(-2.0), 1.8, 1e-6, "two turns add 0.8x regardless of sign")
	check_near(TugSim.pulley_mult(5.0), 2.2, 1e-6, "pulley caps at 3 turns")


func test_round_pole_dir_steps_human_around_a_blocking_pole() -> void:
	var k := KindRecord.new()
	k.id = "lamp"
	k.shape = KindRecord.Shape.POLE
	k.rope = KindRecord.Rope.WRAP
	var pole := Solid.make("lamp", k, "", Vector3(0.0, 2.0, 0.0), Vector3(0.08, 2.0, 0.08))
	var obs := RopeObstacles.from_solids([pole])
	# Human stands at (-0.5, 0, 0), pulled straight east (+1, 0, 0) into the pole.
	var pos_coil := TugSim.round_pole_dir(
		Vector3(1.0, 0.0, 0.0), Vector3(-0.5, 0.0, 0.0), obs, 0, 1.0
	)
	var neg_coil := TugSim.round_pole_dir(
		Vector3(1.0, 0.0, 0.0), Vector3(-0.5, 0.0, 0.0), obs, 0, -1.0
	)
	check(pos_coil.z > 0.7, "positive coil rotates to +z (%s)" % pos_coil)
	check(neg_coil.z < -0.7, "negative coil rotates to -z (%s)" % neg_coil)
	check_near(pos_coil.length(), 1.0, 1e-5, "unit direction")
	# Zero coil chooses the tangent side matching the pull's lean.
	var lean := TugSim.round_pole_dir(
		Vector3(0.9, 0.0, -0.4), Vector3(-0.5, 0.0, 0.0), obs, 0, 0.0
	)
	check(lean.z < -0.7, "zero coil follows pull lean (%s)" % lean)
	# Pulling straight west (away from the pole) or far from pole stays unchanged.
	var away := TugSim.round_pole_dir(Vector3(-1.0, 0.0, 0.0), Vector3(-0.5, 0.0, 0.0), obs, 0, 1.0)
	check_near(away.x, -1.0, 1e-5, "pulling away from pole is unchanged")
	var far := TugSim.round_pole_dir(Vector3(1.0, 0.0, 0.0), Vector3(-3.0, 0.0, 0.0), obs, 0, 1.0)
	check_near(far.x, 1.0, 1e-5, "far from pole is unchanged")


func test_light_pull_accumulates_without_deadzone_loss() -> void:
	var tug := TugSim.new()
	var dog := DogSim.new()
	var human := HumanSim.new()
	var rope := RopeSim.new()
	var none := RopeObstacles.from_solids([])
	var empty_solids: Array[Solid] = []
	human.start(Vector3.ZERO, [] as Array[Vector3])
	dog.position = Vector3(-5.05, 0.0, 0.0)
	rope.reset(dog.collar(), human.hand())
	for _t in 30:
		dog.position = Vector3(-5.12, 0.0, 0.0)
		rope.step(dog.collar(), human.hand(), none)
		tug.step(dog, human, rope, InputFrame.make(Vector2.ZERO), none, empty_solids, SimClock.DT)
	check(human.velocity.length() > 0.005, "light pull still moves human (%s)" % human.velocity)
	check(tug.dog_pull_vel.length() > 0.02, "light pull still moves dog (%s)" % tug.dog_pull_vel)


func test_hard_pull_drains_patience_through_wait_warn_yank_and_grace() -> void:
	var tug := TugSim.new()
	var dog := DogSim.new()
	var human := HumanSim.new()
	var rope := RopeSim.new()
	var none := RopeObstacles.from_solids([])
	var empty_solids: Array[Solid] = []
	human.start(Vector3(0.0, 0.0, 0.0), [Vector3(50.0, 0.0, 0.0)] as Array[Vector3])
	dog.position = Vector3(-5.6, 0.0, 0.0)
	rope.reset(dog.collar(), human.hand())
	var saw_wait := false
	var saw_warn := false
	var saw_yank := false
	var saw_grace := false
	var min_rest := RopeSim.REST
	var pull := InputFrame.make(Vector2(-1.0, 0.0))
	for _t in roundi(10.0 * SimClock.HZ):
		# Keep the rope stretched past PATIENCE_HARD so tension stays high.
		dog.position = Vector3(-5.7, 0.0, 0.0)
		human.position = Vector3.ZERO
		rope.step(dog.collar(), human.hand(), none)
		tug.step(dog, human, rope, pull, none, empty_solids, SimClock.DT)
		if tug.state == TugSim.Conv.WAIT:
			saw_wait = true
		elif tug.state == TugSim.Conv.WARN:
			saw_warn = true
		elif tug.state == TugSim.Conv.YANK:
			saw_yank = true
			min_rest = minf(min_rest, rope.rest)
		elif tug.state == TugSim.Conv.GRACE:
			saw_grace = true
			break
	check(saw_wait, "entered WAIT")
	check(saw_warn, "entered WARN")
	check(saw_yank, "entered YANK")
	check(saw_grace, "entered GRACE after YANK")
	check_near(
		min_rest, RopeSim.REST * TugSim.YANK_SHORTEN, 0.08, "reel shortened to 0.65x at yank peak"
	)
	check_near(rope.rest, RopeSim.REST, 1e-5, "reel restored after YANK")
	check_near(tug.patience, 1.0, 1e-5, "patience refilled on GRACE")
	# During GRACE, patience stays full even under hard pull.
	for _t in 60:
		rope.step(dog.collar(), human.hand(), none)
		tug.step(dog, human, rope, pull, none, empty_solids, SimClock.DT)
	check_eq(tug.state, TugSim.Conv.GRACE, "stays in GRACE")
	check_near(tug.patience, 1.0, 1e-5, "patience does not drain during GRACE")


func test_giving_slack_during_warn_cancels_the_yank() -> void:
	var tug := TugSim.new()
	var dog := DogSim.new()
	var human := HumanSim.new()
	var rope := RopeSim.new()
	var none := RopeObstacles.from_solids([])
	var empty_solids: Array[Solid] = []
	human.start(Vector3.ZERO, [Vector3(50.0, 0.0, 0.0)] as Array[Vector3])
	dog.position = Vector3(-5.7, 0.0, 0.0)
	rope.reset(dog.collar(), human.hand())
	var pull := InputFrame.make(Vector2(-1.0, 0.0))
	for _t in roundi(8.0 * SimClock.HZ):
		dog.position = Vector3(-5.7, 0.0, 0.0)
		human.position = Vector3.ZERO
		rope.step(dog.collar(), human.hand(), none)
		tug.step(dog, human, rope, pull, none, empty_solids, SimClock.DT)
		if tug.state == TugSim.Conv.WARN:
			break
	check_eq(tug.state, TugSim.Conv.WARN, "reached WARN")
	# Dog gives slack (moves close to human) before WARN expires.
	dog.position = Vector3(-2.0, 0.0, 0.0)
	rope.reset(dog.collar(), human.hand())
	rope.step(dog.collar(), human.hand(), none)
	tug.step(dog, human, rope, InputFrame.make(Vector2.ZERO), none, empty_solids, SimClock.DT)
	check_eq(tug.state, TugSim.Conv.CALM, "slack cancels WARN back to CALM")


func test_tug_state_covers_every_field() -> void:
	var a := TugSim.new()
	var b := TugSim.new()
	check_eq(_state(a), _state(b), "identical tugs, identical bytes")
	var base := _state(a)
	var changes: Dictionary[String, Callable] = {
		"state": func(t: TugSim) -> void: t.state = TugSim.Conv.WARN,
		"patience": func(t: TugSim) -> void: t.patience = 0.5,
		"state_timer": func(t: TugSim) -> void: t.state_timer = 0.25,
		"tension": func(t: TugSim) -> void: t.tension = 10.0,
		"base_rest": func(t: TugSim) -> void: t.base_rest = 4.5,
		"dog_mass": func(t: TugSim) -> void: t.dog_mass = 14.0,
		"human_mass": func(t: TugSim) -> void: t.human_mass = 12.0,
		"dog_pull_vel_x": func(t: TugSim) -> void: t.dog_pull_vel.x = 1.0,
		"dog_pull_vel_z": func(t: TugSim) -> void: t.dog_pull_vel.z = 1.0,
	}
	for field: String in changes:
		var c := TugSim.new()
		changes[field].call(c)
		check(_state(c) != base, "%s is in write_state" % field)


func _state(tug: TugSim) -> PackedByteArray:
	var buf := StreamPeerBuffer.new()
	tug.write_state(buf)
	return buf.data_array
