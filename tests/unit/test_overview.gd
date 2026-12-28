extends TestCase
## Overview (DECISIONS.md 23): the zoom out to the whole layout and back,
## eased, and a pose that frames the layout from the side play faces.

const PLAZA := "res://data/layouts/placa_del_sol.json"
const STEPS := 120


func test_the_zoom_eases_out_and_back_in() -> void:
	var o := Overview.new()
	check_eq(o.share(), 0.0, "in play")
	o.toggle(0.0)
	o.step(Overview.ZOOM_TIME * 0.5)
	check(o.share() > 0.0 and o.share() < 1.0, "on its way out")
	for _t in STEPS:
		o.step(Overview.ZOOM_TIME / STEPS)
	check_eq(o.share(), 1.0, "zoomed out after the zoom time")
	o.toggle(0.0)
	o.snap()
	check_eq(o.share(), 0.0, "a snap arrives at once")


func test_the_pose_frames_the_layout_from_plays_side() -> void:
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	var b := lay.world_bounds
	for yaw: float in [0.0, 1.0, -2.5]:
		var pose := Overview.pose(b, lay.ground_y, yaw, CameraRig.FOV_DEG)
		var at := pose[0]
		var pivot := pose[1]
		var off := Vector2(pivot.x, pivot.z) - b.get_center()
		check_near(off.dot(Vector2(cos(yaw), -sin(yaw))), 0.0, 1e-4, "straight at the middle")
		var arm := at - pivot
		var pitch := rad_to_deg(atan2(arm.y, Vector2(arm.x, arm.z).length()))
		check_near(pitch, Overview.PITCH, 1e-3, "looks down at the pitch")
		check_near(atan2(arm.x, arm.z), yaw, 1e-4, "from the side play faces")
		var rig := CameraRig.new()
		rig.mode = CameraRig.Mode.STREET  # it looks right at its pivot
		rig.position = at
		rig.pivot = pivot
		for corner: Vector2 in [
			b.position, b.end, Vector2(b.position.x, b.end.y), Vector2(b.end.x, b.position.y)
		]:
			var p := Vector3(corner.x, lay.ground_y, corner.y)
			check(rig.on_screen(p, 16.0 / 9.0), "every corner on screen")
		check(rig.on_screen(pivot, 16.0 / 9.0), "the middle on screen")


## DECISIONS.md 23 end to end: from every camera, zoom out while the dog
## runs a curve, then back in. Zoomed out the model holds still while play's
## camera turns underneath; back in, the lens is gone.
func test_every_camera_zooms_out_still_and_comes_back_sharp() -> void:
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	var dt := 1.0 / STEPS
	for m: int in [
		CameraRig.Mode.FOLLOW, CameraRig.Mode.STREET, CameraRig.Mode.SHOULDER, CameraRig.Mode.SIDE
	]:
		var world := SimWorld.new(1, 1, lay)
		var rig := CameraRig.new()
		rig.set_mode(m as CameraRig.Mode)
		rig.snap_world(world)
		var o := Overview.new()
		o.toggle(rig.yaw)
		var first := Overview.pose(lay.world_bounds, lay.ground_y, o.yaw, rig.fov_deg)
		var start_yaw := rig.yaw
		var name_m := CameraRig.mode_name(m as CameraRig.Mode)
		for t in 3 * STEPS:
			_run_curve(world, t * dt, dt)
			rig.step_world(world, dt)
			o.step(dt)
			var now := Overview.pose(lay.world_bounds, lay.ground_y, o.yaw, rig.fov_deg)
			check(now[0].is_equal_approx(first[0]), "%s: the model holds still" % name_m)
		check_eq(o.share(), 1.0, "%s: zoomed out" % name_m)
		if m == CameraRig.Mode.FOLLOW:
			check(absf(rig.yaw - start_yaw) > 0.1, "follow: play's camera turned underneath")
		o.toggle(rig.yaw)
		for t in 2 * STEPS:
			_run_curve(world, 3.0 + t * dt, dt)
			rig.step_world(world, dt)
			o.step(dt)
		check_eq(o.share(), 0.0, "%s: back in play" % name_m)
		var lens := TiltShiftLens.new()
		lens.frame(PackedVector2Array([Vector2(0.0, 10.0)]), TiltShiftLens.Setting.FULL, o.share())
		check_eq(lens.strength, 0.0, "%s: no lens in play" % name_m)


## Santtu, PR 29's playtest: zoomed out, the keys followed play's camera
## turning out of sight. Up is pressed afresh every half second while the
## dog runs a curve through a zoom out and back in; once the held frame has
## settled, the dog heads straight up the picture as drawn at the press (the
## hold wins until release). Follow and shoulder carry the regression, since
## their yaw turns underneath; street and side hold yaw 0 and are coverage.
func test_the_keys_follow_the_camera_on_screen() -> void:
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	var dt := 1.0 / STEPS
	@warning_ignore("integer_division")
	var period := STEPS / 2
	var settle := ceili(ControlFrame.BLEND_TIME / dt) + 1
	for m: int in [
		CameraRig.Mode.FOLLOW, CameraRig.Mode.STREET, CameraRig.Mode.SHOULDER, CameraRig.Mode.SIDE
	]:
		var world := SimWorld.new(1, 1, lay)
		var cam := FollowCamera.new()
		cam.frame_overview(lay.world_bounds, lay.ground_y)
		cam.set_mode(m as CameraRig.Mode)
		cam.snap_world(world)
		var frame := ControlFrame.new()
		frame.reset(cam.control_yaw())
		var pressed := cam.basis
		var worst := 0.0
		var samples := 0
		for t in 6 * STEPS:
			if t == STEPS or t == 4 * STEPS:
				cam.toggle_overview()
			_run_curve(world, t * dt, dt)
			cam.follow_world(world, dt)
			var phase := t % period
			if phase == 2:
				pressed = cam.basis
			var keys := Vector2.ZERO if phase < 2 else Vector2(0.0, -1.0)
			var move := cam.steer(frame, keys, dt)
			if phase == 2 + settle:
				worst = maxf(worst, _off_screen_up(pressed, move))
				samples += 1
		var name_m := CameraRig.mode_name(m as CameraRig.Mode)
		check(samples >= 10, "%s: pressed often enough" % name_m)
		check(
			worst < deg_to_rad(1.0),
			"%s: up on the keys is up on screen (off by %.1f deg)" % [name_m, rad_to_deg(worst)]
		)
		cam.free()


## How far (rad) the world move `move` strays from straight up in a
## picture drawn with camera basis `b`.
func _off_screen_up(b: Basis, move: Vector2) -> float:
	var seen := b.inverse() * Vector3(move.x, 0.0, move.y)
	return absf(atan2(seen.x, seen.y))


## Moves the dog along a curve through the plaza's middle at time `t`.
func _run_curve(world: SimWorld, t: float, dt: float) -> void:
	var c := Vector3(35.0, 0.15, 22.0)  # coord-ok
	var at := c + Vector3(cos(t) * 6.0, 0.0, sin(t) * 6.0)
	world.dogs[0].velocity = (at - world.dogs[0].position) / dt
	world.dogs[0].position = at
