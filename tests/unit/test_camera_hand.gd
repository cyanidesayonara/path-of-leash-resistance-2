extends TestCase
## The player's hand on the camera (CameraHand, docs/specs/camera.md,
## Input): the wheel zooms in gentle steps, a drag or stick turns and
## tilts within the pitch limits, a touch holds off the recentre for a
## while, and an untouched hand changes nothing.

const STREET := "res://data/layouts/test_street.json"
const DT := 1.0 / 60.0
const SETTLE := 180


func test_a_wheel_notch_is_a_gentle_step_within_limits() -> void:
	var h := CameraHand.new()
	h.wheel(1.0)
	check_near(h.zoom, CameraHand.ZOOM_STEP, 1e-6, "one notch out: about a tenth farther")
	check(CameraHand.ZOOM_STEP <= 1.15, "a notch is a small step, not a jump")
	h.wheel(-2.0)
	check_near(h.zoom, 1.0 / CameraHand.ZOOM_STEP, 1e-6, "two in: past where it began")
	h.wheel(100.0)
	check_eq(h.zoom, CameraHand.ZOOM_MAX, "out no farther than the limit")
	h.wheel(-200.0)
	check_eq(h.zoom, CameraHand.ZOOM_MIN, "in no closer than the limit")


func test_a_drag_turns_by_the_spec_rate_and_right_turns_right() -> void:
	var h := CameraHand.new()
	h.drag(Vector2(100.0, 0.0), 40.0)
	check_near(
		h.take_yaw(), -deg_to_rad(15.0), 1e-6, "100 px right: 15 degrees, the view turns right"
	)
	check_eq(h.take_yaw(), 0.0, "taken once")
	check(h.take_touched(), "a drag counts as a touch")
	check(not h.take_touched(), "and is taken once")
	h.drag(Vector2(0.0, 100.0), 40.0)
	check_near(h.pitch_offset, 15.0, 1e-6, "dragged down: from 15 degrees higher")


func test_the_tilt_stops_at_the_limits_and_the_stick_eases_into_them() -> void:
	var h := CameraHand.new()
	h.drag(Vector2(0.0, 10000.0), 40.0)
	check_near(h.pitch_offset, CameraHand.PITCH_MAX - 40.0, 1e-6, "a drag stops at the top limit")
	check_eq(h.pitch(40.0), CameraHand.PITCH_MAX, "and the camera sits there")
	check_eq(h.pitch(62.0), CameraHand.PITCH_MAX, "a higher base is held to the limit")
	check_eq(h.pitch(40.0), CameraHand.PITCH_MAX, "without trimming the player's tilt")
	var near_top := CameraHand.new()
	near_top.hold(Vector2(0.0, 1.0), CameraHand.PITCH_MAX - 1.0, 0.1)
	var open := CameraHand.new()
	open.hold(Vector2(0.0, 1.0), 40.0, 0.1)
	check(
		near_top.pitch_offset < open.pitch_offset * 0.2, "the stick slows a degree from the limit"
	)
	check_near(open.pitch_offset, 9.0, 1e-4, "full stick: 90 degrees a second of pitch")
	check_eq(CameraHand.shaped(0.1), 0.0, "inside the dead zone: nothing")
	check_near(CameraHand.shaped(-1.0), -1.0, 1e-6, "full stick: full rate")
	var turn := CameraHand.new()
	turn.hold(Vector2(1.0, 0.0), 40.0, 1.0)
	check_near(turn.take_yaw(), -deg_to_rad(150.0), 1e-5, "full stick: 150 degrees a second of yaw")


func test_an_untouched_hand_leaves_every_modes_camera_alone() -> void:
	var w := _world(1)
	for m: CameraRig.Mode in [
		CameraRig.Mode.FOLLOW, CameraRig.Mode.SHOULDER, CameraRig.Mode.STREET, CameraRig.Mode.SIDE
	]:
		var rig := CameraRig.new()
		rig.set_mode(m)
		_settle(w, rig)
		var want := rig._mode_pitch(0.0)
		check(absf(rig.pitch_deg - want) < 2.0, "%s keeps its own pitch" % CameraRig.mode_name(m))
		check_eq(rig.hand.pitch_offset, 0.0, "and the hand stays untouched")


func test_the_rig_turns_zooms_and_tilts_with_the_hand() -> void:
	var w := _world(1)
	var plain := CameraRig.new()
	_settle(w, plain)
	var rig := CameraRig.new()
	rig.snap_world(w)
	rig.hand.wheel(3.0)
	rig.hand.drag(Vector2(-200.0, 60.0), rig.pitch_deg)
	_settle(w, rig, false)
	check_near(rig.yaw, plain.yaw + deg_to_rad(30.0), 1e-3, "turned left by the drag")
	check_near(rig.pitch_deg, plain.pitch_deg + 9.0, 0.05, "tilted up by the drag")
	var want := plain.target_distance * pow(CameraHand.ZOOM_STEP, 3.0)
	check_near(rig.target_distance, want, 0.05, "three notches out")


## A snap (a restart, a shot's settle) keeps the player's zoom and tilt;
## the capture's shots found it dropping them.
func test_a_snap_keeps_the_hand() -> void:
	var w := _world(1)
	var plain := CameraRig.new()
	plain.snap_world(w)
	var rig := CameraRig.new()
	rig.snap_world(w)
	rig.hand.wheel(6.0)
	rig.hand.drag(Vector2(0.0, 40.0), rig.pitch_deg)
	rig.snap_world(w)
	var want := plain.target_distance * pow(CameraHand.ZOOM_STEP, 6.0)
	check_near(rig.target_distance, want, 1e-3, "the zoom stays")
	check_near(rig.pitch_deg, plain.pitch_deg + 6.0, 1e-3, "the tilt stays")


func test_the_side_on_camera_takes_no_hand() -> void:
	var w := _world(1)
	var cam := FollowCamera.new()
	cam.set_mode(CameraRig.Mode.SIDE)
	cam.drag(Vector2(300.0, 300.0))
	cam.zoom_by(4.0)
	cam.hold(Vector2(1.0, 1.0), 1.0)
	check_eq(cam.rig.hand.zoom, 1.0, "no zoom")
	check_eq(cam.rig.hand.pitch_offset, 0.0, "no tilt")
	check_eq(cam.rig.hand.take_yaw(), 0.0, "no turn")
	cam.rig.step_world(w, DT)
	check_eq(cam.rig.yaw, 0.0, "the side's fixed yaw")
	cam.free()


func test_a_touch_holds_off_the_recentre_then_lets_it_back() -> void:
	var w := _world(1)
	var rig := CameraRig.new()
	rig.snap_world(w)
	# Running away from the camera (north), the case the recentre is for;
	# the drag turns the view 45 degrees off her.
	w.dogs[0].velocity = Vector3(0.0, 0.0, -3.0)
	rig.hand.drag(Vector2(300.0, 0.0), rig.pitch_deg)
	rig.step_world(w, DT)
	var turned := rig.yaw
	for _i in int(CameraRig.MANUAL_LOCK_TIME / DT) - 5:
		rig.step_world(w, DT)
	check_near(rig.yaw, turned, 1e-4, "no recentre while the hand's lock holds")
	for _i in 120:
		rig.step_world(w, DT)
	check(absf(rig.yaw - turned) > 0.05, "the recentre comes back after it")


func test_zoomed_all_the_way_in_the_shared_camera_keeps_both_dogs() -> void:
	var w := _world(2)
	w.dogs[0].position = Vector3(4.0, w.dogs[0].position.y, 2.0)
	w.dogs[1].position = Vector3(16.0, w.dogs[1].position.y, 2.0)
	var rig := CameraRig.new()
	rig.set_mode(CameraRig.Mode.STREET)
	rig.hand.wheel(-100.0)
	_settle(w, rig)
	for d in w.dogs:
		check(rig.on_screen(d.position, 16.0 / 9.0), "dog at x %.0f stays in frame" % d.position.x)


func _world(players: int) -> SimWorld:
	var lay := LayoutFiles.load_layout(STREET, DataReader.new())
	return SimWorld.new(1, players, lay)


func _settle(w: SimWorld, rig: CameraRig, snap := true) -> void:
	if snap:
		rig.snap_world(w)
	for _i in SETTLE:
		rig.step_world(w, DT)
