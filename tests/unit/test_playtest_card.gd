extends TestCase
## The feel card inside the game (docs/specs/playtest.md): reading card.json,
## the option allow-list, the answer grammar shared with tools/play.py, the
## hub's cursor, and results.json.

const CARD := """{
	"title": "PR 7: bars", "build": "CI build of c1040a1",
	"items": [
		{"do": "walk round the bench", "expect": "it lies on top", "no_game": false,
		"options": ["--players=2", "--overlay=1"]},
		{"do": "read the comment", "expect": "", "no_game": true, "options": []},
		{"do": "run a lap", "expect": "it wraps", "options": ["--camera=street"]}
	]
}"""


func test_reads_a_card() -> void:
	var card := PlaytestCard.parse(CARD)
	check_eq(card.errors.size(), 0, "no errors: %s" % [card.errors])
	check_eq(card.title, "PR 7: bars", "title")
	check_eq(card.build, "CI build of c1040a1", "build")
	check_eq(card.items.size(), 3, "three items")
	check_eq(
		card.items[0].options,
		{"players": "2", "overlay": "1"} as Dictionary[String, String],
		"options"
	)
	check(card.items[1].no_game, "a (no game) item")
	check(not card.items[2].no_game, "no_game defaults to false")


func test_bad_cards_are_errors_not_crashes() -> void:
	for text: String in ["", "[]", '{"items": 3}', '{"items": []}', '{"items": [1]}']:
		var card := PlaytestCard.parse(text)
		check(not card.errors.is_empty(), "%s is refused" % text)
	check(not PlaytestCard.read("user://no/such/card.json").errors.is_empty(), "a missing file")


func test_only_allowed_options() -> void:
	var errors: Array[String] = []
	var opts := PlaytestCard.parse_options(
		["--players=2", "--drive=res://x.json", "--out=C:/", "--shot=a.png", "players=3", 7], errors
	)
	check_eq(opts, {"players": "2"} as Dictionary[String, String], "only players passes")
	check_eq(errors.size(), 5, "every other one is reported")
	errors.clear()
	opts = (
		PlaytestCard
		. parse_options(
			[
				"--replay=user://replays/last.plr2",
				"--layout=res://data/layouts/test_street.json",
				"--replay=//host/share/x.plr2",
				"--layout=C:/Users/x.json",
			],
			errors
		)
	)
	check_eq(opts.size(), 2, "game folders pass")
	check_eq(errors.size(), 2, "disk and network paths do not")
	errors.clear()
	opts = PlaytestCard.parse_options(
		["--lens=full", "--gi=ssil", "--outline=1", "--view=overview"], errors
	)
	check_eq(opts.size(), 4, "the look's options pass (backlog 20)")
	check_eq(errors.size(), 0, "none refused")


## The same cases as tests/tools/test_play.py, EnterTest.test_answers.
func test_answers_match_play_py() -> void:
	var cases: Array = [
		["", "pass", ""],
		["  ", "pass", ""],
		["p", "pass", ""],
		["F", "fail", ""],
		["f rope went through the bench", "fail", "rope went through the bench"],
		["s no pad here", "skip", "no pad here"],
		["r", "retry", ""],
		["p felt great", "pass", "felt great"],
		["felt great", "note", "felt great"],
		["esc did nothing", "note", "esc did nothing"],
	]
	for c: Array in cases:
		var text: String = c[0]
		check_eq(PlaytestCard.answer(text), [c[1], c[2]] as Array[String], "answer(%s)" % text)
	check_eq(PlaytestCard.answer("r", false), ["", ""] as Array[String], "no retry on offer")


## A note alone never passes by itself: only p or f answers it.
## The same cases as tests/tools/test_play.py; found in review: a
## first-letter match read "fine" as a fail.
func test_only_a_letter_or_the_word_answers_a_note() -> void:
	var cases: Array = [
		["p", "pass"],
		[" F ", "fail"],
		["skip", "skip"],
		["r", "retry"],
		["", ""],
		["fine", ""],
		["fine, it was the layout", ""],
		["pretty broken", ""],
		["ok", ""],
	]
	for c: Array in cases:
		var text: String = c[0]
		var want: String = c[1]
		check_eq(PlaytestCard.note_result(text), want, "note_result(%s)" % text)
	check_eq(PlaytestCard.note_result("r", false), "", "no retry on offer")


func test_cursor_follows_the_next_unplayed_item() -> void:
	var card := PlaytestCard.parse(CARD)
	check_eq(card.cursor, 0, "starts on the first")
	card.record(0, "pass", "")
	check_eq(card.cursor, 1, "moves to the next unplayed")
	card.record(2, "fail", "jitter")
	check_eq(card.cursor, 1, "skips played items")
	card.record(1, "skip", "")
	check(card.all_played(), "all played")
	check_eq(card.cursor, 1, "stays on the last one played")
	card.move_cursor(-2)
	check_eq(card.cursor, 2, "wraps round")
	card.record(0, "retry", "")
	check_eq(card.items[0].result, "pass", "retry is not a result")


func test_results_round_trip() -> void:
	var card := PlaytestCard.parse(CARD)
	card.record(0, "pass", "nice", "item-1.plr2")
	card.record(2, "fail", 'the rope "jumps"')
	var path := "user://test_playtest_results.json"
	check_eq(card.write_results(path), OK, "written")
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var got: Array = doc["items"]
	check_eq(got.size(), 3, "one entry per item")
	var first: Dictionary = got[0]
	check_eq(first["replay"], "item-1.plr2", "replay name")
	var unplayed: Dictionary = got[1]
	check_eq(unplayed["result"], "", "unplayed is empty")
	var third: Dictionary = got[2]
	check_eq(third["note"], 'the rope "jumps"', "notes survive quotes")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
