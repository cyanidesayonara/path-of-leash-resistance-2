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
