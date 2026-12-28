extends TestCase
## CameraRig and ControlFrame unit tests (docs/specs/camera.md):
## modes by situation (follow, street, shoulder, side), zoom/pitch coupling,
## held control frame lock/re-lock/blend, and projection helpers.


func test_all_four_camera_modes_parse_cycle_and_differ_in_framing() -> void:
	check_eq(CameraRig.parse_mode("follow"), CameraRig.Mode.FOLLOW, "parse follow")
	check_eq(CameraRig.parse_mode("street"), CameraRig.Mode.STREET, "parse street")
	check_eq(CameraRig.parse_mode("shoulder"), CameraRig.Mode.SHOULDER, "parse shoulder")
	check_eq(CameraRig.parse_mode("side"), CameraRig.Mode.SIDE, "parse side")
	check_eq(CameraRig.next_mode(CameraRig.Mode.FOLLOW), CameraRig.Mode.SHOULDER, "cycle 1")
	check_eq(CameraRig.next_mode(CameraRig.Mode.SHOULDER), CameraRig.Mode.STREET, "cycle 2")
	check_eq(CameraRig.next_mode(CameraRig.Mode.STREET), CameraRig.Mode.SIDE, "cycle 3")
	check_eq(CameraRig.next_mode(CameraRig.Mode.SIDE), CameraRig.Mode.SURVEILLANCE, "cycle 4")
	check_eq(CameraRig.next_mode(CameraRig.Mode.SURVEILLANCE), CameraRig.Mode.FOLLOW, "wraps")
	var dog := Vector3(10.0, 0.15, 4.0)
	var human := Vector3(7.0, 0.15, 4.0)
	var mid := Vector3(8.5, 0.4, 4.0)
	var rigs: Dictionary[int, CameraRig] = {}
	for m: int in [
		CameraRig.Mode.FOLLOW,
		CameraRig.Mode.STREET,
		CameraRig.Mode.SHOULDER,
		CameraRig.Mode.SIDE,
	]:
		var rig := CameraRig.new()
		rig.set_mode(m as CameraRig.Mode)
		rig.snap_single(dog, human, mid)
		rigs[m] = rig
	check(
		rigs[CameraRig.Mode.STREET].pitch_deg > rigs[CameraRig.Mode.FOLLOW].pitch_deg,
		"street pitch higher than follow"
	)
	check(
		rigs[CameraRig.Mode.SHOULDER].distance < rigs[CameraRig.Mode.FOLLOW].distance,
		"shoulder closer than follow"
	)
	check(
		rigs[CameraRig.Mode.SIDE].pitch_deg < rigs[CameraRig.Mode.SHOULDER].pitch_deg + 5.0,
		"side-on is low pitch"
	)


func test_control_frame_holds_yaw_while_direction_held_and_relocks_on_release() -> void:
	var cf := ControlFrame.new()
	var dt := 1.0 / 60.0
	# Hold north while camera yaws 60 degrees: world direction must stay locked!
	var cam_yaw := 0.0
	var first := cf.to_world(Vector2(0.0, -1.0), cam_yaw, dt)
	var max_turn := 0.0
	for _f in 60:
		cam_yaw += deg_to_rad(1.0)
		var w := cf.to_world(Vector2(0.0, -1.0), cam_yaw, dt)
		max_turn = maxf(max_turn, absf(first.angle_to(w)))
	check(
		max_turn < deg_to_rad(1.0),
		"held direction stays locked (turn %.2f deg)" % rad_to_deg(max_turn)
	)
	# Release stick into dead zone: re-locks and blends to new camera yaw over 0.25 s.
	for _f in 20:
		cf.to_world(Vector2.ZERO, cam_yaw, dt)
	var after := cf.to_world(Vector2(0.0, -1.0), cam_yaw, dt)
	check(
		absf(first.angle_to(after)) > deg_to_rad(45.0),
		"after release, control frame aligns with new camera yaw"
	)


func test_control_frame_relocks_on_sharp_direction_reversal() -> void:
	var cf := ControlFrame.new()
	var dt := 1.0 / 60.0
	cf.to_world(Vector2(0.0, -1.0), 0.0, dt)
	var new_cam := deg_to_rad(50.0)
	# Snap stick > 70 degrees to the opposite direction -> triggers re-lock.
	for _f in 20:
		cf.to_world(Vector2(0.0, 1.0), new_cam, dt)
	check_near(cf.current_yaw(), new_cam, deg_to_rad(5.0), "re-locked on sharp turn")


func test_project_ndc_places_pivot_at_center() -> void:
	var rig := CameraRig.new()
	rig.set_mode(CameraRig.Mode.STREET)  # it looks right at them
	rig.snap_single(Vector3(10.0, 0.15, 4.0), Vector3(7.0, 0.15, 4.0), Vector3(8.5, 0.4, 4.0))
	var ndc := rig.project_ndc(rig.pivot, 16.0 / 9.0)
	check(ndc.z > 0.0, "pivot in front of camera")
	check_near(ndc.x, 0.0, 1e-3, "pivot horizontally centered")
	check_near(ndc.y, 0.0, 1e-3, "pivot vertically centered")


## The street ahead fills the picture, and nobody drops off its foot.
func test_the_follow_camera_shows_the_street_over_the_pair() -> void:
	var dog := Vector3(10.0, 0.15, 0.0)
	var human := Vector3(10.0, 0.15, 5.0)
	var rig := CameraRig.new()
	rig.snap_single(dog, human, dog.lerp(human, 0.5))
	var aspect := 16.0 / 9.0
	var feet := rig.project_ndc(human, aspect)
	check(feet.y > -0.92 and feet.y < -0.4, "the human's feet stand low (%.2f)" % feet.y)
	check(rig.project_ndc(dog, aspect).y < 0.1, "the dog is no higher than the middle")
	var house := dog + (dog - human).normalized() * 25.0 + Vector3.UP * 6.0
	check(rig.on_screen(house, aspect), "a second floor 25 m up the street is in the picture")
	# from high up there is nothing over them to see
	var above := Vector3(10.0, 12.0, 6.0)
	check(CameraLook.over(dog, above).distance_to(dog) < 0.01, "from above it looks at them")
