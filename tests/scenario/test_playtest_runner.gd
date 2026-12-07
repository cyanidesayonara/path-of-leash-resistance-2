extends TestCase
## A feel card played in the game (docs/specs/playtest.md) with stand-in
## sessions: Enter alone plays a whole card, retry starts a new session, a
## (no game) item starts none, and a bare fail asks once for a note.

const OUT := "user://test_playtest_runner"


func _card() -> PlaytestCard:
	return (
		PlaytestCard
		. parse(
			(
				JSON
				. stringify(
					{
						"title": "PR 9",
						"build": "source",
						"items":
						[
							{"do": "a", "expect": "b", "options": ["--players=2"]},
							{"do": "c", "expect": "d", "no_game": true},
							{"do": "e", "expect": "", "options": []},
						]
					}
				)
			)
		)
	)


func _runner(card: PlaytestCard) -> PlaytestRunner:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var runner := PlaytestRunner.new(card, OUT)
	runner.make_session = func(opts: Dictionary[String, String]) -> Node:
		var stand_in := Node.new()
		stand_in.set_meta("options", opts)
		return stand_in
	runner.quit = func() -> void: runner.set_meta("quit", true)
	return runner


## What the hub emits on Enter: the cursor's item, or finish when all played.
func _enter_on_hub(runner: PlaytestRunner) -> void:
	if runner.card.all_played():
		runner.finish()
	else:
		runner.start_item(runner.card.cursor)


func test_a_whole_card_on_enter_alone() -> void:
	var runner := _runner(_card())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(OUT + "/item-3.plr2"))
	for i in 3:
		_enter_on_hub(runner)
		if not runner.card.items[runner.current].no_game:
			runner.end_try()
		if i == 0:  # a real session saves its replay as it leaves; a stand-in does not
			FileAccess.open(OUT + "/item-1.plr2", FileAccess.WRITE).store_string("x")
		runner.submit("")
	check(runner.card.all_played(), "every item played")
	for it in runner.card.items:
		check_eq(it.result, "pass", "%s passed" % it.do_text)
	check_eq(runner.sessions_started, 2, "the (no game) item starts no session")
	check(runner.session == null, "back on the hub, no session")
	_enter_on_hub(runner)
	check(runner.has_meta("quit"), "Enter on a finished card quits")
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OUT + "/verdicts.json"))
	var items: Array = doc["items"]
	var first: Dictionary = items[0]
	check_eq(first["replay"], "item-1.plr2", "the replay is named")
	var second: Dictionary = items[1]
	check_eq(second["replay"], "", "no replay without a game")
	var third: Dictionary = items[2]
	check_eq(third["replay"], "", "no replay named when none was saved")
	runner.free()


func test_item_options_and_its_replay_path() -> void:
	var runner := _runner(_card())
	runner.start_item(0)
	var opts: Dictionary = runner.session.get_meta("options")
	check_eq(opts.get("players", ""), "2", "the item's option")
	check_eq(opts.get("save-replay", ""), OUT + "/item-1.plr2", "the replay goes to the folder")
	check_eq(runner.card.items[0].options.has("save-replay"), false, "the card is not changed")
	runner.free()


func test_retry_starts_a_fresh_session() -> void:
	var runner := _runner(_card())
	runner.start_item(0)
	var first := runner.session
	runner.end_try()
	check_eq(first.process_mode, Node.PROCESS_MODE_DISABLED, "paused while asking")
	runner.submit("r")
	check(runner.session != first, "a new session")
	check_eq(runner.sessions_started, 2, "two tries")
	runner.submit_pad("retry")
	check_eq(runner.sessions_started, 3, "the pad's B retries too")
	check_eq(runner.card.items[0].result, "", "no result yet")
	runner.free()


func test_a_bare_fail_asks_for_a_note_once() -> void:
	var runner := _runner(_card())
	runner.start_item(0)
	runner.end_try()
	runner.submit("f")
	check(runner.asking_note, "asks what felt wrong")
	check_eq(runner.card.items[0].result, "", "not recorded yet")
	runner.submit("  jitter at the pole ")
	check_eq(runner.card.items[0].result, "fail", "failed")
	check_eq(runner.card.items[0].note, "jitter at the pole", "with the note")
	check(not runner.asking_note, "asked once")
	runner.start_item(1)
	runner.submit("f no comment yet")
	check_eq(runner.card.items[1].note, "no comment yet", "a note after f needs no question")
	runner.free()


## Found in playtest: notes saying what went wrong were recorded as passes.
func test_a_note_alone_waits_for_pass_or_fail() -> void:
	var runner := _runner(_card())
	runner.start_item(0)
	runner.end_try()
	runner.submit("esc did nothing")
	check_eq(runner.card.items[0].result, "", "a note alone records nothing")
	runner.submit("")
	check_eq(runner.card.items[0].result, "", "Enter does not pass it")
	runner.submit("fine, it was the layout")
	check_eq(runner.card.items[0].result, "", "nor does a sentence starting with f")
	runner.submit("f")
	check_eq(runner.card.items[0].result, "fail", "f fails it")
	check_eq(runner.card.items[0].note, "esc did nothing", "with the note")
	check_eq(runner.pending_note, "", "the question is over")
	runner.start_item(1)
	runner.submit("no pad here")
	runner.submit_pad("retry")
	check_eq(runner.sessions_started, 1, "B on a (no game) item starts nothing")
	runner.submit_pad("skip")
	check_eq(runner.card.items[1].result, "skip", "the pad's Y skips it")
	check_eq(runner.card.items[1].note, "no pad here", "with the note")
	runner.start_item(2)
	runner.end_try()
	runner.submit("wrong layout")
	runner.submit("r")
	check_eq(runner.sessions_started, 3, "r starts the item again")
	check_eq(runner.pending_note, "", "and drops the question")
	runner.end_try()
	runner.submit("tight and quick")
	runner.submit_pad("pass")
	check_eq(runner.card.items[2].result, "pass", "the pad's A passes it")
	check_eq(runner.card.items[2].note, "tight and quick", "with the note")
	runner.free()


func test_no_retry_without_a_game_and_pad_answers() -> void:
	var runner := _runner(_card())
	runner.start_item(1)
	runner.submit("r")
	check_eq(runner.sessions_started, 0, "r on a (no game) item starts nothing")
	check_eq(runner.card.items[1].result, "", "and records nothing")
	runner.submit_pad("skip")
	check_eq(runner.card.items[1].result, "skip", "the pad's Y skips")
	runner.free()


func test_free_play_returns_to_the_hub() -> void:
	var runner := _runner(_card())
	runner.start_free_play()
	check(runner.session != null, "a session")
	runner.end_try()
	check(runner.session == null, "Esc ends it")
	check_eq(runner.hub.mode, PlaytestHub.Mode.HUB, "back on the hub")
	runner.submit("")
	check(
		not runner.card.items.any(func(it: PlaytestCard.Item) -> bool: return it.result != ""),
		"no verdict"
	)
	runner.free()


class FailingSession:
	extends Node
	signal failed(reason: String)

	func fail(reason: String) -> void:
		failed.emit(reason)


func test_a_session_that_cannot_start_skips_its_item() -> void:
	var runner := _runner(_card())
	runner.make_session = func(_opts: Dictionary[String, String]) -> Node:
		return FailingSession.new()
	runner.start_item(0)
	var s := runner.session
	check(s.is_connected("failed", runner._on_session_failed), "the runner listens")
	runner._on_session_failed("layout x: missing", s)
	check_eq(runner.card.items[0].result, "skip", "skipped")
	check_eq(runner.card.items[0].note, "could not start: layout x: missing", "with the reason")
	check(runner.session == null, "and the hub is back")
	runner.start_item(2)
	runner._on_session_failed("late", s)
	check(runner.session != null, "a stale failure from an old session is ignored")
	runner.free()


func test_the_pad_keeps_a_typed_fail() -> void:
	var runner := _runner(_card())
	runner.start_item(0)
	runner.end_try()
	runner.submit("f")
	runner.submit_pad("pass")
	check_eq(runner.card.items[0].result, "fail", "A at the note question keeps the fail")
	runner.free()
