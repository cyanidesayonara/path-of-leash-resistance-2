extends TestCase
## The player's own keys and buttons (docs/specs/controls.md): kept in the
## settings, swapped and never doubled, refused where a key has a job, and
## named wherever a line names one.

const PATH := "user://test_controls.cfg"
## What reads a key by its name in live play.
const READERS: Array[String] = [
	"res://app/session_keys.gd",
	"res://app/session_ui.gd",
	"res://app/camera_input.gd",
	"res://view/look.gd",
]


func _after() -> void:
	InputSetup.binds = KeyBinds.new()
	InputSetup.install()
	KeyNames.names = KeyNames.DEFAULTS.duplicate()
	KeyNames.on_pad = false


func test_a_chosen_key_is_the_one_the_game_hears() -> void:
	var b := KeyBinds.new()
	check(b.bind_key("sprint", KEY_U), "U is free")
	InputSetup.binds = b
	InputSetup.install()
	var u := InputEventKey.new()
	u.physical_keycode = KEY_U
	u.pressed = true
	check(InputMap.event_is_action(u, "p1_sprint"), "U runs")
	u.physical_keycode = KEY_SHIFT
	check(not InputMap.event_is_action(u, "p1_sprint"), "Shift does not any more")
	_after()


func test_a_key_another_thing_has_swaps_with_it() -> void:
	var b := KeyBinds.new()
	check(b.bind_key("sniff", KEY_F), "F, which digs")
	check_eq(b.key("sniff"), KEY_F, "sniffs now")
	check_eq(b.key("dig"), KEY_E, "and E digs")
	check(b.bind_pad("plant", JOY_BUTTON_B), "B, which digs")
	check_eq(b.pad("dig"), JOY_BUTTON_A, "and A digs")
	b.bind_key("sniff", KEY_E)
	b.bind_pad("plant", JOY_BUTTON_A)
	check(b.is_default(), "swapped back, nothing is left to keep")


func test_a_key_with_a_job_is_refused() -> void:
	var b := KeyBinds.new()
	for code: Key in [KEY_ESCAPE, KEY_TAB, KEY_T, KEY_LEFT, KEY_CTRL, KEY_NONE]:
		check(not b.bind_key("dig", code), "%s is taken" % OS.get_keycode_string(code))
	check(not b.bind_key("dig", KEY_W, KEY_Z), "what is printed on it counts too")
	check(not b.bind_pad("dig", JOY_BUTTON_START), "Start pauses")
	check(b.is_default(), "nothing changed")


## A new toggle's key would otherwise be one a player can give the dog.
func test_every_key_the_game_reads_is_taken() -> void:
	var named := RegEx.create_from_string("\\bKEY_[A-Z0-9_]+")
	var ours: Array[String] = ["KEY_NONE", "KEY_TURN_LEFT", "KEY_TURN_RIGHT", "KEY_SPACE"]
	var taken := FileAccess.get_file_as_string("res://app/key_binds.gd").get_slice("]", 1)
	var read := 0
	for path in READERS:
		for m in named.search_all(FileAccess.get_file_as_string(path)):
			var id := m.get_string()
			if id in ours:
				continue
			read += 1
			check(taken.contains("\t%s,\n" % id), "%s, read in %s" % [id, path])
	check(read > 15, "the pattern still finds them")


func test_they_live_in_the_settings_file() -> void:
	var s := GameSettings.new()
	s.binds.bind_key("mark", KEY_U)
	s.binds.bind_pad("mark", JOY_BUTTON_LEFT_SHOULDER)
	s.pause_unfocused = false
	check(s.save_to(PATH), "saved")
	var back := GameSettings.load_from(PATH)
	check_eq(back.binds.key("mark"), KEY_U, "the key")
	check_eq(back.binds.pad("mark"), JOY_BUTTON_LEFT_SHOULDER, "the button")
	check(not back.pause_unfocused, "and the pause")
	DirAccess.remove_absolute(PATH)


func test_a_file_with_one_key_twice_gives_the_defaults() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("keys", "dig", "E")
	cfg.set_value("keys", "mark", 7)
	cfg.set_value("pad", "dig", 99)
	var b := KeyBinds.new()
	b.read(cfg)
	check(b.is_default(), "the dog can still be steered")


func test_a_line_names_the_key_she_has() -> void:
	check_eq(KeyNames.fill("Hold {sprint}."), "Hold Shift.", "as it comes")
	KeyNames.names["sprint"] = "U"
	check_eq(KeyNames.fill("Hold {sprint}."), "Hold U.", "as chosen")
	_after()


func test_a_pad_names_its_own_buttons() -> void:
	check_eq(KeyBinds.pad_label(JOY_BUTTON_A), "A", "an Xbox pad's, if we cannot tell")
	check_eq(KeyBinds.pad_label(JOY_BUTTON_A, "PS5 Controller"), "Cross", "a PlayStation's")
	check_eq(KeyBinds.pad_label(JOY_BUTTON_A, "Nintendo Switch Pro"), "B", "a Switch's")


func test_a_pad_can_press_a_button_on_a_screen() -> void:
	InputSetup.install()
	InputSetup.install()
	var a := InputEventJoypadButton.new()
	a.button_index = JOY_BUTTON_A
	check(InputMap.event_is_action(a, "ui_accept"), "A accepts")


func test_the_menu_asks_for_one_press() -> void:
	var menu := ControlsMenu.new()
	menu.build()
	menu.set_names({"key/dig": "F", "pad/dig": "B"} as Dictionary[String, String])
	menu.open()
	var got: Array[String] = []
	menu.key_chosen.connect(
		func(action: String, physical: Key, _code: Key) -> void:
			got.append("%s %s" % [action, OS.get_keycode_string(physical)])
	)
	menu.cell("key/dig").pressed.emit()
	check_eq(menu.cell("key/dig").text, ControlsMenu.ASK, "it waits")
	var k := InputEventKey.new()
	k.physical_keycode = KEY_U
	k.keycode = KEY_U
	k.pressed = true
	menu._input(k)
	menu._input(k)
	check_eq(got, ["dig U"] as Array[String], "the next press, and only that")
	menu.cell("key/dig").pressed.emit()
	k.keycode = KEY_ESCAPE
	menu._input(k)
	check_eq(menu.cell("key/dig").text, "F", "Esc leaves it as it was")
	check(menu.showing, "and the menu open")
	menu.free()


func test_the_credits_carry_every_license() -> void:
	var text := CreditsScreen.licenses()
	check(text.contains("Juan Linietsky"), "the engine's")
	check(text.count("SIL OPEN FONT LICENSE") >= 2, "both typefaces'")
	check(text.contains("Open Sans"), "what is in the engine")


func test_the_legend_and_the_lessons_name_no_key_themselves() -> void:
	check(ControlsLegend.TEXT.contains("{plant} plant"), "the legend asks")
	var walk := FileAccess.get_file_as_string("res://data/missions/first_walk.json")
	for action: String in ["{sprint}", "{plant}", "{sniff}", "{mark}", "{dig}"]:
		check(walk.contains(action), "%s in the first walk" % action)
