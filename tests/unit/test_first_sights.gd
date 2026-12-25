extends TestCase
## A barri's first sight (docs/specs/cutscenes.md, First sights): every barri
## has a short film of what it is known by, in its own streets, with nobody in
## it, and the camera never goes through anything.

const LONGEST := 8.0  # s: it comes between a player and the walk
const ROOM := 0.4  # m between the lens and anything solid
const EVERY := 0.05  # s between looks


func test_every_barri_has_one_and_no_camera_goes_through_a_wall() -> void:
	var net := SessionUi.network()
	check(net.barris.size() >= 11, "the barris")
	for at: String in net.barris:
		var r := DataReader.new()
		var film := Cutscene.load_file(SessionUi.SIGHT % at, r)
		check_eq(r.errors, [] as Array[String], "%s reads" % at)
		if film == null:
			continue
		check(film.length <= LONGEST, "%s: %.1f s" % [at, film.length])
		check(film.actors.is_empty(), "%s: nobody in it" % at)
		check_eq(film.stage, SessionFilms.WORLD, "%s: in its own streets" % at)
		check_eq(film.captions.size(), 1, "%s: its name" % at)
		var walk := net.walks_at(at)[0]
		var layout: Layout = MissionFiles.load_mission(walk, DataReader.new())[1]
		var hit := _hit(film, layout)
		check(hit == "", "%s: the camera is in %s" % [at, hit])


## The first solid the lens goes into, or "".
func _hit(film: Cutscene, layout: Layout) -> String:
	for i in int(film.length / EVERY):
		var eye: Vector3 = film.camera_at(i * EVERY)["eye"]
		if eye.y < layout.ground_y + ROOM:
			return "the ground at %.2f s" % (i * EVERY)
		for s in layout.solids:
			var d := s.center - eye
			if absf(d.y) > s.half.y + ROOM:
				continue
			var local := Collide._local(s, eye)
			if absf(local.x) < s.half.x + ROOM and absf(local.y) < s.half.z + ROOM:
				return "%s at %.2f s" % [s.id, i * EVERY]
	return ""


func test_a_film_with_somebody_in_it_hushes_the_barri_and_a_sight_does_not() -> void:
	for path: String in [SessionUi.SIGHT % "gotic", "res://data/cutscenes/arrival.json"]:
		var film := CutscenePlayer.of(path)
		check_eq(film.cutscene.hushes(), path.contains("arrival"), path)
		film.free()
