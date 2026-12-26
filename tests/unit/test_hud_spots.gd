extends TestCase
## The HUD's corner panels never cover each other (HudSpots). Santtu's PR
## 116 playtest: the feel card was drawn over the walk's goals list, both
## in the top-left corner.


func test_no_two_spots_overlap_in_the_smallest_window() -> void:
	var names: Array = HudSpots.ALL.keys()
	var rects: Array[Rect2] = []
	for n: Variant in names:
		var spot: Dictionary = HudSpots.ALL[n]
		rects.append(HudSpots.rect(spot, HudSpots.SMALLEST))
	for a in names.size():
		var ra := rects[a]
		var inside := Rect2(Vector2.ZERO, HudSpots.SMALLEST).encloses(ra)
		check(inside, "%s fits in a %s window" % [names[a], HudSpots.SMALLEST])
		for b in range(a + 1, names.size()):
			check(not ra.intersects(rects[b]), "%s and %s do not overlap" % [names[a], names[b]])


func test_the_goals_and_the_card_take_their_own_corners() -> void:
	var hud := MissionHud.new()
	hud._ready()
	var spot := HudSpots.rect(HudSpots.GOALS, HudSpots.SMALLEST)
	check_eq(hud._root.position, spot.position, "the goals list sits in its spot")
	hud.free()
	var card := FeelCardPanel.new()
	card.show_card("1. Do: something. Expect: something else.")
	var room := HudSpots.rect(HudSpots.CARD, HudSpots.SMALLEST)
	var at := card._panel.position
	check(room.has_point(at), "the card sits in its own spot (%s)" % at)
	check(not spot.has_point(at), "not on the goals list")
	card.free()


func test_a_panel_already_on_screen_is_pinned_too() -> void:
	var p := HudKit.panel()
	p.position = Vector2(-300, 40)
	HudSpots.pin(p, HudSpots.BOSS)
	check_eq([p.offset_left, p.offset_right], [0.0, 0.0], "in the middle")
	check_eq(p.offset_bottom, -66.0, "over the controls legend")
	p.free()


## The boss comes with the mission, after the HUD is up.
func test_the_prompt_makes_room_for_a_boss() -> void:
	var got := MissionFiles.load_mission("res://data/bosses/la_gavina.json", DataReader.new())
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(1, 1, lay)
	var prompt := BusinessPrompt.new()
	prompt._ready()
	var keys: Array[Dictionary] = [{}]
	for act: int in BusinessPrompt.VERBS:
		keys[0][act] = "E"
	prompt.bind(w, keys)
	check_eq(prompt._panel.offset_bottom, -66.0, "low with nobody about")
	w.start_mission(m)
	prompt._process(0.0)
	check_eq(prompt._panel.offset_bottom, -160.0, "over the banner once she is")
	prompt.free()
