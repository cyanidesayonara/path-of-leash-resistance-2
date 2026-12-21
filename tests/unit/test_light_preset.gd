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


## Backlog 48: in the same preset the Gotic is darker, cooler, hazier and
## greyer than Gracia; no style leaves the preset untouched.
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
	check(sun.light_energy < gracia_sun, "a dimmer sun in the Gotic")
	check(b.tonemap_exposure < a.tonemap_exposure, "a darker picture")
	check(b.ambient_light_energy < a.ambient_light_energy, "a dimmer fill")
	check(b.ambient_light_color.b > b.ambient_light_color.r, "a cool fill")
	check(b.fog_enabled and b.fog_density > a.fog_density, "haze in the alleys at noon")
	var ga := LightPreset.grade(LightPreset.Setting.DAY, gracia)
	var gb := LightPreset.grade(LightPreset.Setting.DAY, gotic)
	check(gb.x < ga.x and gb.y > ga.y, "greyer and harder in the Gotic")
	LightPreset.apply(LightPreset.Setting.GOLDEN, sun, sky, b, gotic)
	var down_ferran := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(sun.rotation_degrees.y))
	check(down_ferran.x > 0.99, "the Gotic's low sun runs down Carrer de Ferran (%s)" % down_ferran)
	LightPreset.apply(LightPreset.Setting.GOLDEN, sun, sky, a, gracia)
	check(
		is_equal_approx(sun.rotation_degrees.y, LightPreset.GOLDEN_SUN.y),
		"Gracia keeps the preset's sun"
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


func test_the_webs_noon_is_brought_down_and_its_dusk_is_not() -> void:
	var was := LightPreset.compatibility
	var sun := DirectionalLight3D.new()
	var env := Environment.new()
	var sky := ProceduralSkyMaterial.new()
	var got: Dictionary[String, Vector2] = {}
	for web: bool in [false, true]:
		LightPreset.compatibility = web
		for t: float in [0.0, 1.0]:
			LightPreset.apply_blend(t, sun, sky, env)
			got["%s %.0f" % [web, t]] = Vector2(sun.light_energy, env.ambient_light_energy)
	LightPreset.compatibility = was
	check(got["true 0"].x < got["false 0"].x * 0.5, "a lower sun at noon on the web")
	check(got["true 0"].y < got["false 0"].y * 0.5, "and a lower fill")
	check_eq(got["true 1"], got["false 1"], "golden hour is the same everywhere")
	sun.free()
