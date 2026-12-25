class_name PlaytestHub
extends CanvasLayer
## The playtest's screens over the game (docs/specs/playtest.md): the hub
## (the card's items and their results) and the verdict line after a try.
## It only shows and listens; PlaytestRunner decides what happens. Developer
## text, so not translated.

signal start_item(index: int)
signal free_play
signal finish
signal end_try
## A typed line from the verdict line, Enter included.
signal verdict_text(text: String)
## A pad button on the verdict line: pass, fail, skip or retry.
signal verdict_pad(result: String)
## M in play: flag this moment and ask for a note. `quick` is the pad's
## Back, which flags without one.
signal flag(quick: bool)
## The note for the moment just flagged, typed on the flag line.
signal flag_note(text: String)

enum Mode { HUB, PLAYING, FREE, VERDICT, FLAG }

const FONT_SIZE := 18
const WIDTH := 640
## The list is wider: a card of twelve items has to fit a browser window.
const HUB_WIDTH := 1080
const MARGIN := 16
## The key legend along the bottom of the game stays clear of the verdict line.
const LEGEND := 64
const BACKGROUND := Color(0.08, 0.08, 0.1, 0.9)
const SAFFRON := Color("#f4a259")
const DIM := Color(0.75, 0.75, 0.78)
const MARKS: Dictionary[String, String] = {
	"pass": "pass", "fail": "FAIL", "skip": "skip", "": "    "
}
const HUB_HELP := "Enter or A: play.  Up, Down: choose.  F: free play.  Q or Back: finish."
const HUB_DONE := "Every item has a result.  Enter or A: finish.  Up, Down: play one again."
const PLAY_HELP := "Esc or Start: done with this item.  M or Back: flag this moment."
const FREE_HELP := "Free play.  Esc or Start: back to the list.  M or Back: flag this moment."
const FLAG_HELP := "What happened?  Enter keeps the flag (empty is fine) and plays on."
## How long a flag's note shows in play after the pad's Back.
const FLAGGED_SECONDS := 2.0
const VERDICT_HELP := (
	"Enter: pass.  p, f, s, r: pass, fail, skip, retry; a note may follow.\n"
	+ "A note alone asks pass or fail.  Pad: A pass, X fail, Y skip, B retry."
)
const WHICH_HELP := "p, f, s, r: pass, fail, skip, retry.  Pad: A pass, X fail, Y skip, B retry."
const NOTE_HELP := "What felt wrong?  Enter keeps it (empty is fine)."
const PAD_RESULTS: Dictionary[JoyButton, String] = {
	JOY_BUTTON_A: "pass", JOY_BUTTON_X: "fail", JOY_BUTTON_Y: "skip", JOY_BUTTON_B: "retry"
}

var mode := Mode.HUB
## In a browser finishing downloads the results, and the help says so.
var on_web := false
## A line under the list until the next move: where the results went.
var left_word := ""
var line: LineEdit
## The mode the flag line returns to.
var flag_from := Mode.PLAYING

var _card: PlaytestCard
var _backdrop: ColorRect
var _hub: PanelContainer
var _hub_text: VBoxContainer
var _verdict: PanelContainer
var _question: Label
var _verdict_help: Label
var _flagged: Label
## Counts "Flagged at" lines shown, so an old line's timer leaves a new one.
var _flagged_shown := 0
## M is down since it opened the flag line: its repeats must not type m's.
var _m_held := false
## The pad button pressed on the flag line; it keeps the flag on release,
## so the press never reaches play as a held plant or sprint. -1 when none.
var _pad_down := -1
## True once the cursor was moved after every item had a result: Enter then
## plays the chosen item again instead of finishing.
var _replaying := false


func _init() -> void:
	layer = 10
	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.05, 0.06, 0.09)
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)
	_hub = _panel()
	_hub.custom_minimum_size.x = HUB_WIDTH
	_hub.position = Vector2(MARGIN, MARGIN)
	_hub.resized.connect(_fit_hub)
	_hub_text = VBoxContainer.new()
	_hub.add_child(_hub_text)
	_verdict = _panel()
	var box := VBoxContainer.new()
	_question = _label("", Color.WHITE)
	line = LineEdit.new()
	# Enter ends a LineEdit's editing by default; the next answer must still type.
	line.keep_editing_on_text_submit = true
	line.add_theme_font_size_override("font_size", FONT_SIZE)
	line.placeholder_text = "Enter = pass"
	line.text_submitted.connect(_on_submitted)
	# Esc, a click elsewhere or a stray key must never leave the line deaf.
	line.editing_toggled.connect(_on_editing_toggled)
	line.focus_exited.connect(_keep_line)
	_verdict_help = _label("", DIM)
	box.add_child(_question)
	box.add_child(line)
	box.add_child(_verdict_help)
	_verdict.add_child(box)
	_verdict.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_verdict.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_verdict.offset_left = -WIDTH / 2.0
	_verdict.offset_right = WIDTH / 2.0
	_verdict.offset_bottom = -LEGEND
	_verdict.offset_top = -LEGEND
	_flagged = _label("", SAFFRON)
	_flagged.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_flagged.position = Vector2(-WIDTH / 2.0, MARGIN)
	_flagged.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_flagged.visible = false
	add_child(_flagged)


func show_hub(card: PlaytestCard) -> void:
	_hide_flagged()
	_card = card
	mode = Mode.HUB
	_replaying = false
	_backdrop.visible = true
	_hub.visible = true
	_verdict.visible = false
	if line.is_inside_tree():
		line.release_focus()
	_draw_hub()


func _ready() -> void:
	get_viewport().size_changed.connect(_fit_hub)
	_fit_hub()


## The list whole in the window, drawn smaller where it is too tall or wide.
func _fit_hub() -> void:
	if not is_inside_tree():
		return
	var room := get_viewport().get_visible_rect().size - Vector2.ONE * MARGIN * 2.0
	_hub.scale = Vector2.ONE * hub_scale(_hub.size, room)


static func hub_scale(panel: Vector2, room: Vector2) -> float:
	if panel.x <= 0.0 or panel.y <= 0.0 or room.x <= 0.0 or room.y <= 0.0:
		return 1.0
	return minf(1.0, minf(room.x / panel.x, room.y / panel.y))


func show_playing(free := false) -> void:
	left_word = ""
	mode = Mode.FREE if free else Mode.PLAYING
	_backdrop.visible = false
	_hub.visible = false
	_verdict.visible = false
	if line.is_inside_tree():
		line.release_focus()


## The flag line over the paused game: what happened at `seconds`.
func show_flag(seconds: float) -> void:
	_hide_flagged()
	_pad_down = -1
	flag_from = mode
	mode = Mode.FLAG
	_hub.visible = false
	_verdict.visible = true
	_backdrop.visible = false
	_question.text = "Flagged at %s." % clock(seconds)
	_verdict_help.text = FLAG_HELP
	line.placeholder_text = "Enter = keep it"
	line.text = ""
	if line.is_inside_tree():
		_focus_line.call_deferred()


## A line at the top of play for a moment, as the pad's flag has no line.
func show_flagged(text: String) -> void:
	_flagged_shown += 1
	_flagged.text = text
	_flagged.visible = true
	if is_inside_tree():
		get_tree().create_timer(FLAGGED_SECONDS).timeout.connect(_hide_flagged.bind(_flagged_shown))


## Whether the "Flagged at" line shows, for tests.
func flagged_showing() -> bool:
	return _flagged.visible


func _hide_flagged(shown: int = -1) -> void:
	if shown == -1 or shown == _flagged_shown:
		_flagged.visible = false


## 83.4 s as "1:23".
static func clock(seconds: float) -> String:
	var whole := int(seconds)
	@warning_ignore("integer_division")
	return "%d:%02d" % [whole / 60, whole % 60]


## The verdict line for `item`; `asking_note` after a fail without a note.
func show_verdict(item: PlaytestCard.Item, asking_note := false) -> void:
	_hide_flagged()
	mode = Mode.VERDICT
	_hub.visible = false
	_verdict.visible = true
	_backdrop.visible = item.no_game
	if asking_note:
		_question.text = "Failed: %s" % item.do_text
		_verdict_help.text = NOTE_HELP
		line.placeholder_text = "what felt wrong"
	else:
		var seen := "Did you see it? %s" % item.expect if item.expect != "" else "Did it work?"
		_question.text = "%s\n%s" % [item.do_text, seen]
		_verdict_help.text = VERDICT_HELP
		line.placeholder_text = "Enter = pass"
	line.text = ""
	if line.is_inside_tree():
		_focus_line.call_deferred()


## Pass or fail for `note`, typed on its own: no default, Enter asks again.
func show_which(item: PlaytestCard.Item, note: String) -> void:
	show_verdict(item)
	_question.text = "%s\nYour note: %s\nPass, fail or skip?" % [item.do_text, note]
	_verdict_help.text = WHICH_HELP
	line.placeholder_text = "p, f or s"


## Focus and editing both: a focused LineEdit that is not editing ignores
## typing until Enter.
func _focus_line() -> void:
	if not _line_open() or not line.is_inside_tree():
		return
	line.grab_focus()
	line.edit()


func _draw_hub() -> void:
	for c in _hub_text.get_children():
		_hub_text.remove_child(c)
		c.queue_free()
	_hub_text.add_child(_label(_card.title, Color.WHITE, HUB_WIDTH))
	_hub_text.add_child(_label(_card.build, DIM, HUB_WIDTH))
	_hub_text.add_child(_label("", DIM, HUB_WIDTH))
	for i in _card.items.size():
		var it := _card.items[i]
		var where := "  (no game)" if it.no_game else ""
		var pointer := ">" if i == _card.cursor else " "
		var text := (
			"%s [%s] %d. %s%s" % [pointer, MARKS.get(it.result, "    "), i + 1, it.do_text, where]
		)
		var colour := SAFFRON if i == _card.cursor else (DIM if it.result != "" else Color.WHITE)
		_hub_text.add_child(_label(text, colour, HUB_WIDTH))
	_hub_text.add_child(_label("", DIM, HUB_WIDTH))
	var help := HUB_DONE if _card.all_played() else HUB_HELP
	if on_web:
		help = help.replace("finish", "download the results")
	_hub_text.add_child(_label(help, DIM, HUB_WIDTH))
	if left_word != "":
		_hub_text.add_child(_label(left_word, SAFFRON, HUB_WIDTH))
	_hub.reset_size.call_deferred()  # by itself it only grows


func _line_open() -> bool:
	return mode == Mode.VERDICT or mode == Mode.FLAG


func _unhandled_input(event: InputEvent) -> void:
	if _line_open():
		return  # the line takes keys; pads are read in _input
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	var pressed := (key != null and key.pressed and not key.echo) or (pad != null and pad.pressed)
	if not pressed:
		return
	if mode == Mode.PLAYING or mode == Mode.FREE:
		if _is_key(key, [KEY_ESCAPE]) or _is_pad(pad, JOY_BUTTON_START):
			get_viewport().set_input_as_handled()
			end_try.emit()
		elif _is_key(key, [KEY_M]) or _is_pad(pad, JOY_BUTTON_BACK):
			get_viewport().set_input_as_handled()
			_m_held = key != null
			flag.emit(pad != null)
		return
	if _is_key(key, [KEY_ENTER, KEY_KP_ENTER]) or _is_pad(pad, JOY_BUTTON_A):
		if _card.all_played() and not _replaying:
			finish.emit()
		else:
			start_item.emit(_card.cursor)
	elif _is_key(key, [KEY_UP, KEY_W]) or _is_pad(pad, JOY_BUTTON_DPAD_UP):
		_move(-1)
	elif _is_key(key, [KEY_DOWN, KEY_S]) or _is_pad(pad, JOY_BUTTON_DPAD_DOWN):
		_move(1)
	elif _is_key(key, [KEY_F]):
		free_play.emit()
	elif _is_key(key, [KEY_Q]) or _is_pad(pad, JOY_BUTTON_BACK):
		finish.emit()
	else:
		return
	get_viewport().set_input_as_handled()


func _move(step: int) -> void:
	left_word = ""
	_card.move_cursor(step)
	_replaying = _card.all_played()
	_draw_hub()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if _m_held and key != null and key.keycode == KEY_M:
		get_viewport().set_input_as_handled()  # repeats of the M that flagged
		_m_held = key.pressed
		return
	if not _line_open():
		return
	if key != null and key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()  # the line would stop editing
		if mode == Mode.FLAG and key.pressed and not key.echo:
			flag_note.emit(line.text)  # typed text never goes nowhere
		return
	var pad := event as InputEventJoypadButton
	if mode == Mode.FLAG:
		if pad != null:
			get_viewport().set_input_as_handled()
			if pad.pressed:
				_pad_down = pad.button_index
			elif pad.button_index == _pad_down:
				_pad_down = -1
				flag_note.emit(line.text)
		return
	if pad != null and pad.pressed and PAD_RESULTS.has(pad.button_index):
		get_viewport().set_input_as_handled()
		verdict_pad.emit(PAD_RESULTS[pad.button_index])


func _on_editing_toggled(on: bool) -> void:
	if not on:
		_keep_line()


func _keep_line() -> void:
	if _line_open() and line.is_inside_tree():
		_focus_line.call_deferred()


func _on_submitted(text: String) -> void:
	if mode == Mode.FLAG:
		flag_note.emit(text)
	else:
		verdict_text.emit(text)


func _panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(WIDTH, 0)
	var box := StyleBoxFlat.new()
	box.bg_color = BACKGROUND
	box.set_content_margin_all(14)
	box.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", box)
	panel.visible = false
	add_child(panel)
	return panel


func _label(text: String, colour: Color, width := WIDTH) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(width - 28, 0)
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", colour)
	return label


static func _is_key(key: InputEventKey, keys: Array[Key]) -> bool:
	return key != null and key.keycode in keys


static func _is_pad(pad: InputEventJoypadButton, button: JoyButton) -> bool:
	return pad != null and pad.button_index == button
