extends TestCase
## The light presets (LightPreset, backlog 22): names round-trip, K cycles
## both, and golden hour is low, warm and hazy where day is not.


func test_names_and_cycle() -> void:
	check_eq(LightPreset.parse("golden"), LightPreset.Setting.GOLDEN, "golden parses")
	check_eq(LightPreset.parse("nonsense"), LightPreset.Setting.DAY, "unknown is day")
	check_eq(LightPreset.parse("night"), LightPreset.Setting.NIGHT, "night parses")
	var after := LightPreset.next(LightPreset.Setting.GOLDEN)
	check_eq(after, LightPreset.Setting.NIGHT, "night after golden hour")
	check_eq(LightPreset.next(after), LightPreset.Setting.DAY, "wraps")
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


## Dark and blue, but never black, and day comes back whole.
func test_night_is_blue_and_still_seen() -> void:
	var sun := DirectionalLight3D.new()
	var sky := ProceduralSkyMaterial.new()
	var env := Environment.new()
	LightPreset.apply(LightPreset.Setting.DAY, sun, sky, env)
	var day := Vector2(sun.light_energy, env.ambient_light_energy)
	var blue := sky.sky_top_color
	NightLight.apply(sun, sky, env)
	check(sun.light_color.b > sun.light_color.r, "the moon is cool")
	check(sun.light_energy < day.x * 0.6, "and dimmer than the sun")
	check(env.ambient_light_energy > 0.4, "the shade can still be seen into")
	check(sky.sky_cover != null, "stars")
	LightPreset.apply(LightPreset.Setting.DAY, sun, sky, env)
	check_eq(sky.sky_cover_modulate, Color.BLACK, "none of them by day")
	check_eq(Vector2(sun.light_energy, env.ambient_light_energy), day, "day as before")
	check_eq(sky.sky_top_color, blue, "and its sky")
	sun.free()


## Backlog 48: in the same preset the Gòtic is darker, cooler, hazier and
## greyer than Gràcia; no style leaves the preset untouched.
func test_a_barri_bends_the_light() -> void:
	var r := DataReader.new()
	var gracia := BarriStyle.load_id("gracia", r)
	var gotic := BarriStyle.load_id("gotic", r)
	check(r.errors.is_empty(), "both styles read: %s" % str(r.errors))
	var sun := DirectionalLight3D.new()
	var sky := ProceduralSkyMaterial.new()
	var a := Environment.new()
	var b := Environment.new()
	LightPreset.apply(LightPreset.Setting.DAY, sun, sky, a, gracia)
	var gracia_sun := sun.light_energy
	LightPreset.apply(LightPreset.Setting.DAY, sun, sky, b, gotic)
	check(sun.light_energy < gracia_sun, "a dimmer sun in the Gòtic")
	check(b.tonemap_exposure < a.tonemap_exposure, "a darker picture")
	check(b.ambient_light_energy < a.ambient_light_energy, "a dimmer fill")
	check(b.ambient_light_color.b > b.ambient_light_color.r, "a cool fill")
	check(b.fog_enabled and b.fog_density > a.fog_density, "haze in the alleys at noon")
	var ga := LightPreset.grade(LightPreset.Setting.DAY, gracia)
	var gb := LightPreset.grade(LightPreset.Setting.DAY, gotic)
	check(gb.x < ga.x and gb.y > ga.y, "greyer and harder in the Gòtic")
	LightPreset.apply(LightPreset.Setting.GOLDEN, sun, sky, b, gotic)
	var down_ferran := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(sun.rotation_degrees.y))
	check(down_ferran.x > 0.99, "the Gòtic's low sun runs down Carrer de Ferran (%s)" % down_ferran)
	LightPreset.apply(LightPreset.Setting.GOLDEN, sun, sky, a, gracia)
	check(
		is_equal_approx(sun.rotation_degrees.y, LightPreset.GOLDEN_SUN.y),
		"Gràcia keeps the preset's sun"
	)
	var plain := Environment.new()
	LightPreset.apply(LightPreset.Setting.DAY, sun, sky, plain)
	check(
		not plain.fog_enabled and is_equal_approx(plain.tonemap_exposure, 1.0),
		"no style: as before"
	)
	sun.free()


func test_light_fields_are_bounded() -> void:
	var r := DataReader.new()
	var doc := LayoutFiles.read_json("res://data/styles/gracia.json", r)
	var bright: Dictionary = doc.duplicate(true)
	bright["light"] = {"sun_energy": 3.0}
	BarriStyle.from_dict(bright, r)
	check(not r.errors.is_empty(), "a sun three times the preset is refused")
	var r2 := DataReader.new()
	var bare: Dictionary = doc.duplicate(true)
	bare.erase("light")
	var neutral := BarriStyle.from_dict(bare, r2)
	check(r2.errors.is_empty(), "a style without light reads: %s" % str(r2.errors))
	check(is_equal_approx(neutral.exposure, 1.0), "no light block: neutral exposure")
	check(neutral.haze_density == 0.0 and neutral.ambient_share == 0.0, "no haze, no tint")


func test_a_barri_has_its_own_exposure_at_dusk() -> void:
	var beach := BarriStyle.load_id("barceloneta", DataReader.new())
	check(beach.golden_exposure > beach.exposure, "pale sand wants less light at noon")
	var sun := DirectionalLight3D.new()
	var env := Environment.new()
	for t: float in [0.0, 1.0]:
		LightPreset.apply_blend(t, sun, ProceduralSkyMaterial.new(), env, beach)
		var want := beach.golden_exposure if t > 0.5 else beach.exposure
		check(is_equal_approx(env.tonemap_exposure, want), "exposure at %.0f" % t)
	var gotic := BarriStyle.load_id("gotic", DataReader.new())
	check(is_equal_approx(gotic.golden_exposure, gotic.exposure), "the same all day unless said")
	sun.free()


## What a floor reads on the screen in each renderer, channel by channel: the
## web adds its two passes after encoding them, Forward+ before.
func test_a_sunlit_floor_reads_the_same_on_the_web() -> void:
	var was := LightPreset.compatibility
	var sun := DirectionalLight3D.new()
	var env := Environment.new()
	var sky := ProceduralSkyMaterial.new()
	for id: String in ["", "gracia", "gotic", "barceloneta", "eixample", "sagrada_familia"]:
		var style := null if id == "" else BarriStyle.load_id(id, DataReader.new())
		for t: float in [0.0, 0.5, 1.0]:
			LightPreset.compatibility = false
			LightPreset.apply_blend(t, sun, sky, env, style)
			var full := sun.light_color.srgb_to_linear() * sun.light_energy
			var fill_energy := env.ambient_light_energy
			LightPreset.compatibility = true
			LightPreset.apply_blend(t, sun, sky, env, style)
			var web := sun.light_color.srgb_to_linear() * sun.light_energy
			var top := sky.sky_top_color.srgb_to_linear()
			var above := top.lerp(sky.sky_horizon_color.srgb_to_linear(), 0.5)
			var flat := env.ambient_light_color.srgb_to_linear() * env.ambient_light_energy
			var fill := flat.lerp(above * LightPreset.SKY_FILL, env.ambient_light_sky_contribution)
			var slant := sin(deg_to_rad(-sun.rotation_degrees.x))
			var channels: Array[Vector3] = [
				Vector3(fill.r, full.r, web.r),
				Vector3(fill.g, full.g, web.g),
				Vector3(fill.b, full.b, web.b)
			]
			for c in channels:
				var want := pow(c.x + c.y * slant, 1.0 / 2.2)
				var got := pow(c.x, 1.0 / 2.2) + pow(c.z * slant, 1.0 / 2.2)
				check(absf(got - want) < 0.01, "%s %.1f: %.3f for %.3f" % [id, t, got, want])
			check_eq(env.ambient_light_energy, fill_energy, "the shade is right as it is")
	LightPreset.compatibility = was
	sun.free()


func test_the_web_finds_the_buildings_a_low_sun_shines_past() -> void:
	var was := LightPreset.compatibility
	var sun := DirectionalLight3D.new()
	LightPreset.compatibility = true
	LightPreset.apply_blend(1.0, sun, ProceduralSkyMaterial.new(), Environment.new())
	LightPreset.compatibility = was
	var tallest := 25.0 / sin(deg_to_rad(-sun.rotation_degrees.x))
	check(sun.directional_shadow_pancake_size > tallest, "a tall roof is still in its reach")
	sun.free()
