extends TestCase
## Look (backlog 20): options and keys switch the lens, the light and the
## outline, and each switch reaches what it drives.


func test_options_set_the_look() -> void:
	var look := _look({"lens": "full", "gi": "ssil", "outline": "1"})
	check_eq(look.lens_setting, TiltShiftLens.Setting.FULL, "lens")
	check_eq(look.gi, Look.Gi.SSIL, "gi")
	check(look.env.ssao_enabled and look.env.ssil_enabled, "SSIL rides on SSAO")
	check(not look.env.sdfgi_enabled, "no SDFGI")
	check(look.outline, "outline")
	look.free()


func test_no_options_keep_play_as_it_was() -> void:
	var look := _look({})
	check_eq(look.lens_setting, TiltShiftLens.Setting.FULL, "the lens full, for the overview")
	check_eq(look.gi, Look.Gi.SSAO, "SSAO, as before backlog 20")
	check(not look.outline, "no outline")
	check_eq(Look.parse_gi("nonsense"), Look.Gi.SSAO, "an unknown light is the old one")
	look.free()


func test_keys_cycle_each_switch() -> void:
	var look := _look({})
	var said: Array[String] = []
	look.changed.connect(func(text: String) -> void: said.append(text))
	check(look.handle_key(KEY_L), "L is the lens")
	check_eq(look.lens_setting, TiltShiftLens.Setting.OFF, "full to off")
	check(look.handle_key(KEY_G), "G is the light")
	check_eq(look.gi, Look.Gi.SSIL, "SSAO to SSIL")
	look.handle_key(KEY_G)
	check(look.env.sdfgi_enabled, "then SDFGI")
	look.handle_key(KEY_G)
	check(not look.env.ssao_enabled, "then none")
	check(look.handle_key(KEY_O), "O is the outline")
	check(look.outline, "outline on")
	check(not look.handle_key(KEY_W), "W is the dog's")
	check_eq(said.size(), 5, "every switch says what it is now")
	check(said[-1].contains("outline on"), "and the line names it")
	look.free()


func _look(opts: Dictionary[String, String]) -> Look:
	var look := Look.new()
	look.setup(opts, null)
	return look
