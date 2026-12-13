extends TestCase
## Live-diorama title screen activation rules and button intents.


func test_should_show_title_only_on_bare_launch_or_explicit_flag() -> void:
	var bare: Dictionary[String, String] = {}
	check(TitleScreen.should_show(bare, false), "bare launch shows title screen")
	check(not TitleScreen.should_show(bare, true), "playtest empty opts skip title")
	var flagged: Dictionary[String, String] = {"title": "1"}
	check(TitleScreen.should_show(flagged, true), "--title=1 forces title in playtest")
	var mission: Dictionary[String, String] = {"mission": "free"}
	check(not TitleScreen.should_show(mission, false), "--mission bypasses title")
	var layout: Dictionary[String, String] = {"layout": "res://data/layouts/placa_del_sol.json"}
	check(not TitleScreen.should_show(layout, false), "--layout bypasses title")
	var drive: Dictionary[String, String] = {"drive": "res://tools/drives/test_street.json"}
	check(not TitleScreen.should_show(drive, false), "--drive bypasses title")
	var coop: Dictionary[String, String] = {"players": "2"}
	check(not TitleScreen.should_show(coop, false), "--players bypasses title")


func test_title_screen_open_close_and_launch_signal() -> void:
	var ts := TitleScreen.new()
	check(not ts.showing and not ts.visible, "hidden initially")
	ts.open()
	check(ts.showing and ts.visible, "open shows title screen")
	var got_path: Array[String] = [""]
	var got_players: Array[int] = [0]
	ts.start_walk.connect(
		func(p: String, n: int) -> void:
			got_path[0] = p
			got_players[0] = n
	)
	ts._launch(TitleScreen.FIRST_WALK, 1)
	check(not ts.showing and not ts.visible, "launch closes title screen")
	check_eq(got_path[0], TitleScreen.FIRST_WALK, "emits first walk path")
	check_eq(got_players[0], 1, "emits player count")
	ts.free()
