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


func test_a_restarted_mission_keeps_the_try_going() -> void:
	var runner := _runner(_card())
	runner.make_session = func(_opts: Dictionary[String, String]) -> Node:
		return RestartingSession.new()
	runner.start_item(0)
	var old := runner.session
	var fresh := RestartingSession.new()
	runner.add_child(fresh)
	(old as RestartingSession).restart(fresh)
	check(runner.session == fresh, "the runner follows R to the fresh session")
	check(fresh.is_connected("restarted", runner._on_restarted), "and listens to it")
	runner.free()


func test_the_pad_keeps_a_typed_fail() -> void:
	var runner := _runner(_card())
	runner.start_item(0)
	runner.end_try()
	runner.submit("f")
	runner.submit_pad("pass")
	check_eq(runner.card.items[0].result, "fail", "A at the note question keeps the fail")
	runner.free()


class RecordingSession:
	extends Node
	var ticks := 0

	func flag() -> Replay:
		if ticks == 0:
			return null
		var r := Replay.new()
		r.players = 1
		for _i in ticks:
			r.record([InputFrame.make(Vector2.RIGHT)])
		return r


func _flagging_runner() -> PlaytestRunner:
	var runner := _runner(_card())
	runner.make_session = func(_opts: Dictionary[String, String]) -> Node:
		var s := RecordingSession.new()
		s.ticks = 3000
		return s
	for f: String in [
		"item-1-flag-1.plr2", "item-1-flag-2.plr2", "free-flag-1.plr2", "free-flag-2.plr2"
	]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(OUT.path_join(f)))
	return runner


func test_a_flag_pauses_asks_and_keeps_the_moment() -> void:
	var runner := _flagging_runner()
	runner.start_item(0)
	runner.flag_moment(false)
	check_eq(runner.hub.mode, PlaytestHub.Mode.FLAG, "the flag line opens")
	check_eq(runner.session.process_mode, Node.PROCESS_MODE_DISABLED, "over the paused game")
	var early: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OUT + "/verdicts.json"))
	var early_items: Array = early["items"]
	var early_first: Dictionary = early_items[0]
	var early_flags: Array = early_first["flags"]
	check_eq(early_flags.size(), 1, "saved before the note, so a crash on the line keeps it")
	runner.keep_flag("  the human spun twice ")
	check_eq(runner.hub.mode, PlaytestHub.Mode.PLAYING, "then play goes on")
	check_eq(runner.session.process_mode, Node.PROCESS_MODE_INHERIT, "unpaused")
	var flags := runner.card.items[0].flags
	check_eq(flags.size(), 1, "one flag on the item")
	check_eq(flags[0]["replay"], "item-1-flag-1.plr2", "its replay named")
	check_eq(flags[0]["note"], "the human spun twice", "its note")
	check_eq(flags[0]["seconds"], 25.0, "at 25 s")
	check_eq(flags[0]["from"], 5.0, "the moment is the last 20 s")
	var saved := ReplayFiles.read(OUT.path_join("item-1-flag-1.plr2"))
	check(saved != null and saved.tick_count() == 3000, "the session so far is saved")
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OUT + "/verdicts.json"))
	var items: Array = doc["items"]
	var first: Dictionary = items[0]
	var listed: Array = first["flags"]
	check_eq(listed.size(), 1, "and listed with the item's results at once")
	runner.free()


func test_the_pad_flags_without_a_note_and_flags_outlast_a_retry() -> void:
	var runner := _flagging_runner()
	runner.start_item(0)
	runner.flag_moment(true)
	check_eq(runner.hub.mode, PlaytestHub.Mode.PLAYING, "no line: play goes on")
	runner.end_try()
	runner.submit("r")
	runner.flag_moment(true)
	var flags := runner.card.items[0].flags
	check_eq(flags.size(), 2, "the retry's flag adds to the first")
	check_eq(flags[1]["replay"], "item-1-flag-2.plr2", "under its own name")
	check_eq(flags[0]["note"], "", "no note from the pad")
	runner.free()


func test_free_play_flags_and_nothing_to_flag_yet() -> void:
	var runner := _flagging_runner()
	runner.start_free_play()
	runner.flag_moment(false)
	check_eq(runner.hub.mode, PlaytestHub.Mode.FLAG, "free play flags too")
	runner.keep_flag("")
	check_eq(runner.hub.mode, PlaytestHub.Mode.FREE, "and goes back to free play")
	check_eq(runner.card.free_flags.size(), 1, "kept apart from the items")
	runner.flag_moment(true)
	check(runner.hub.flagged_showing(), "the pad's flag says so in play")
	runner.end_try()
	check(not runner.hub.flagged_showing(), "and the line is gone once the hub is back")
	runner.start_free_play()
	check_eq(runner.card.free_flags[0]["replay"], "free-flag-1.plr2", "as free-flag-1")
	check_eq(runner.card.free_flags[1]["replay"], "free-flag-2.plr2", "the next as free-flag-2")
	var s: RecordingSession = runner.session
	s.ticks = 0
	runner.flag_moment(false)
	check_eq(runner.hub.mode, PlaytestHub.Mode.FREE, "a session with no ticks has nothing to flag")
	check_eq(runner.card.free_flags.size(), 2, "and keeps nothing")
	runner.keep_flag("stray")
	check_eq(runner.card.free_flags.size(), 2, "a note with no flag waiting keeps nothing")
	check_eq(runner.card.free_flags[1]["note"], "", "nor changes the last one")
	runner.free()


class RestartingSession:
	extends Node
	signal restarted(fresh: Node)

	func restart(fresh: Node) -> void:
		restarted.emit(fresh)
