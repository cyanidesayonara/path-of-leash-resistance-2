extends TestCase
## DioramaFlythrough smooth camera orbit, altitude bounds, and Esc exit.


func test_flythrough_orbits_above_ground_and_loops_cleanly() -> void:
	var ft := DioramaFlythrough.new()
	ft.configure(Rect2(-120.0, -165.0, 240.0, 330.0), 0.0)
	check(not ft.active, "inactive initially")
	ft.start()
	check(ft.active, "active after start")
	var p0 := ft.camera_position()
	check(p0.y > 10.0, "flies safely above street level")
	ft.step(6.0)
	var p1 := ft.camera_position()
	check(p0.distance_to(p1) > 15.0, "moves smoothly across the barri")
	ft.step(DioramaFlythrough.LOOP_SECONDS - 6.0)
	check(ft.camera_position().distance_to(p0) < 0.05, "loops back to start cleanly")
	var cam := Camera3D.new()
	ft.apply(cam)
	check(cam.transform.origin.distance_to(ft.camera_position()) < 1e-3, "applies to camera")
	cam.free()
	ft.stop()
	check(not ft.active, "stops cleanly")


func test_esc_exits_flythrough_and_is_consumed() -> void:
	var sess := Session.new()
	sess.flythrough.start()
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	check(sess.handle_unhandled_key(ev), "Esc consumed while flythrough is active")
	check(not sess.flythrough.active, "Esc stops flythrough")
	check(not sess.handle_unhandled_key(ev), "second Esc passes through")
	sess.free()
