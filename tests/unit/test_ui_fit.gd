extends TestCase
## UiFit: menus laid out for 1600x900 scale down to fit a smaller window,
## never up, so at 1280x720 nothing runs off the bottom.


func test_the_factor_shrinks_to_the_tighter_side_and_never_grows() -> void:
	check_eq(UiFit.factor(Vector2(1600, 900)), 1.0, "the design size is 1")
	check_eq(UiFit.factor(Vector2(1920, 1080)), 1.0, "a bigger window is 1")
	check_eq(UiFit.factor(Vector2(1280, 720)), 0.8, "CrazyGames' embed is 0.8")
	check_eq(UiFit.factor(Vector2(1280, 800)), 0.8, "the low-end laptop is held by its width")
	check_eq(UiFit.factor(Vector2(1600, 600)), 600.0 / 900.0, "a short window by its height")
	check_eq(UiFit.factor(Vector2.ZERO), 1.0, "no window yet is 1")


func test_every_menu_is_fitted() -> void:
	var menus: Array[CanvasLayer] = [
		PauseMenu.new(),
		TitleScreen.new(),
		TransitMap.new(),
		MissionMenu.new(),
		SettingsMenu.new(),
		ResultsCard.new(),
		LlistaPanel.new(),
	]
	for m in menus:
		var script: Script = m.get_script()
		var who := String(script.get_global_name())
		m.call("_ready")
		var fits := m.get_children().filter(func(c: Node) -> bool: return c is UiFit)
		check_eq(fits.size(), 1, "%s holds one UiFit" % who)
		if fits.size() == 1:
			var fit: UiFit = fits[0]
			check_eq(fit.get_child_count(), 1, "%s: its root alone inside it" % who)
		m.free()
