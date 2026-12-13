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
