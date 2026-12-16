extends TestCase
## Readable at a distance (backlog T14): view/readable.gd's projection and
## floors against hand-worked numbers. Measuring marked nodes in a live
## scene, and the raycast for buildings in the way, are held by the drives
## with a `readable` step and by tests/tools/test_readable.py's plants.

const FOV := 60.0
const NEAR := 0.05


func test_a_point_ahead_lands_in_the_middle() -> void:
	var at := Readable.screen_point(Transform3D.IDENTITY, FOV, NEAR, Vector3(0, 0, -10))
	check_vec_near(Vector3(at.x, at.y, 0), Vector3(960, 540, 0), 0.01, "the screen's centre")


func test_height_on_screen_follows_distance_and_field_of_view() -> void:
	# 0.76 m tall at 20 m, 60 degrees over 1080 rows
	var top := Readable.screen_point(Transform3D.IDENTITY, FOV, NEAR, Vector3(0, 0.38, -20))
	var bottom := Readable.screen_point(Transform3D.IDENTITY, FOV, NEAR, Vector3(0, -0.38, -20))
	var want := 0.76 * 1080.0 / (2.0 * 20.0 * tan(deg_to_rad(30.0)))
	check_near(bottom.y - top.y, want, 0.01, "%.1f px" % want)
	check(top.y < bottom.y, "up is up on screen")


func test_a_point_behind_the_camera_is_nowhere() -> void:
	var at := Readable.screen_point(Transform3D.IDENTITY, FOV, NEAR, Vector3(0, 0, 5))
	check(not is_finite(at.x), "behind: off every screen")


func test_a_turned_camera_is_followed() -> void:
	var view := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(3, 0, 0))
	# turned a quarter left it looks down -x; a point 10 m that way is centred
	var at := Readable.screen_point(view, FOV, NEAR, Vector3(-7, 0, 0))
	check_vec_near(Vector3(at.x, at.y, 0), Vector3(960, 540, 0), 0.01, "centred after the turn")


func test_judge_says_why() -> void:
	var m := {"id": "plaza_sol", "kind": "place_label", "px": 20.0, "in_frame": true, "seen": true}
	check_eq(Readable.judge(m), "", "over the floor")
	m["px"] = 12.0
	check(Readable.judge(m).contains("floor for a place_label is 18"), "under the floor")
	m["seen"] = false
	check_eq(Readable.judge(m), "hidden behind something solid", "hidden")
	m["in_frame"] = false
	check_eq(Readable.judge(m), "out of frame", "out of frame first")
	m = {"id": "Tibidabo", "kind": "landmark", "px": 39.0, "in_frame": true, "seen": true}
	check(Readable.judge(m).contains("floor for a landmark is 40"), "a landmark's own floor")
