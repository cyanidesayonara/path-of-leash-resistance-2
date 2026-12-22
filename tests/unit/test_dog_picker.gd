extends TestCase
## The dog picker (docs/specs/dog-picker.md) and the title's wordmark.


func _picker() -> DogPicker:
	var p := DogPicker.new()
	p.set_dogs(SessionDogs.cast())
	return p


func test_every_dog_has_a_row_and_a_line() -> void:
	var p := _picker()
	for id in DogBreeds.ORDER:
		check(p.row(id) != null, "%s can be picked" % id)
	for d in SessionDogs.cast():
		check(str(d["breed"]) != "", "%s has a breed" % d["name"])
		check(str(d["line"]).length() in range(20, 90), "%s has a line that fits" % d["name"])
	p.free()


func test_looking_is_not_picking() -> void:
	var p := _picker()
	var got: Array[String] = []
	p.picked.connect(func(id: String, who: int) -> void: got.append("%s %d" % [id, who]))
	p.open(["mutt"])
	check_eq(p.looking_at(), "mutt", "opens on the dog that is walking")
	p.row("gos").mouse_entered.emit()
	check_eq(p.looking_at(), "gos", "a row under the mouse shows its dog")
	check(got.is_empty(), "and picks nobody")
	p.row("gos").pressed.emit()
	check_eq(got, ["gos 0"] as Array[String], "a press picks")
	check(p.showing, "and stays, to look at her")
	p.row("gos").pressed.emit()
	check(not p.showing, "picking her again is being done")
	check_eq(got.size(), 1, "without picking twice")
	p.free()


func test_it_takes_every_key_and_esc_closes_it() -> void:
	var p := _picker()
	check(not p.handle_key(KEY_ESCAPE), "closed, it takes none")
	p.open(["mutt"])
	check(p.handle_key(KEY_R), "no restart under it")
	check(p.showing, "still open")
	check(p.handle_key(KEY_ESCAPE), "Esc is its own")
	check(not p.showing, "and closes it")
	p.free()


func test_the_second_player_picks_too() -> void:
	var p := _picker()
	var got: Array[String] = []
	p.picked.connect(func(id: String, who: int) -> void: got.append("%s %d" % [id, who]))
	p.open(["mutt", "bichon"])
	p.choose_for(1)
	check_eq(p.looking_at(), "bichon", "the second dog's own")
	p.pick("chihuahua")
	p.choose_for(0)
	check_eq(p.looking_at(), "mutt", "the first dog is as it was")
	check_eq(got, ["chihuahua 1"] as Array[String], "picked for the second player")
	p.free()


func test_a_choice_is_worn_and_saved() -> void:
	var path := "user://test_dog_picker_save.json"
	var sess := Session.new()
	var lay := LayoutFiles.load_layout("res://data/layouts/placa_del_sol.json", DataReader.new())
	sess.world = SimWorld.new(1, 2, lay)
	sess.view = CapsuleView.new()
	sess.view.bind(sess.world)
	sess.progress = SaveProgress.new()
	sess.save_path = path
	SessionDogs.choose(sess, "bulldog", 0)
	SessionDogs.choose(sess, "ratonero", 1)
	check_eq(sess.view.breed_names, ["bulldog", "ratonero"] as Array[String], "worn at once")
	var back := SaveProgress.load_save(path)
	check_eq(back.dog_breed, "bulldog", "Mochi is saved")
	check_eq(back.dog_breed_2, "ratonero", "and Perla for the second player")
	sess.progress = back
	SessionDogs.dress(sess, {"dog": "galgo"} as Dictionary[String, String])
	check_eq(sess.view.breed_names, ["galgo", "ratonero"] as Array[String], "--dog wins")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	sess.view.free()
	sess.free()


func test_the_stage_keeps_each_dog_it_has_built() -> void:
	var st := DogStage.new()
	st.present("mutt")
	var millie := st.shown()
	st.present("corgi")
	check(st.shown() != millie and st.shown().breed == "corgi", "Pep takes her place")
	check(not millie.visible, "and she steps off")
	st.prance()
	st.advance(0.1)
	check(st.shown().speed > 0.0, "picked, he trots")
	st.advance(DogStage.PRANCE)
	st.advance(0.1)
	check_eq(st.shown().speed, 0.0, "then stands")
	st.present("mutt")
	check(st.shown() == millie, "she was not built again")
	st.free()


## docs/SERIES.md, The name and the logo.
func test_the_wordmark_is_the_series_logo() -> void:
	var w := Wordmark.new(400.0)
	var said: Array[String] = []
	var size_of: Dictionary[String, int] = {}
	for l in w._lines:
		said.append(l["text"])
		size_of[l["text"]] = l["px"]
	check_eq(said, ["PATH OF", "LEASH", "RESISTANCE", "2"] as Array[String], "stacked in order")
	check(size_of["LEASH"] > size_of["RESISTANCE"], "LEASH is the biggest word")
	check(size_of["RESISTANCE"] > size_of["PATH OF"], "PATH OF the smallest")
	check(size_of["2"] > size_of["LEASH"], "and a big 2")
	check(w.custom_minimum_size.x < 600.0, "with room for it")
	check(Wordmark.LEASH == Color("#bd4733") and Wordmark.INK == Color("#452617"), "its colors")
	w.free()
