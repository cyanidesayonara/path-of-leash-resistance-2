class_name PlaytestRunner
extends Node
## Plays a feel card in one window (docs/specs/playtest.md): the hub, a
## fresh Session per try with the item's options, the verdict line, and
## verdicts.json after every verdict. Started by `--playtest=<card.json>
## --playtest-out=<dir>` from tools/play.py.

## The game's verdicts; play.py writes its own results.json beside it.
const RESULTS_FILE := "verdicts.json"
## The option that marks a session as a playtest's try, kept across R and a
## switch of walk: Esc then belongs to the hub, never to the pause menu.
const IN_PLAYTEST := "in-playtest"
## A flag keeps the session from its start, since a replay cannot start
## mid-session; the moment is its last FLAG_WINDOW seconds.
const FLAG_WINDOW := 20.0

var card: PlaytestCard
var out_dir := ""
var hub: PlaytestHub
## The running session, or null on the hub.
var session: Node
## The item being tried, or -1 in free play and on the hub.
var current := -1
## True while the verdict line asks what felt wrong after a bare fail.
var asking_note := false
## A note typed on its own, waiting for pass or fail; "" when none.
var pending_note := ""
## Builds a session from options; tests swap in a stand-in.
var make_session: Callable
## Called to end the program; tests swap in a stand-in.
var quit: Callable
## How many sessions were started, for tests.
var sessions_started := 0

var _panel: FeelCardPanel
var _meter: FrameMeter
## The flag just made, in card's list, waiting for its note; empty when none.
var _open_flag: Dictionary = {}


func _init(p_card: PlaytestCard, p_out_dir: String) -> void:
	card = p_card
	out_dir = p_out_dir
	make_session = _new_session
	quit = _quit
	hub = PlaytestHub.new()
	add_child(hub)
	hub.start_item.connect(start_item)
	hub.free_play.connect(start_free_play)
	hub.finish.connect(finish)
	hub.end_try.connect(end_try)
	hub.verdict_text.connect(submit)
	hub.verdict_pad.connect(submit_pad)
	hub.flag.connect(flag_moment)
	hub.flag_note.connect(keep_flag)
	hub.show_hub(card)


## In a browser there is no program to end and no folder to look in: what an
## earlier visit played is kept, and finishing downloads the results.
func on_the_web() -> void:
	card.restore(FileAccess.get_file_as_string(out_dir.path_join(RESULTS_FILE)))
	card.machine = WebPage.machine()
	quit = _hand_over
	hub.on_web = true
	hub.show_hub(card)


func _process(delta: float) -> void:
	if _meter != null and session != null and session.can_process():
		_meter.frame(delta)


func start_item(index: int) -> void:
	if index < 0 or index >= card.items.size():
		return
	current = index
	asking_note = false
	pending_note = ""
	var it := card.items[index]
	if it.no_game:
		hub.show_verdict(it)
		return
	var opts := it.options.duplicate()
	opts["save-replay"] = out_dir.path_join(_replay_name(index))
	_start_session(opts, _card_text(index))
	hub.show_playing()


func start_free_play() -> void:
	current = -1
	_start_session({}, "%s\n\n%s" % [card.title, PlaytestHub.FREE_HELP])
	hub.show_playing(true)


## Esc or Start during a try: pause and ask; in free play, back to the hub.
func end_try() -> void:
	if current == -1:
		_end_session()
		hub.show_hub(card)
		return
	if session != null:
		session.process_mode = Node.PROCESS_MODE_DISABLED
	hub.show_verdict(card.items[current])


## M (or the pad's Back) in play: keep the session so far as a replay,
## saved and listed in verdicts.json at once, so a crash with the note line
## open keeps it. M pauses and asks for a note; the pad plays on.
func flag_moment(quick: bool) -> void:
	if session == null or not session.has_method("flag"):
		return
	var got: Variant = session.call("flag")
	if not got is Replay:
		hub.show_flagged("Nothing to flag yet.")
		return
	var replay: Replay = got
	var ticks := replay.tick_count()
	var seconds := ticks / float(SimClock.HZ)
	var k := card.flag_count(current) + 1
	var file := (
		"free-flag-%d.plr2" % k if current == -1 else "item-%d-flag-%d.plr2" % [current + 1, k]
	)
	var err := ReplayFiles.save(replay, out_dir.path_join(file)) if out_dir != "" else FAILED
	if err != OK:
		printerr("playtest: could not save the flagged moment (%s)" % error_string(err))
		file = ""
	_open_flag = {
		"replay": file,
		"tick": ticks,
		"seconds": snappedf(seconds, 0.01),
		"from": snappedf(maxf(0.0, seconds - FLAG_WINDOW), 0.01),
		"note": "",
	}
	card.add_flag(current, _open_flag)
	_write_results()
	if quick:
		keep_flag("")
		return
	session.process_mode = Node.PROCESS_MODE_DISABLED
	hub.show_flag(seconds)


## The note for the moment just flagged; play goes on.
func keep_flag(note: String) -> void:
	if _open_flag.is_empty():
		return
	_open_flag["note"] = note.strip_edges()
	var seconds: float = _open_flag["seconds"]
	_open_flag = {}
	_write_results()
	if session != null:
		session.process_mode = Node.PROCESS_MODE_INHERIT
	if hub.mode == PlaytestHub.Mode.FLAG:
		hub.show_playing(hub.flag_from == PlaytestHub.Mode.FREE)
	hub.show_flagged("Flagged at %s." % PlaytestHub.clock(seconds))


## A typed line from the verdict line.
func submit(text: String) -> void:
	if current == -1:
		return
	if asking_note:
		_record("fail", text.strip_edges())
		return
	var it := card.items[current]
	if pending_note != "":
		_answer_note(PlaytestCard.note_result(text, not it.no_game))
		return
	var got := PlaytestCard.answer(text, not it.no_game)
	if got[0] == "":
		hub.show_verdict(it)
	elif got[0] == "retry":
		start_item(current)
	elif got[0] == "note":
		pending_note = got[1]
		hub.show_which(it, pending_note)
	elif got[0] == "fail" and got[1] == "":
		asking_note = true
		hub.show_verdict(it, true)
	else:
		_record(got[0], got[1])


## A pad button on the verdict line: no note. While a typed fail waits for
## its note, any button keeps the fail; while a typed note waits for its
## result, the button gives it one.
func submit_pad(result: String) -> void:
	if current == -1:
		return
	if asking_note:
		_record("fail", "")
		return
	if pending_note != "":
		_answer_note(result if not (result == "retry" and card.items[current].no_game) else "")
		return
	if result == "retry":
		if not card.items[current].no_game:
			start_item(current)
		return
	_record(result, "")


## The result for the note waiting in pending_note: "" asks again, retry
## starts the item again (the note goes with the try it was about).
func _answer_note(result: String) -> void:
	var it := card.items[current]
	if result == "":
		hub.show_which(it, pending_note)
	elif result == "retry":
		start_item(current)
	else:
		_record(result, pending_note)


func finish() -> void:
	_end_session()
	_write_results()
	quit.call()


func _record(result: String, note: String) -> void:
	var it := card.items[current]
	_end_session()  # the session saves its replay here, if it ran a tick
	var replay := _replay_name(current)
	if it.no_game or not FileAccess.file_exists(out_dir.path_join(replay)):
		replay = ""
	card.record(current, result, note, replay)
	it.frames = _meter.report() if _meter != null and not it.no_game else {}
	current = -1
	asking_note = false
	pending_note = ""
	_write_results()
	hub.show_hub(card)


func _start_session(opts: Dictionary[String, String], text: String) -> void:
	_end_session()
	var marked: Dictionary[String, String] = opts.duplicate()
	marked[IN_PLAYTEST] = "1"
	session = make_session.call(marked)
	_watch(session)
	add_child(session)
	sessions_started += 1
	_meter = FrameMeter.new()
	_panel = FeelCardPanel.new()
	add_child(_panel)
	_panel.show_card(text, "The card: F1")


func _watch(s: Node) -> void:
	if s.has_signal("failed"):
		s.connect("failed", _on_session_failed.bind(s), CONNECT_DEFERRED)
	if s.has_signal("restarted"):
		s.connect("restarted", _on_restarted)


## R in a mission: the fresh session the old one left in its place.
func _on_restarted(fresh: Node) -> void:
	session = fresh
	_watch(fresh)


## A session that could not start (a bad layout or replay in the card): the
## item is skipped with the reason, and the playtest goes on.
func _on_session_failed(reason: String, which: Node) -> void:
	if which != session:
		return
	printerr("playtest: ", reason)
	if current == -1:
		_end_session()
		hub.show_hub(card)
	else:
		_record("skip", "could not start: %s" % reason)


## Ends the try; the session saves its replay as it leaves the tree.
func _end_session() -> void:
	if session != null:
		remove_child(session)
		session.queue_free()
		session = null
	if _panel != null:
		remove_child(_panel)
		_panel.queue_free()
		_panel = null


func _write_results() -> void:
	if out_dir == "":
		return
	var err := card.write_results(out_dir.path_join(RESULTS_FILE))
	if err != OK:
		printerr("playtest: could not write results (%s)" % error_string(err))


func _card_text(index: int) -> String:
	var it := card.items[index]
	var lines: Array[String] = [card.title, "Item %d of %d" % [index + 1, card.items.size()], ""]
	lines.append("Do: %s" % it.do_text)
	if it.expect != "":
		lines.append("Expect: %s" % it.expect)
	lines.append("")
	lines.append(PlaytestHub.PLAY_HELP)
	return "\n".join(lines)


static func _replay_name(index: int) -> String:
	return "item-%d.plr2" % (index + 1)


func _new_session(opts: Dictionary[String, String]) -> Node:
	var s := Session.new()
	s.options = opts
	s.own_options = true
	return s


func _hand_over() -> void:
	var file := WebPage.hand_over(out_dir)
	hub.left_word = "In your downloads: %s. Send it along." % file if file != "" else ""
	hub.show_hub(card)


func _quit() -> void:
	get_tree().quit()
