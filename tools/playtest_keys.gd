extends SceneTree
## Plays a feel card in the game with real key events, frame by frame, the
## way Santtu's keyboard does (docs/specs/playtest.md). The scenario tests
## call the runner directly; this catches what only real events show (typed
## notes lost after the first Enter, an Enter that leaks through to start the
## next item). Headless; run by tools/run_tests.sh:
##   godot --headless --path . -s tools/playtest_keys.gd -- <out dir>

const FRAMES_PER_STEP := 10
const TIMEOUT_FRAMES := 600

## [what to press or type, then] in order; "enter" and "esc" are keys.
const STEPS: Array[String] = [
	"enter",  # item 1 starts
	"m",  # flag this moment: the game pauses and asks what happened
	"spun",
	"enter",  # keeps the flag with its note and plays on
	"esc",  # done with it
	"esc",  # a second Esc must not stop the line taking keys
	"f",
	"enter",  # fail, asks what felt wrong
	"xy",
	"enter",  # note
	"enter",  # item 2, no game: the verdict line opens
	"ni",
	"enter",  # a note alone: asks pass or fail
	"enter",  # Enter is not an answer; asks again
	"p",
	"enter",  # passes with the note
	"enter",  # item 3 starts
	"m",
	"esc",  # Esc on the flag line keeps the flag too, and plays on
	"esc",
	"r",
	"enter",  # retry: a new session
	"esc",
	"enter",  # pass
	"enter",  # item 4: its layout does not exist, so it is skipped with the reason
	"enter",  # every item played: finish
]
## [result, note] per item, and the sessions started, once the card is done.
const EXPECTED: Array = [["fail", "xy"], ["pass", "ni"], ["pass", ""], ["skip", "could not start"]]
const EXPECTED_SESSIONS := 4
## Flags per item, [count, first note].
const EXPECTED_FLAGS: Array = [[1, "spun"], [0, ""], [1, ""], [0, ""]]

var runner: PlaytestRunner
var finished := false

var _frame := 0
var _step := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if not args.is_empty() else ""
	InputSetup.install()
	var card := (
		PlaytestCard
		. parse(
			(
				JSON
				. stringify(
					{
						"title": "keys",
						"build": "source",
						"items":
						[
							{"do": "one", "expect": "", "options": []},
							{"do": "two", "expect": "", "no_game": true},
							{"do": "three", "expect": "", "options": []},
							{
								"do": "four",
								"expect": "",
								"options": ["--layout=res://no/such/layout.json"]
							},
						]
					}
				)
			)
		)
	)
	runner = PlaytestRunner.new(card, out)
	runner.quit = func() -> void: finished = true
	root.add_child(runner)


func _process(_delta: float) -> bool:
	_frame += 1
	if finished:
		quit(_report())
	elif _frame >= TIMEOUT_FRAMES:
		print("FAIL  playtest keys: never finished (stuck at step %d)" % _step)
		quit(1)
	elif _frame % FRAMES_PER_STEP == 0 and _step < STEPS.size():
		_press(STEPS[_step])
		_step += 1
	return false


func _report() -> int:
	var problems: Array[String] = []
	for i in EXPECTED.size():
		var it := runner.card.items[i]
		var want: Array = EXPECTED[i]
		var want_note: String = want[1]
		var note_ok: bool = (
			it.note == want_note if want_note == "" else it.note.begins_with(want_note)
		)
		if it.result != want[0] or not note_ok:
			problems.append(
				"item %d: %s [%s], expected %s [%s]" % [i + 1, it.result, it.note, want[0], want[1]]
			)
	for i in EXPECTED_FLAGS.size():
		var flags := runner.card.items[i].flags
		var want_flags: Array = EXPECTED_FLAGS[i]
		var first_note: String = flags[0]["note"] if not flags.is_empty() else ""
		if flags.size() != want_flags[0] or first_note != want_flags[1]:
			problems.append(
				(
					"item %d: %d flags [%s], expected %d [%s]"
					% [i + 1, flags.size(), first_note, want_flags[0], want_flags[1]]
				)
			)
	if runner.sessions_started != EXPECTED_SESSIONS:
		problems.append(
			"%d sessions started, expected %d" % [runner.sessions_started, EXPECTED_SESSIONS]
		)
	if problems.is_empty():
		print("ok    playtest keys (a card played by key events)")
		return 0
	for p in problems:
		print("FAIL  playtest keys: %s" % p)
	return 1


func _press(what: String) -> void:
	if what == "enter":
		_key(KEY_ENTER, 0)
	elif what == "esc":
		_key(KEY_ESCAPE, 0)
	else:
		for c in what:
			_key(OS.find_keycode_from_string(c.to_upper()), c.unicode_at(0))


func _key(code: Key, unicode: int) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.unicode = unicode if down else 0
		e.pressed = down
		Input.parse_input_event(e)
