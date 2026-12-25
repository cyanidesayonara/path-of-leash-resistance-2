extends TestCase
## The web build's address and what leaves it (docs/specs/web-release.md):
## only the game's own files and listed values are taken from an address, a
## playtest's results go into one zip and come back on the next visit.

const DIR := "user://test_web_page"
const CARDS := "res://data/playtests"


func test_an_address_names_the_games_own_files() -> void:
	var got := WebPage.options_from("?mission=gotic_walk&players=2&lang=ca&unlock=1")
	check_eq(got.get("mission", ""), "res://data/missions/gotic_walk.json", "a walk by its name")
	check_eq(got.get("players", ""), "2", "players")
	check_eq(got.get("lang", ""), "ca", "a language")
	check_eq(got.get("unlock", ""), "1", "unlock")
	got = WebPage.options_from("?playtest=first")
	check_eq(got.get("playtest", ""), "res://data/playtests/first.json", "a card")
	check_eq(got.get("playtest-out", ""), "user://playtest/first", "its results' folder")


func test_an_address_cannot_ask_for_anything_else() -> void:
	for query: String in [
		"",
		"?",
		"?mission=../bosses/la_gavina",
		"?mission=no_such_walk",
		"?mission=res://data/missions/gotic_walk.json",
		"?playtest=",
		"?save-replay=x",
		"?save=user://save.json",
		"?drive=gotic",
		"?players=3",
		"?lang=xx&light=%6eight",
		"?playtest-out=user://",
	]:
		check_eq(WebPage.options_from(query).size(), 0, "nothing from '%s'" % query)


func test_every_card_is_whole_and_its_walks_exist() -> void:
	var files := DirAccess.get_files_at(CARDS)
	check(files.size() >= 3, "the first version's three cards")
	for f in files:
		var card := PlaytestCard.read(CARDS.path_join(f))
		check_eq(card.errors, [] as Array[String], "%s reads" % f)
		for it in card.items:
			check(it.do_text != "" and it.expect != "", "%s: %s says both" % [f, it.do_text])
			check(
				it.do_text.length() + it.expect.length() < 240, "%s: %s is short" % [f, it.do_text]
			)
			var mission: String = it.options.get("mission", "")
			check(mission == "" or ResourceLoader.exists(mission), "%s: %s" % [f, mission])


func test_results_go_in_one_zip_and_come_back() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var card := _card()
	card.record(0, "fail", "the human spun", "item-1.plr2")
	card.items[0].frames = {"fps": 58.5}
	card.add_flag(-1, {"note": "odd", "seconds": 4.0})
	card.machine = {"gpu": "a card"}
	card.write_results(DIR.path_join("verdicts.json"))
	var bytes := WebPage.zipped(DIR)
	check_eq(bytes.slice(0, 2).get_string_from_ascii(), "PK", "a zip")
	check(not FileAccess.file_exists(DIR.path_join("results.zip")), "no copy left in the folder")
	var again := _card()
	again.restore(FileAccess.get_file_as_string(DIR.path_join("verdicts.json")))
	check_eq(again.items[0].result, "fail", "the verdict is back")
	check_eq(again.items[0].note, "the human spun", "and its note")
	check_eq(again.items[0].frames.get("fps", 0.0), 58.5, "and how it ran")
	check_eq(again.free_flags.size(), 1, "and the flag")
	check_eq(again.cursor, 1, "the next one to play")


func test_another_cards_results_are_left_alone() -> void:
	var other := _card()
	other.title = "another"
	other.record(0, "pass", "")
	var card := _card()
	card.restore(other.results_json())
	card.restore("not json")
	card.restore("[]")
	check_eq(card.items[0].result, "", "nothing taken")


func test_the_meter_shows_a_stutter_the_average_hides() -> void:
	var m := FrameMeter.new()
	for _k in 200:
		m.frame(0.016)  # the first two seconds are left out
	for k in 1000:
		m.frame(0.1 if k % 10 == 0 else 0.016)
	var got := m.report()
	var slow: float = got["slow_percent"]
	check_near(slow, 10.0, 1.5, "one frame in ten was slow")
	check_eq(got["p95_ms"], 100, "and shows at the 95th")
	check_eq(FrameMeter.new().report().size(), 0, "nothing measured, nothing said")


static func _card() -> PlaytestCard:
	var card := PlaytestCard.new()
	card.title = "one"
	for _k in 2:
		card.items.append(PlaytestCard.Item.new())
	return card


func test_a_long_item_list_is_drawn_whole_in_a_small_window() -> void:
	check_near(
		PlaytestHub.hub_scale(Vector2(1080, 400), Vector2(1248, 688)), 1.0, 0.0001, "never up"
	)
	check_near(
		PlaytestHub.hub_scale(Vector2(1080, 640), Vector2(928, 508)), 0.79375, 0.0001, "whole"
	)
	check_near(
		PlaytestHub.hub_scale(Vector2.ZERO, Vector2(928, 508)), 1.0, 0.0001, "not laid out yet"
	)
