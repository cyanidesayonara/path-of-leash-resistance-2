extends TestCase
## The light presets (LightPreset, backlog 22): names round-trip, K cycles
## both, and golden hour is low, warm and hazy where day is not.


func test_names_and_cycle() -> void:
	check_eq(LightPreset.parse("golden"), LightPreset.Setting.GOLDEN, "golden parses")
	check_eq(LightPreset.parse("nonsense"), LightPreset.Setting.DAY, "unknown is day")
	check_eq(LightPreset.next(LightPreset.Setting.GOLDEN), LightPreset.Setting.DAY, "wraps")
	check_eq(LightPreset.NAMES.size(), LightPreset.Setting.size(), "a name per setting")


func test_golden_is_low_warm_and_hazy() -> void:
	var sun := DirectionalLight3D.new()
	var sky := ProceduralSkyMaterial.new()
	var env := Environment.new()
	LightPreset.apply(LightPreset.Setting.GOLDEN, sun, sky, env)
	check(sun.rotation_degrees.x > -25.0, "the sun is low (%s)" % sun.rotation_degrees)
	check(sun.light_color.r > sun.light_color.b, "the sun is warm")
	check(env.ambient_light_color.b > env.ambient_light_color.r, "the shade leans blue")
	check(env.fog_enabled and env.glow_enabled, "haze and glow on")
	LightPreset.apply(LightPreset.Setting.DAY, sun, sky, env)
	check(not env.fog_enabled and not env.glow_enabled, "day: no haze, no glow")
	check_eq(LightPreset.grade(LightPreset.Setting.DAY), Vector2.ONE, "day: no base grade")
	sun.free()
