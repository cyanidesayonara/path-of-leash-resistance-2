extends TestCase
## The settings (docs/specs/settings.md): kept apart from the save, read
## back as written, clamped, and the menu emits each change and closes on
## Esc back to the screen that opened it.

const PATH := "user://test_settings.cfg"


func test_settings_round_trip_through_their_file() -> void:
	var s := GameSettings.new()
	s.master = 0.4
	s.music = 0.0
	s.fullscreen = true
	s.render_scale = 0.75
	s.show_hints = false
	s.small_map = false
	check(s.save_to(PATH), "saved")
	var back := GameSettings.load_from(PATH)
	check_eq(back.master, 0.4, "master volume")
	check_eq(back.music, 0.0, "music volume")
	check(back.fullscreen, "full screen")
	check_eq(back.render_scale, 0.75, "render scale")
	check(not back.show_hints, "hints off")
	check(not back.small_map, "small map off")
	DirAccess.remove_absolute(PATH)


func test_a_missing_or_broken_file_gives_the_defaults() -> void:
	var none := GameSettings.load_from("user://no_such_settings.cfg")
	check_eq(none.master, GameSettings.new().master, "defaults when missing")
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string('[audio]\nmaster="loud"\nmusic=7.0\n')
	f.close()
	var odd := GameSettings.load_from(PATH)
	check_eq(odd.master, GameSettings.new().master, "a word is not a volume")
	check_eq(odd.music, 1.0, "a volume over one is clamped")
	DirAccess.remove_absolute(PATH)


func test_set_value_takes_known_keys_and_snaps_the_scale() -> void:
	var s := GameSettings.new()
	check(s.set_value("effects", 0.25), "effects taken")
	check_eq(s.effects, 0.25, "effects set")
	check(s.set_value("render_scale", 0.7), "scale taken")
	check_eq(s.render_scale, 0.67, "snapped to the nearest offered scale")
	check(not s.set_value("vsync", 1.0), "a number is not a switch")
	check(not s.set_value("nonsense", true), "an unknown key is refused")


func test_volume_curve_is_silent_at_zero_and_full_at_one() -> void:
	check_eq(AudioBuses.db_of(0.0), AudioBuses.FLOOR_DB, "zero is the floor")
	check(absf(AudioBuses.db_of(1.0)) < 0.001, "one is 0 dB")
	check(AudioBuses.db_of(0.5) < AudioBuses.db_of(0.8), "louder as it rises")


func test_buses_are_made_once_and_take_a_level() -> void:
	AudioBuses.ensure()
	AudioBuses.ensure()
	var music := AudioServer.get_bus_index(AudioBuses.MUSIC)
	check(music >= 0, "the music bus exists")
	var count := 0
	for i in AudioServer.bus_count:
		if AudioServer.get_bus_name(i) == AudioBuses.MUSIC:
			count += 1
	check_eq(count, 1, "made once")
	AudioBuses.set_level(AudioBuses.MUSIC, 0.5)
	check(absf(AudioServer.get_bus_volume_db(music) - AudioBuses.db_of(0.5)) < 0.01, "set")
	AudioBuses.set_level(AudioBuses.MUSIC, 1.0)


func test_the_menu_emits_changes_and_closes_on_esc() -> void:
	var menu := SettingsMenu.new()
	menu.build()
	var got: Array[String] = []
	menu.changed.connect(func(key: String, _v: Variant) -> void: got.append(key))
	var closes: Array[int] = [0]
	menu.closed.connect(func() -> void: closes[0] += 1)
	menu.set_values(GameSettings.new().to_dict())
	check(got.is_empty(), "showing values emits nothing")
	# out of the tree a Range does not signal: send what a drag would
	menu.slider("music").value_changed.emit(30.0)
	menu.switch("vsync").button_pressed = false
	check_eq(got, ["music", "vsync"] as Array[String], "each change is emitted")
	menu.open()
	check(menu.handle_key(KEY_W), "takes every key while open")
	check(menu.handle_key(KEY_ESCAPE), "Esc taken")
	check(not menu.showing, "and closes it")
	check_eq(closes[0], 1, "closed once")
	check(not menu.handle_key(KEY_ESCAPE), "closed, it takes nothing")
	menu.free()
