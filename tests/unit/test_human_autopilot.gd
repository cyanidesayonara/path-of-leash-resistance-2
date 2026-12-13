extends TestCase
## HumanAutopilot alone (docs/specs/human-autopilot.md): 0.8 s telegraph
## before every event, each event's motion and duration, CALL once per walk,
## yank/whirl cancellation, lamppost bump warning and stumble, hard fall and
## broken phone, and determinism.

const PLAZA := "res://data/layouts/placa_del_sol.json"


func _layout() -> Layout:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(PLAZA, r)
	check_eq(r.errors, [] as Array[String], "plaza loads")
	return lay


static func _human_at(at: Vector3, to: Vector3) -> HumanSim:
	var h := HumanSim.new()
	h.start(at, [at, to])
	h.next = 1
	return h


func _step(
	ap: HumanAutopilot,
	h: HumanSim,
	obs: RopeObstacles,
	grid: SolidGrid,
	seconds: float,
	busy := false
) -> void:
	for _t in roundi(seconds * SimClock.HZ):
		if not ap.step(h, obs, grid, busy, SimClock.DT):
			var before := h.position
			h.step(SimClock.DT, grid)
			ap.check_bump(h, before, obs, SimClock.DT)


func test_telegraph_precedes_every_event_by_0_8_seconds() -> void:
	var obs := RopeObstacles.new()
	var grid := SolidGrid.new()
	var h := _human_at(Vector3.ZERO, Vector3(100.0, 0.0, 0.0))
	var ap := HumanAutopilot.new(SimRng.for_system(1, "human_0"))
	# Just before EVENT_FIRST: still walking, not telegraphing.
	_step(ap, h, obs, grid, HumanAutopilot.EVENT_FIRST - 0.1)
	check_eq(ap.state, HumanAutopilot.State.WALK, "walking before first event")
	check(not ap.is_telegraphing(), "no telegraph yet")
	# Cross EVENT_FIRST: telegraph begins for 0.8 s, still in WALK.
	_step(ap, h, obs, grid, 0.2)
	check(ap.is_telegraphing(), "telegraphing after first timer")
	check_eq(ap.state, HumanAutopilot.State.WALK, "still walking during telegraph")
	check(ap.pending != HumanAutopilot.State.WALK, "pending event chosen")
	var chosen := ap.pending
	# Still telegraphing 0.5 s later (0.6 s total < 0.8 s).
	_step(ap, h, obs, grid, 0.5)
	check(ap.is_telegraphing(), "still telegraphing at 0.6 s")
	check_eq(ap.state, HumanAutopilot.State.WALK, "not fired early")
	# Past 0.8 s: event fires.
	_step(ap, h, obs, grid, 0.3)
	check(not ap.is_telegraphing(), "telegraph finished")
	check_eq(ap.state, chosen, "chosen event fired")


func test_stop_turn_selfie_dash_signal_and_call_behave_as_specified() -> void:
	var obs := RopeObstacles.new()
	var grid := SolidGrid.new()
	# STOP: stands still, returns to WALK.
	var h := _human_at(Vector3.ZERO, Vector3(100.0, 0.0, 0.0))
	var ap := HumanAutopilot.new(SimRng.for_system(2, "human_0"))
	ap.trigger_event(HumanAutopilot.State.STOP, h, obs)
	_step(ap, h, obs, grid, HumanAutopilot.TELEGRAPH_TIME + 0.05)
	check_eq(ap.state, HumanAutopilot.State.STOP, "entered STOP")
	var at_stop := h.position
	_step(ap, h, obs, grid, 0.5)
	check_vec_near(h.position, at_stop, 1e-4, "STOP stands still")
	_step(ap, h, obs, grid, HumanAutopilot.STOP_MAX)
	check_eq(ap.state, HumanAutopilot.State.WALK, "STOP returns to WALK")

	# SELFIE: shuffles backward while facing forward.
	h = _human_at(Vector3(10.0, 0.0, 0.0), Vector3(100.0, 0.0, 0.0))
	h.facing = Vector3(1.0, 0.0, 0.0)
	ap = HumanAutopilot.new(SimRng.for_system(3, "human_0"))
	ap.trigger_event(HumanAutopilot.State.SELFIE, h, obs)
	_step(ap, h, obs, grid, HumanAutopilot.TELEGRAPH_TIME + 0.05)
	check_eq(ap.state, HumanAutopilot.State.SELFIE, "entered SELFIE")
	var x0 := h.position.x
	_step(ap, h, obs, grid, 1.0)
	check(h.position.x < x0 - 0.2, "SELFIE shuffles backward")
	check(h.facing.x > 0.9, "SELFIE keeps facing forward")

	# TURN: drifts off-route laterally.
	h = _human_at(Vector3.ZERO, Vector3(100.0, 0.0, 0.0))
	h.facing = Vector3(1.0, 0.0, 0.0)
	ap = HumanAutopilot.new(SimRng.for_system(4, "human_0"))
	ap.trigger_event(HumanAutopilot.State.TURN, h, obs)
	_step(ap, h, obs, grid, HumanAutopilot.TELEGRAPH_TIME + 0.05)
	check_eq(ap.state, HumanAutopilot.State.TURN, "entered TURN")
	var z0 := h.position.z
	_step(ap, h, obs, grid, 1.0)
	check(absf(h.position.z - z0) > 0.4, "TURN moves sideways off route")

	# DASH: faster than walk speed.
	h = _human_at(Vector3.ZERO, Vector3(100.0, 0.0, 0.0))
	h.facing = Vector3(1.0, 0.0, 0.0)
	ap = HumanAutopilot.new(SimRng.for_system(5, "human_0"))
	ap.trigger_event(HumanAutopilot.State.DASH, h, obs)
	_step(ap, h, obs, grid, HumanAutopilot.TELEGRAPH_TIME + 0.05)
	check_eq(ap.state, HumanAutopilot.State.DASH, "entered DASH")
	var p0 := h.position
	_step(ap, h, obs, grid, 0.5)
	check(h.position.distance_to(p0) > HumanSim.WALK_SPEED * 0.5 * 1.2, "DASH is faster")

	# SIGNAL: stays near spot, returns to WALK.
	h = _human_at(Vector3.ZERO, Vector3(100.0, 0.0, 0.0))
	ap = HumanAutopilot.new(SimRng.for_system(6, "human_0"))
	ap.trigger_event(HumanAutopilot.State.SIGNAL, h, obs)
	_step(ap, h, obs, grid, HumanAutopilot.TELEGRAPH_TIME + 0.05)
	check_eq(ap.state, HumanAutopilot.State.SIGNAL, "entered SIGNAL")
	var s0 := h.position
	_step(ap, h, obs, grid, 1.0)
	check(h.position.distance_to(s0) < 0.35, "SIGNAL stays near spot")

	# CALL: marks call_used and lasts at least CALL_MIN.
	h = _human_at(Vector3.ZERO, Vector3(100.0, 0.0, 0.0))
	ap = HumanAutopilot.new(SimRng.for_system(7, "human_0"))
	ap.trigger_event(HumanAutopilot.State.CALL, h, obs)
	_step(ap, h, obs, grid, HumanAutopilot.TELEGRAPH_TIME + 0.05)
	check_eq(ap.state, HumanAutopilot.State.CALL, "entered CALL")
	check(ap.call_used, "CALL marks call_used")
	_step(ap, h, obs, grid, HumanAutopilot.CALL_MIN - 1.0)
	check_eq(ap.state, HumanAutopilot.State.CALL, "CALL lasts at least CALL_MIN")


func test_busy_cancels_pending_telegraph() -> void:
	var obs := RopeObstacles.new()
	var grid := SolidGrid.new()
	var h := _human_at(Vector3.ZERO, Vector3(100.0, 0.0, 0.0))
	var ap := HumanAutopilot.new(SimRng.for_system(1, "human_0"))
	ap.trigger_event(HumanAutopilot.State.STOP, h, obs)
	check(ap.is_telegraphing(), "telegraph armed")
	_step(ap, h, obs, grid, 0.1, true)
	check(not ap.is_telegraphing(), "busy cancels telegraph")
	check_eq(ap.state, HumanAutopilot.State.WALK, "stays in WALK")


func test_lamppost_warns_then_bonks_into_stumble() -> void:
	var lay := _layout()
	var obs := RopeObstacles.from_solids(lay.solids)
	var grid := SolidGrid.new(lay.solids)
	var lamp := lay.solid("lamp_centre")
	var start := Vector3(lamp.center.x - 3.0, lamp.center.y, lamp.center.z)
	var dest := Vector3(lamp.center.x + 5.0, lamp.center.y, lamp.center.z)
	var h := _human_at(start, dest)
	var ap := HumanAutopilot.new(SimRng.for_system(9, "human_0"))
	ap.event_timer = 99.0  # isolate the lamppost walk-in
	var saw_warn := false
	var warn_at := -1.0
	var bonk_at := -1.0
	for t in roundi(3.5 * SimClock.HZ):
		var sec := t * SimClock.DT
		if not ap.step(h, obs, grid, false, SimClock.DT):
			var before := h.position
			h.step(SimClock.DT, grid)
			ap.check_bump(h, before, obs, SimClock.DT)
		if ap.bump_warn and not saw_warn:
			saw_warn = true
			warn_at = sec
		if ap.bumps > 0 and bonk_at < 0.0:
			bonk_at = sec
			break
	check(saw_warn, "warned before hitting the lamppost")
	check(bonk_at > 0.0, "bonked into the lamppost")
	check(bonk_at - warn_at >= 0.5, "warning gave time to steer (%.2f s)" % (bonk_at - warn_at))
	check_eq(ap.state, HumanAutopilot.State.STUMBLE, "entered STUMBLE on bonk")
	check_eq(ap.bumps, 1, "counted one bump")
	_step(ap, h, obs, grid, HumanAutopilot.STUMBLE_TIME + 0.1)
	check_eq(ap.state, HumanAutopilot.State.WALK, "recovered from STUMBLE")


func test_hard_fall_breaks_phone_and_recovers() -> void:
	var obs := RopeObstacles.new()
	var grid := SolidGrid.new()
	var h := _human_at(Vector3.ZERO, Vector3(20.0, 0.0, 0.0))
	var ap := HumanAutopilot.new(SimRng.for_system(11, "human_0"))
	ap.trigger_fall(h)
	check(ap.is_fallen(), "in FALLEN")
	check(ap.phone_broken, "phone marked broken")
	check_eq(ap.falls, 1, "counted one fall")
	var pos := h.position
	_step(ap, h, obs, grid, 1.0)
	check(ap.is_fallen(), "still fallen at 1 s")
	check_vec_near(h.position, pos, 1e-4, "does not walk while fallen")
	_step(ap, h, obs, grid, HumanAutopilot.FALL_TIME)
	check_eq(ap.state, HumanAutopilot.State.WALK, "gets up after FALL_TIME")


func test_determinism_and_state_hash() -> void:
	var obs := RopeObstacles.new()
	var grid := SolidGrid.new()
	var ha := _human_at(Vector3.ZERO, Vector3(100.0, 0.0, 0.0))
	var hb := _human_at(Vector3.ZERO, Vector3(100.0, 0.0, 0.0))
	var a := HumanAutopilot.new(SimRng.for_system(42, "human_0"))
	var b := HumanAutopilot.new(SimRng.for_system(42, "human_0"))
	_step(a, ha, obs, grid, 12.0)
	_step(b, hb, obs, grid, 12.0)
	var ba := StreamPeerBuffer.new()
	var bb := StreamPeerBuffer.new()
	a.write_state(ba)
	b.write_state(bb)
	check_eq(ba.data_array, bb.data_array, "same seed produces identical state bytes")
	check_vec_near(ha.position, hb.position, 1e-9, "same human position")
