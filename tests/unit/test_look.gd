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


func test_the_haze_thins_seen_from_above() -> void:
	var look := _look({})
	look.style = BarriStyle.load_id("sagrada_familia", DataReader.new())
	look.hold_light(0.0)
	var street := look.env.fog_density
	check(street > 0.0, "dust in the street")
	check_near(look.haze_at(0.0), street, 1e-9, "all of it in play")
	check_near(look.haze_at(1.0), street * Look.OVERVIEW_HAZE, 1e-9, "a quarter from above")
	look.free()


## From above, noon burned out a fifth of the picture (2026-12-27).
func test_noon_is_exposed_for_the_roofs_seen_from_above() -> void:
	var look := _look({})
	look.style = BarriStyle.load_id("gracia", DataReader.new())
	look.hold_light(0.0)
	var street := look.env.tonemap_exposure
	check_near(look.exposure_at(0.0), street, 1e-6, "as the light says, in play")
	check_near(look.exposure_at(1.0), street * Look.OVERVIEW_EXPOSURE, 1e-6, "less from above")
	look.hold_light(1.0)
	var low := look.env.tonemap_exposure
	check_near(look.exposure_at(1.0), low, 1e-6, "a low sun burns nothing out")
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


func test_k_swings_the_sun_smoothly_between_day_and_golden() -> void:
	var look := _look({})
	var sun: DirectionalLight3D = look._sun
	check_near(sun.rotation_degrees.y, LightPreset.DAY_SUN.y, 1e-3, "starts at day yaw")
	check(look.handle_key(KEY_K), "K toggles light")
	check_eq(look.light, LightPreset.Setting.GOLDEN, "target is golden")
	# Right after K, sun has not snapped yet.
	check_near(sun.rotation_degrees.y, LightPreset.DAY_SUN.y, 1e-3, "animates rather than snapping")
	# Halfway through the swing, sun is between day and golden.
	look.step_light(Look.LIGHT_TRANSITION * 0.5)
	check(sun.rotation_degrees.y < LightPreset.DAY_SUN.y - 10.0, "sun swung past day yaw")
	check(sun.rotation_degrees.y > LightPreset.GOLDEN_SUN.y + 10.0, "sun not at golden yaw yet")
	# After the transition finishes, sun reaches exact GOLDEN_SUN.
	look.step_light(Look.LIGHT_TRANSITION)
	check_near(sun.rotation_degrees.x, LightPreset.GOLDEN_SUN.x, 1e-3, "reaches golden pitch")
	check_near(sun.rotation_degrees.y, LightPreset.GOLDEN_SUN.y, 1e-3, "reaches golden yaw")
	# After golden hour comes the night, all at once, and then the day again.
	look.handle_key(KEY_K)
	check(look.is_night(), "night next")
	check_near(sun.rotation_degrees.x, NightLight.MOON.x, 1e-3, "the moon is up")
	look.handle_key(KEY_K)
	look.step_light(Look.LIGHT_TRANSITION * 2.0)
	check_near(sun.rotation_degrees.y, LightPreset.DAY_SUN.y, 1e-3, "returns to day yaw")
	look.free()


func _look(opts: Dictionary[String, String]) -> Look:
	var look := Look.new()
	look.setup(opts, null)
	return look
