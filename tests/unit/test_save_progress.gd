extends TestCase
## Versioned SaveProgress persistence, fixture loading, and non-regressing stars.

const FIXTURE := "res://tests/fixtures/saves/v1_sample.json"
const FIXTURE_V2 := "res://tests/fixtures/saves/v2_sample.json"


func test_loads_v1_fixture_and_preserves_highest_stars() -> void:
	var sp := SaveProgress.load_save(FIXTURE)
	check_eq(sp.version, SaveProgress.VERSION, "v1 fixture migrated to current version")
	check_eq(sp.dog_breed, "galgo", "restores saved breed")
	check(not sp.muted, "v1 migration defaults muted to false")
	check_eq(sp.light, "", "v1 migration defaults light to empty")
	check_eq(sp.camera_mode, "", "v1 migration defaults camera_mode to empty")
	check_eq(sp.last_station, SaveProgress.START_STATION, "v1 migration opens the map on the start")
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


func test_v2_fixture_migrates_to_v3_with_the_start_station() -> void:
	var sp := SaveProgress.load_save(FIXTURE_V2)
	check_eq(sp.version, SaveProgress.VERSION, "v2 fixture migrated to the current version")
	check_eq(sp.last_station, SaveProgress.START_STATION, "v2 opens the map on Gràcia")
	check(sp.muted, "v2 muted kept")
	check_eq(sp.camera_mode, "street", "v2 camera kept")
	check(sp.has_progress(), "a save with a finished walk offers Continue")
	check(not SaveProgress.new().has_progress(), "a new save offers Play")
	var tmp := "user://test_save_progress_v3.json"
	sp.save_station("park_guell", tmp)
	check_eq(SaveProgress.load_save(tmp).last_station, "park_guell", "the station round-trips")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))


func test_the_intro_is_seen_once() -> void:
	var sp := SaveProgress.new()
	check(not sp.intro_seen, "a new save has not seen the intro")
	var tmp := "user://test_intro_seen.json"
	sp.save_intro_seen(tmp)
	check(SaveProgress.load_save(tmp).intro_seen, "seen, kept")
	check(not sp.has_progress(), "seeing it is not progress: the title still says Play")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	var old := SaveProgress.load_save("res://tests/fixtures/saves/v2_sample.json")
	check(not old.intro_seen, "an older save has not seen it")


func test_v3_fixture_migrates_to_v4_with_an_empty_llista() -> void:
	var sp := SaveProgress.load_save("res://tests/fixtures/saves/v3_sample.json")
	check_eq(sp.version, SaveProgress.VERSION, "v3 migrated")
	check_eq(sp.last_station, "gotic", "v3 station kept")
	check_eq(sp.stars_for("res://data/missions/first_walk.json"), 3, "v3 stars kept")
	check(sp.intro_seen, "v3 intro kept")
	check(sp.llista.is_empty(), "v3 has met no Llista item")


func test_v4_save_keeps_its_list_and_has_not_said_its_stamps() -> void:
	var sp := SaveProgress.load_save("res://tests/fixtures/saves/v4_sample.json")
	check_eq(sp.version, SaveProgress.VERSION, "v4 migrated")
	check_eq(sp.stars_for("res://data/missions/gotic_walk.json"), 3, "v4 stars kept")
	check_eq(sp.llista_met("gotic"), ["reial"] as Array[String], "v4 list kept")
	check_eq(Array(sp.arrived), ["gracia", "gotic"], "v4 arrivals kept")
	check(not sp.stamps_known, "v4 has not said which stamps it showed")
	check(sp.stamps.is_empty(), "and holds none")


func test_llista_items_are_kept_once_and_round_trip() -> void:
	var sp := SaveProgress.new()
	check(sp.record_llista("gracia", ["a", "b"] as Array[String]), "new items grow the list")
	check(not sp.record_llista("gracia", ["b"] as Array[String]), "a met item is not new")
	check(sp.has_progress(), "a met item is progress")
	var tmp := "user://test_save_llista.json"
	sp.save_to(tmp)
	var back := SaveProgress.load_save(tmp)
	check_eq(back.llista_met("gracia"), ["a", "b"] as Array[String], "met items round-trip")
	check(back.llista_met("gotic").is_empty(), "an untouched list is empty")
	var broken := SaveProgress.from_dict(
		{"version": 4, "llista": {"gracia": "a", "gotic": [1, "x", "x"]}}
	)
	check(broken.llista_met("gracia").is_empty(), "a list that is not an array is dropped")
	check_eq(broken.llista_met("gotic"), ["x"] as Array[String], "bad and repeated ids are dropped")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))


func test_each_arrival_plays_once_and_is_kept() -> void:
	var sp := SaveProgress.new()
	var tmp := "user://test_save_arrival.json"
	check(sp.record_arrival("gotic", tmp), "the first arrival plays")
	check(not sp.record_arrival("gotic", tmp), "the second does not")
	check(SaveProgress.load_save(tmp).arrived.has("gotic"), "kept in the save")
	check(
		SaveProgress.load_save(FIXTURE_V2).arrived.is_empty(), "an older save has arrived nowhere"
	)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))


func test_stamps_shown_are_kept_and_an_older_save_has_not_said() -> void:
	var sp := SaveProgress.new()
	check(sp.stamps_known, "a new save knows it has shown none")
	check(sp.record_stamp("gracia", ""), "the first time")
	check(not sp.record_stamp("gracia", ""), "only once")
	var back := SaveProgress.from_dict(sp.to_dict())
	check_eq(Array(back.stamps), ["gracia"], "kept")
	check(back.stamps_known, "a version 5 save says")
	var old := sp.to_dict()
	old.erase("stamps")
	old["version"] = 4
	check(not SaveProgress.from_dict(old).stamps_known, "a version 4 save has not said")
