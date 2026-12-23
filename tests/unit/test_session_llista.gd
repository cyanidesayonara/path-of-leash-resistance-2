extends TestCase
## The Llista in live play (SessionLlista): only a walk somebody plays
## counts. The title's own walk once met three of Gràcia's core items.


func _session() -> Session:
	var s := Session.new()
	s.progress = SaveProgress.new()
	s.layout = LayoutFiles.load_layout("res://data/layouts/gracia_loop.json", DataReader.new())
	s.world = SimWorld.new(1, 1, s.layout)
	s.view = CapsuleView.new()
	s.add_child(s.view)
	s.view.bind(s.world)
	s.llista_run = SessionLlista.start(s, "res://data/layouts/gracia_loop.json")
	return s


func test_nothing_is_met_before_the_first_move_or_on_the_title() -> void:
	var s := _session()
	var still: Array[InputFrame] = [InputFrame.new()]
	var walks: Array[InputFrame] = [InputFrame.new()]
	walks[0].move = Vector2(0.0, 1.0)
	s.world.dogs[0].position = s.layout.anchor("find_cinema")
	s.llista_run.step(s.world, still)
	check(s.progress.llista_met("gracia").is_empty(), "nobody has touched it yet")
	s.title_screen = TitleScreen.new()
	s.title_screen.visible = true
	s.llista_run.step(s.world, walks)
	check(s.progress.llista_met("gracia").is_empty(), "nothing is met behind the title")
	s.title_screen.visible = false
	s.llista_run.step(s.world, walks)
	check_eq(s.progress.llista_met("gracia"), ["find_cinema"] as Array[String], "played, it counts")
	s.title_screen.free()
	s.free()
