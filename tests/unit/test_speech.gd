extends TestCase
## Speech bubbles (docs/specs/speech.md).

const SCREEN := Vector2(1280, 720)


func test_two_who_stand_close_do_not_talk_over_each_other() -> void:
	var b := _bubbles()
	var lines: Array[SpeechBubbles.Line] = [
		_line(1, "Hola, Biònica!", Vector2(600, 400), 9.0),
		_line(2, "Ei!", Vector2(615, 405), 8.0),
		_line(3, "Good price, my friend!", Vector2(590, 398), 12.0),
	]
	b.show_all(lines, 0.1)
	var all := b.rects()
	check_eq(all.size(), 3, "all three are heard")
	for i in all.size():
		for j in i:
			check(not all[i].intersects(all[j]), "%s on %s" % [b.texts()[i], b.texts()[j]])
	b.free()


func test_the_hud_stays_clear_whoever_talks_behind_it() -> void:
	var b := _bubbles()
	for spot: Dictionary in HudSpots.ALL.values():
		b.taken.append(HudSpots.rect(spot, SCREEN))
	for k in 60:
		var at := Vector2(40.0 + (k * 211) % 1200, 60.0 + (k * 97) % 600)
		b.show_all([_line(k + 1, "Hey, easy, buddy!", at, 6.0, k % 2 == 0)], 0.1)
		for r in b.rects():
			check(Rect2(Vector2.ZERO, SCREEN).encloses(r), "%s is on the screen" % r)
			for panel in b.taken:
				check(not r.intersects(panel), "%s from %s is off the panel at %s" % [r, at, panel])
	b.free()


func test_your_own_human_goes_first_and_a_crowd_never_fills_the_screen() -> void:
	var b := _bubbles()
	var lines: Array[SpeechBubbles.Line] = []
	for k in 9:
		lines.append(_line(k + 1, "Bon preu!", Vector2(100 + k * 130, 300), 5.0 + k))
	lines.append(_line(99, "Hey! No!", Vector2(640, 320), 30.0, true))
	b.show_all(lines, 0.1)
	check_eq(b.texts().size(), SpeechBubbles.MOST, "so many at once")
	check_eq(b.texts()[0], "Hey! No!", "theirs before all others")
	b.show_all([] as Array[SpeechBubbles.Line], 0.1)
	check(b.texts().is_empty(), "and then it is quiet")
	b.free()


func test_each_half_of_a_split_screen_keeps_its_own() -> void:
	var b := _bubbles()
	b.half = Vector2(-1, 0)
	b.show_all([_line(1, "You caught them! Good dog!", Vector2(630, 300), 5.0, true)], 0.1)
	check(b.rects()[0].end.x < SCREEN.x * 0.5, "left of the cut")
	b.free()


func test_every_shape_goes_round_its_words() -> void:
	for shape: int in SpeechBubbles.Shape.values():
		for room: Vector2 in [Vector2(60, 36), Vector2(260, 90)]:
			var edge := SpeechBubbles.outline(
				room, Vector2(10, room.y), shape as SpeechBubbles.Shape
			)
			check(not Geometry2D.triangulate_polygon(edge).is_empty(), "%d can be filled" % shape)
			var pad := SpeechBubbles.padding(shape as SpeechBubbles.Shape)
			var words := (room - pad * 2.0) * Vector2(0.5, 0.36)  # letters are less tall than their line
			for at: Vector2 in [
				words, -words, Vector2(words.x, -words.y), Vector2(-words.x, words.y)
			]:
				check(
					Geometry2D.is_point_in_polygon(at, edge),
					"%d holds %s of %s" % [shape, at, room]
				)


func test_a_shout_carries_further_than_a_word_and_yours_always() -> void:
	var root := Node3D.new()
	var said := Speech.open(root, Speech.Kind.SAY, "Hola!")
	var shout := Speech.open(root, Speech.Kind.SHOUT, "Ei!")
	check(not said.visible, "nobody has said it yet")
	check(said.is_heard(10.0) and not said.is_heard(30.0), "a word, near")
	check(shout.is_heard(30.0), "a shout, from over there")
	said.yours = true
	check(said.is_heard(300.0), "your own human, from anywhere")
	root.free()


func test_people_say_things_without_dashes() -> void:
	var text := FileAccess.get_file_as_string("res://data/words/play.json")
	check(not text.contains("—"), "a comma does it")


func _bubbles() -> SpeechBubbles:
	var b := SpeechBubbles.new()
	b.set_anchors_preset(Control.PRESET_TOP_LEFT)
	b.size = SCREEN
	return b


func _line(key: int, text: String, from: Vector2, far: float, yours := false) -> SpeechBubbles.Line:
	var l := SpeechBubbles.Line.new()
	l.key = key
	l.text = text
	l.from = from
	l.far = far
	l.yours = yours
	return l
