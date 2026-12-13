extends TestCase
## Diorama photo mode (P key): freezes play, orbits and zooms cleanly within bounds.


func test_photo_mode_enters_orbits_zooms_and_clamps() -> void:
	var pm := PhotoMode.new()
	check(not pm.active, "inactive initially")
	pm.enter(Vector3(10.0, 0.6, 10.0), Vector3(10.0, 8.0, 22.0))
	check(pm.active, "active after enter")
	var p0 := pm.camera_position()
	pm.step(Vector2(1.0, 0.5), -0.5, 0.5)
	var p1 := pm.camera_position()
	check(p0.distance_to(p1) > 1.0, "orbit moves camera position")
	pm.step(Vector2.ZERO, -10.0, 2.0)
	check_near(pm.dist, PhotoMode.MIN_DIST, 1e-3, "zoom clamps at MIN_DIST")
	pm.step(Vector2.ZERO, 10.0, 10.0)
	check_near(pm.dist, PhotoMode.MAX_DIST, 1e-3, "zoom clamps at MAX_DIST")
	pm.exit()
	check(not pm.active, "inactive after exit")


func test_enter_from_camera_preserves_exact_camera_angle() -> void:
	var cam := Camera3D.new()
	var start_pos := Vector3(10.0, 9.0, 22.0)
	var start_look := Vector3(12.0, 1.5, 10.0)
	cam.transform = Transform3D(Basis.looking_at(start_look - start_pos, Vector3.UP), start_pos)
	var before_pos := cam.transform.origin
	var before_fwd := -cam.transform.basis.z
	var pm := PhotoMode.new()
	pm.enter_from_camera(cam, Vector3(10.0, 0.6, 10.0))
	pm.apply(cam)
	check(cam.transform.origin.distance_to(before_pos) < 1e-3, "position preserved on entry")
	check((-cam.transform.basis.z).dot(before_fwd) > 0.9999, "camera pitch/yaw preserved on entry")
	cam.free()


func test_esc_closing_photo_mode_is_consumed_by_session() -> void:
	var sess := Session.new()
	sess.photo_mode.enter(Vector3.ZERO, Vector3(0.0, 8.0, 12.0))
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	check(sess.handle_unhandled_key(ev), "Esc consumed while photo mode is active")
	check(not sess.photo_mode.active, "Esc exits photo mode")
	check(not sess.handle_unhandled_key(ev), "Esc passes through once photo mode is closed")
	sess.free()
