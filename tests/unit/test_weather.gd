extends TestCase
## Dynamic Barcelona rain shower ("El Diluvi", J key / --weather=rain).


func test_weather_toggles_and_blends_smoothly() -> void:
	var w := WeatherView.new()
	w.bind(0.15, false, false)
	check(not w.raining, "starts clear")
	check_near(w.share, 0.0, 1e-3, "zero rain share")
	check(w.toggle(), "toggle turns rain on")
	w.update(Vector3.ZERO, WeatherView.BLEND_TIME * 0.5)
	check(w.share > 0.2 and w.share < 0.8, "rain blends in smoothly")
	w.update(Vector3.ZERO, WeatherView.BLEND_TIME)
	check_near(w.share, 1.0, 1e-3, "reaches full rain")
	var rain_wav := SoundSynth.rain_loop()
	check_eq(rain_wav.loop_mode, AudioStreamWAV.LOOP_FORWARD, "rain patter loops")
	w.free()


func test_a_street_is_wet_for_longer_than_it_rains() -> void:
	var w := WeatherView.new()
	w.bind(0.15, true, false)
	check_near(w.wet, 1.0, 1e-6, "a rainy walk starts on wet streets")
	w.toggle()
	w.update(Vector3.ZERO, WeatherView.BLEND_TIME)
	check_near(w.share, 0.0, 1e-6, "the rain has stopped")
	check(w.wet > 0.9, "and the puddles stay (%.2f)" % w.wet)
	w.update(Vector3.ZERO, WeatherView.DRY_TIME)
	check_near(w.wet, 0.0, 1e-6, "until they dry")
	w.free()


## Every floor people walk on gets wet, or one of them stays dry in the rain.
func test_every_floor_gets_wet() -> void:
	var laid := FileAccess.get_file_as_string("res://world/paving.gd")
	laid += FileAccess.get_file_as_string("res://world/barcelona_dressing.gd")
	var floors := 0
	for name in DirAccess.get_files_at("res://world/shaders"):
		var code := FileAccess.get_file_as_string("res://world/shaders/" + name)
		var walls := name in ["catalan_facade.gdshader", "foliage_sway.gdshader"]
		var sea := name in ["med_sea.gdshader", "beach_sand.gdshader"]
		if not name.ends_with(".gdshader") or walls or sea or not laid.contains(name):
			continue
		floors += 1
		var rained := code.contains("rain_on(") or code.contains("rain_on_soil(")
		check(rained, "%s gets wet" % name)
	check(floors >= 9, "and there are floors to get wet (%d)" % floors)


func test_the_volta_is_a_rainy_walk() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission("res://data/missions/volta_de_gracia.json", r)
	check_eq(r.errors, [] as Array[String], "it loads")
	var m: Mission = got[0]
	check_eq(m.weather, "rain", "in the rain")
	check_eq(LightPreset.parse(m.light), LightPreset.Setting.CLOUDY, "under a gray sky")


func test_people_put_umbrellas_up_when_it_rains() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission("res://data/missions/volta_de_gracia.json", r)
	var lay: Layout = got[1]
	var world := SimWorld.new(1, 1, lay)
	var crowd := CrowdView.new()
	crowd.bind(world)
	crowd.draw(1.0)
	var w := WeatherView.new()
	w.bind(0.15, false, false)
	var u := Umbrellas.open(crowd, w)
	u._process(0.0)
	check(not u.visible, "none on a dry day")
	w.toggle()
	w.update(Vector3.ZERO, WeatherView.BLEND_TIME)
	u._process(0.0)
	var up := u.multimesh.visible_instance_count
	check(u.visible and up >= 8, "%d of %d in the rain" % [up, world.crowd.size()])
	check(up < world.crowd.size(), "somebody forgot theirs")
	for i in up:
		var at := MeshSpots.at(u.multimesh, i).origin
		var near := INF
		for who in crowd.places():
			near = minf(near, Vector2(at.x - who.origin.x, at.z - who.origin.z).length())
		check(near < 0.35, "umbrella %d is over somebody (%.2f m)" % [i, near])
	crowd.free()
	w.free()


func test_the_shower_ends_halfway_through_the_list_with_a_rainbow() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission("res://data/missions/volta_de_gracia.json", r)
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var world := SimWorld.new(1, 1, lay)
	world.start_mission(m)
	var look := Look.new()
	look.setup({"light": "cloudy"} as Dictionary[String, String], null)
	var gray := look.env.ambient_light_color
	var w := WeatherView.new()
	w.bind(0.15, true, false)
	w.under(look, world)
	var bow: Rainbow = w.get_node("Rainbow")
	w.update(Vector3.ZERO, 1.0)
	check(w.raining and not bow.visible, "it rains, and there is no sun for a bow")
	for i in ceili(m.goals.size() * 0.5):
		world.mission.done[i] = 1
	for _s in ceili(WeatherView.CLEAR_TIME) + 1:
		w.update(Vector3.ZERO, 1.0)
	check(not w.raining, "half the list done, and it stops")
	check(bow.visible, "a rainbow, while the street is wet")
	check(look.env.ambient_light_color != gray, "under the barri's own noon")
	var toward := Vector2(bow.position.x, bow.position.z).normalized()
	var sun := Vector2(look.to_sun().x, look.to_sun().z).normalized()
	check(toward.dot(sun) < -0.99, "opposite the sun")
	for _s in ceili(WeatherView.DRY_TIME):
		w.update(Vector3.ZERO, 1.0)
	check(not bow.visible, "gone when the street has dried")
	w.toggle()
	w.update(Vector3.ZERO, 1.0)
	check(w.raining, "and J still makes it rain")
	w.free()
	look.free()
