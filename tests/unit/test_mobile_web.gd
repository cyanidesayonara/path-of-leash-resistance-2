extends TestCase
## Browser/phone performance defaults, phone menu scaling, and multi-touch controls
## (docs/specs/mobile-web.md).


func test_web_perf_render_scale_budgets() -> void:
	var scales := GameSettings.SCALES
	check_eq(
		WebPerf.default_render_scale(Vector2(2560, 1440), false, false, scales),
		1.0,
		"native desktop stays at 1.0"
	)
	var web_hi := WebPerf.default_render_scale(Vector2(2560, 1440), true, false, scales)
	check(web_hi <= 0.67, "4K/1440p web browser scales 3D down (%.2f)" % web_hi)
	var web_hd := WebPerf.default_render_scale(Vector2(1280, 720), true, false, scales)
	check(web_hd <= 0.85, "720p web browser caps at 0.85 (%.2f)" % web_hd)
	var phone_hi := WebPerf.default_render_scale(Vector2(2532, 1170), true, true, scales)
	check_eq(phone_hi, 0.5, "3x DPR phone caps at 0.5")
	var phone_sm := WebPerf.default_render_scale(Vector2(844, 390), true, true, scales)
	check(phone_sm <= 0.67, "small phone caps at 0.67 (%.2f)" % phone_sm)


func test_web_perf_shells_crowd_and_shadows() -> void:
	check_eq(WebPerf.max_fur_shells(false, false), 15, "desktop keeps 15 fur shells")
	check_eq(WebPerf.max_fur_shells(true, false), 6, "web caps fur shells at 6")
	check_eq(WebPerf.max_fur_shells(true, true), 5, "phone caps fur shells at 5")
	check(
		WebPerf.crowd_near_dist(true, true) < WebPerf.crowd_near_dist(true, false),
		"phone switches crowd to coarse sooner than web desktop"
	)
	check(
		WebPerf.crowd_near_dist(true, false) < WebPerf.crowd_near_dist(false, false),
		"web switches crowd to coarse sooner than native desktop"
	)
	var sun := DirectionalLight3D.new()
	var env := Environment.new()
	env.glow_enabled = true
	WebPerf.tune_viewport(null, sun, env, true, true)
	check_eq(
		sun.directional_shadow_mode,
		DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
		"phone uses 2 shadow splits"
	)
	check_near(sun.directional_shadow_max_distance, 55.0, 0.01, "phone tightens shadow reach")
	check(not sun.directional_shadow_blend_splits, "phone disables shadow split blending")
	check(not env.glow_enabled, "phone disables glow")
	env.glow_enabled = true
	sun.directional_shadow_blend_splits = true
	WebPerf.tune_viewport(null, sun, env, true, false)
	check(not env.glow_enabled, "web desktop disables glow for WebGL2 speed")
	check(not sun.directional_shadow_blend_splits, "web disables shadow split blending")
	check_eq(WebPerf.crowd_max_dist(false, false), 0.0, "desktop crowd draw distance is unlimited")
	check(
		WebPerf.crowd_max_dist(true, true) < WebPerf.crowd_max_dist(true, false),
		"phone culls distant crowd closer than web desktop"
	)
	check_eq(WebPerf.prop_range_scale(false, false), 1.0, "desktop keeps full prop range")
	check(
		WebPerf.prop_range_scale(true, true) < WebPerf.prop_range_scale(true, false),
		"phone tightens prop culling more than web desktop"
	)
	sun.free()


func test_ui_fit_scales_menus_up_on_phones() -> void:
	check_near(UiFit.factor(Vector2(1600, 900), false), 1.0, 0.001, "desktop 900p is 1.0")
	check_near(UiFit.factor(Vector2(1280, 720), false), 0.8, 0.001, "desktop 720p is 0.8")
	var hi_phone := UiFit.factor(Vector2(2532, 1170), true)
	check(hi_phone > 1.5, "high-DPI phone scales menus up (%.2f)" % hi_phone)
	var sm_phone := UiFit.factor(Vector2(844, 390), true)
	var old_sm := UiFit.factor(Vector2(844, 390), false)
	check(sm_phone > old_sm * 1.25, "small phone menus are larger than desktop fit")


func test_touch_controls_multitouch_and_pause() -> void:
	TouchControls.reset()
	var tc := TouchControls.new()
	tc.showing = true
	TouchControls.active = true
	var screen := Vector2(1200, 600)
	# Touch left half to start floating thumbstick, drag right to steer + auto-sprint.
	check(tc.feed_touch(0, Vector2(200, 400), true, screen), "left touch grabs thumbstick")
	check(tc.feed_drag(0, Vector2(360, 400), screen), "drag updates thumbstick")
	check(TouchControls.move.x > 0.9, "thumbstick steers right (%.2f)" % TouchControls.move.x)
	check(
		(TouchControls.bits & InputFrame.Act.SPRINT) != 0, "full thumbstick drag activates sprint"
	)
	# Simultaneous second finger presses Plant on the right.
	var plant_c: Vector2 = tc._buttons["plant"]["center"]
	check(tc.feed_touch(1, plant_c, true, screen), "second finger presses Plant")
	check((TouchControls.bits & InputFrame.Act.PLANT) != 0, "Plant bit is set while held")
	check(TouchControls.move.x > 0.9, "thumbstick stays active during second finger press")
	# Release both fingers cleanly.
	check(tc.feed_touch(1, plant_c, false, screen), "releasing Plant is consumed")
	check((TouchControls.bits & InputFrame.Act.PLANT) == 0, "Plant bit clears on release")
	check(tc.feed_touch(0, Vector2(360, 400), false, screen), "releasing stick is consumed")
	check_eq(TouchControls.move, Vector2.ZERO, "stick vector resets to zero")
	check_eq(TouchControls.bits, 0, "all bits clear on release")
	# Pause button emits pause_requested on tap release.
	var paused: Array[bool] = [false]
	tc.pause_requested.connect(func() -> void: paused[0] = true)
	var pause_c: Vector2 = tc._buttons["pause"]["center"]
	check(tc.feed_touch(2, pause_c, true, screen), "pause press consumed")
	check(not paused[0], "pause waits for release")
	check(tc.feed_touch(2, pause_c, false, screen), "pause release consumed")
	check(paused[0], "pause tap emits pause_requested")
	tc.free()
	TouchControls.reset()
