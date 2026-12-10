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
		check_near(pivot.x, b.get_center().x, 1e-4, "looks at the middle (x)")
		check_near(pivot.z, b.get_center().y, 1e-4, "looks at the middle (z)")
		var arm := at - pivot
		var pitch := rad_to_deg(atan2(arm.y, Vector2(arm.x, arm.z).length()))
		check_near(pitch, Overview.PITCH, 1e-3, "looks down at the pitch")
		check_near(atan2(arm.x, arm.z), yaw, 1e-4, "from the side play faces")
		var rig := CameraRig.new()
		rig.position = at
		rig.pivot = pivot
		for corner: Vector2 in [b.position, b.end]:
			var p := Vector3(corner.x, lay.ground_y, corner.y)
			check(rig.project_ndc(p, 16.0 / 9.0).z > 0.0, "a corner in front of the camera")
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


## Moves the dog along a curve through the plaza's middle at time `t`.
func _run_curve(world: SimWorld, t: float, dt: float) -> void:
	var c := Vector3(35.0, 0.15, 22.0)  # coord-ok
	var at := c + Vector3(cos(t) * 6.0, 0.0, sin(t) * 6.0)
	world.dogs[0].velocity = (at - world.dogs[0].position) / dt
	world.dogs[0].position = at
