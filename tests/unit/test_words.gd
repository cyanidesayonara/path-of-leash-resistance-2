extends TestCase
## The game's languages (docs/specs/languages.md): a line in each, English
## where the table has none, the setting kept, the menu's picker, and every
## letter the two translations need in both faces.


func _back() -> void:
	Words.use("en")


func test_a_line_is_said_in_each_language() -> void:
	Words.use("ca")
	check_eq(Words.t("Play"), "Juga", "Catalan")
	Words.use("es")
	check_eq(Words.t("Play"), "Jugar", "Spanish")
	check_eq(Words.t("not in the table"), "not in the table", "English where there is none")
	Words.use("en")
	check_eq(Words.t("Play"), "Play", "English again")


func test_a_language_the_game_does_not_have_is_english() -> void:
	Words.use("fi")
	check_eq(TranslationServer.get_locale(), "en", "English, not Finnish")
	_back()


func test_names_stay_as_they_are() -> void:
	Words.use("es")
	check_eq(Words.t("El Gegant"), "El Gegant", "a name")
	_back()


func test_lines_put_together_are_all_in_one_language() -> void:
	Words.use("ca")
	var map := TransitMap.new()
	map.bosses = {"gracia": {"title": "El Gegant", "stars": 0, "path": "x"}}
	map.counts = {"gracia": {"walked": 2, "walks": 4, "met": 9, "items": 15, "dogs": 1}}
	check_eq(
		map.count_line("gracia"),
		"2 de 4 passejos  ·  La Llista 9 de 15  ·  un gos per conèixer  ·  El Gegant despert",
		"the barri's counts"
	)
	map.free()
	check_eq(
		SessionUi.stamp_line("eixample", ["gotic"] as Array[String]),
		"Segellat: L'Eixample. Ja hi pots anar: El Gòtic / El Born.",
		"the stamp's line"
	)
	_back()


func test_the_setting_is_kept_and_refuses_what_it_does_not_know() -> void:
	var s := GameSettings.new()
	check_eq(s.language, "", "the system's to begin with")
	check(s.set_value("language", "ca"), "Catalan taken")
	check(not s.set_value("language", "xx"), "an unknown language refused")
	check(not s.set_value("language", 3), "a number refused")
	var path := "user://test_words.cfg"
	check(s.save_to(path), "saved")
	check_eq(GameSettings.load_from(path).language, "ca", "kept")
	DirAccess.remove_absolute(path)


func test_the_settings_menu_picks_a_language() -> void:
	var menu := SettingsMenu.new()
	menu.build()
	var got: Array[String] = []
	menu.changed.connect(func(key: String, value: Variant) -> void: got.append(key + str(value)))
	menu.set_values({"language": "es"} as Dictionary[String, Variant])
	check_eq(menu.language_box().text, "Español", "shows the one set")
	check(got.is_empty(), "showing it changes nothing")
	menu.language_box().item_selected.emit(2)
	check_eq(got, ["languageca"] as Array[String], "Catalan picked")
	menu.free()


func test_both_faces_have_every_letter() -> void:
	var faces: Array[Font] = [UiTheme.display(700), UiTheme.body(500)]
	var missing: Array[String] = []
	for en in Words.table():
		for text in Words.table()[en]:
			for i in text.length():
				for face in faces:
					var c := text[i]
					if c != "\n" and not face.has_char(text.unicode_at(i)) and not missing.has(c):
						missing.append(c)
	check_eq(missing, [] as Array[String], "letters with no glyph")
