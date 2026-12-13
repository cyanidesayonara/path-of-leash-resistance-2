extends TestCase
## Versioned SaveProgress persistence, fixture loading, and non-regressing stars.

const FIXTURE := "res://tests/fixtures/saves/v1_sample.json"


func test_loads_v1_fixture_and_preserves_highest_stars() -> void:
	var sp := SaveProgress.load_save(FIXTURE)
	check_eq(sp.version, SaveProgress.VERSION, "v1 fixture migrated to current version")
	check_eq(sp.dog_breed, "galgo", "restores saved breed")
	check(not sp.muted, "v1 migration defaults muted to false")
	check_eq(sp.light, "", "v1 migration defaults light to empty")
	check_eq(sp.camera_mode, "", "v1 migration defaults camera_mode to empty")
	check_eq(sp.stars_for("res://data/missions/first_walk.json"), 3, "first_walk 3 stars")
	check_eq(sp.stars_for("res://data/missions/el_barri.json"), 2, "el_barri 2 stars")
	check_eq(sp.total_stars(), 5, "total stars is 5")
	check(
		not sp.record_walk("res://data/missions/first_walk.json", 1),
		"lower star run does not overwrite 3 stars"
	)
	check_eq(sp.stars_for("res://data/missions/first_walk.json"), 3, "still 3 stars")
	check(
		sp.record_walk("res://data/missions/el_barri.json", 3),
		"higher star run improves saved stars"
	)
	check_eq(sp.total_stars(), 6, "total stars updated to 6")


func test_round_trip_disk_save_and_v0_migration() -> void:
	var legacy := SaveProgress.from_dict(
		{"walks": {"res://data/missions/festa_de_gracia.json": 2}, "dog_breed": "corgi"}
	)
	check_eq(legacy.stars_for("res://data/missions/festa_de_gracia.json"), 2, "v0 int stars kept")
	check_eq(legacy.dog_breed, "corgi", "v0 breed kept")
	legacy.muted = true
	legacy.light = "golden"
	legacy.camera_mode = "street"
	var tmp := "user://test_save_progress.json"
	check_eq(legacy.save_to(tmp), OK, "save_to succeeds")
	var loaded := SaveProgress.load_save(tmp)
	check_eq(loaded.stars_for("res://data/missions/festa_de_gracia.json"), 2, "disk round-trip")
	check_eq(loaded.dog_breed, "corgi", "disk round-trip breed")
	check(loaded.muted, "disk round-trip muted")
	check_eq(loaded.light, "golden", "disk round-trip light")
	check_eq(loaded.camera_mode, "street", "disk round-trip camera_mode")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))


func test_mission_menu_formats_star_badges() -> void:
	check_eq(MissionMenu.star_badge(0), "[---]", "0 stars badge")
	check_eq(MissionMenu.star_badge(2), "[**-]", "2 stars badge")
	check_eq(MissionMenu.star_badge(3), "[***]", "3 stars badge")
