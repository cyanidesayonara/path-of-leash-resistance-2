extends TestCase
## Swimming (docs/specs/swimming.md): the sand goes on down under the sea, a
## dog and a human float where it is too deep to stand, the floats keep them
## near, and nothing off Badalona's beach has any of it.

const TIER := "full"  # swims for a minute
const BANY := "res://data/missions/badalona_bany.json"
const BADALONA := "res://data/layouts/badalona.json"


func _layout() -> Layout:
	return LayoutFiles.load_layout(BADALONA, DataReader.new())


## The pair in the sea at `at`, the human with nowhere to go.
func _afloat(at: Vector3) -> SimWorld:
	var w := SimWorld.new(2, 1, _layout())
	w.crowd = null
	w.hazards = null
	w.humans[0].start(at, [] as Array[Vector3])
	w.humans[0].collide(w.solid_grid)
	w.dogs[0].position = at + Vector3.LEFT * 1.5
	w.dogs[0].collide(w.solid_grid)
	w.reset_leash(0)
	_run(w, Vector2.ZERO, 0.1)
	return w


func _run(w: SimWorld, move: Vector2, seconds: float, bits := 0) -> void:
	for _k in roundi(seconds * SimClock.HZ):
		w.step([InputFrame.make(move, bits)] as Array[InputFrame])


func test_they_walk_on_the_sand_that_is_drawn() -> void:
	var sea := _layout().sea
	var span := sea.zones[1]
	var mesh := Coast.slope(span, sea.shore, sea.sand, sea.sand - sea.level)
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var far := 0.0
	for p in points:
		far = maxf(far, absf(p.y - sea.bed(p.x, p.z)))
	check(far < 0.001, "the drawn slope is the one they stand on (%.4f m off)" % far)


func test_they_float_and_the_leash_does_too() -> void:
	var w := _afloat(Vector3(70.0, -1.3, 160.0))
	var sea := w.solid_grid.sea
	check_near(w.dogs[0].position.y, sea.level - SwimSea.DOG_DRAUGHT, 1e-6, "she floats")
	check_near(w.humans[0].position.y, sea.level - SwimSea.HUMAN_DRAUGHT, 1e-6, "so do they")
	check_near(w.dogs[0].water, 1.0, 1e-6, "off her feet")
	check(w.humans[0].hand().y > sea.level, "the hand on the leash is out of the water")
	_run(w, Vector2.RIGHT, 2.0)
	for p in w.ropes[0].points:
		check(p.y > sea.level - 0.02, "no part of the leash goes under (%.2f)" % p.y)


func test_a_swimmer_is_slower_and_has_nothing_to_brace_on() -> void:
	var w := _afloat(Vector3(70.0, -1.3, 160.0))
	_run(w, Vector2.LEFT, 0.6)
	var pace := w.dogs[0].velocity.length()
	check_near(pace, DogSim.SPEED * SwimSea.DOG_PACE, 0.05, "about half her walk")
	_run(w, Vector2.ZERO, 0.5, InputFrame.Act.PLANT | InputFrame.Act.DIG)
	check(not w.dogs[0].planted, "no planting her feet")
	check_eq(w.business.digs, 0, "and no digging")


func test_the_floats_keep_them_in() -> void:
	var sea := _layout().sea
	for way: Vector2 in [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		for zone in sea.zones:
			var dog := DogSim.new()
			var grid := SolidGrid.new(_layout().solids)
			grid.sea = sea
			dog.position = Vector3((zone.x + zone.y) * 0.5, sea.level, 158.0)
			for _k in 60 * SimClock.HZ:
				dog.step(InputFrame.make(way, InputFrame.Act.SPRINT), SimClock.DT)
				dog.collide(grid)
			var p := dog.position
			check(p.z < sea.far, "not past the line (%s)" % p)
			check(p.x > zone.x and p.x < zone.y, "nor round the end of it (%s)" % p)


func test_nobody_gets_in_under_the_pier() -> void:
	var sea := _layout().sea
	var under := Vector3(15.0, 0.08, sea.shore + 0.4)  # coord-ok
	check(sea.hold(under, 0.3).z < sea.shore, "back on the sand")
	var on := Vector3(15.0, 2.15, 160.0)  # coord-ok
	check_eq(sea.hold(on, 0.3), on, "on the pier it is only something to look at")
	check_near(sea.stand(on, SwimSea.DOG_DRAUGHT), on.y, 1e-6, "and holds nobody up")


func test_out_again_they_are_dry() -> void:
	var w := _afloat(Vector3(70.0, -1.3, 156.0))
	w.humans[0].start(w.humans[0].position, [Vector3(70.0, 0.08, 139.0)] as Array[Vector3])
	_run(w, Vector2.UP * 0.4, 22.0)
	check(w.humans[0].arrived, "they walked out")
	check_near(w.dogs[0].position.y, 0.08, 1e-6, "she stands on the sand")
	check_near(w.dogs[0].water + w.humans[0].water, 0.0, 1e-6, "dry")


func test_a_dunking_scores_once_and_the_phone_is_left_alone() -> void:
	var w := _afloat(Vector3(70.0, -1.3, 160.0))
	w.humans[0].start(w.humans[0].position, [Vector3(120.0, -1.3, 160.0)] as Array[Vector3])
	var dunks := 0
	var texted := 0
	for _k in 20 * SimClock.HZ:
		w.step([InputFrame.make(Vector2.RIGHT * 0.3)] as Array[InputFrame])
		dunks = maxi(dunks, w.combos[0].tricks.count(ComboSim.Trick.DUNK))
		texted += 0 if w.autopilots[0].state == HumanAutopilot.State.WALK else 1
	check_eq(texted, 0, "no texting in the sea")
	check_eq(dunks, 1, "one DUNK")


func test_the_swim_is_the_walk() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission(BANY, r)
	check_eq(r.errors, [] as Array[String], "it loads")
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(1, 1, lay)
	w.start_mission(m)
	w.humans[0].start(m.route[1], m.route)
	w.humans[0].next = 2
	w.dogs[0].position = m.route[1] + Vector3.LEFT
	w.reset_leash(0)
	for _k in 60 * SimClock.HZ:
		var to := w.humans[0].position + Vector3.BACK - w.dogs[0].position
		w.step([InputFrame.make(Vector2(to.x, to.z).limit_length(1.0))] as Array[InputFrame])
	var goal := 0
	for k in m.goals.size():
		goal = k if m.goals[k].kind == MissionGoal.Kind.SWIM else goal
	check_eq(w.mission.done[goal], 1, "ten seconds together")


func test_only_a_layout_that_says_so_has_a_sea_to_swim_in() -> void:
	var gracia := LayoutFiles.load_layout("res://data/layouts/montjuic.json", DataReader.new())
	check(gracia.sea == null, "no sea at Montjuïc")
	var r := DataReader.new()
	var bad := {"shore": 1.0, "far": 5.0, "sand": 0.0, "level": 1.0, "span": [0, 9], "zones": []}
	check(SwimSea.from_dict(bad, r) == null and not r.errors.is_empty(), "a bad one says why")


func test_the_sea_shows_who_is_in_it() -> void:
	var w := _afloat(Vector3(70.0, -1.3, 160.0))
	var view := CapsuleView.new()
	view.bind(w)
	for _k in 30:
		view.before_step()
		w.step([InputFrame.make(Vector2.RIGHT)] as Array[InputFrame])
		view.draw(1.0, 1.0 / 30.0)
	check(view.sea.visible, "rings")
	check_eq(view._humans[0].mood, HumanBody.Mood.SWIM, "the human swims")
	check(view._humans[0].phone.position.y - SwimSea.HUMAN_DRAUGHT > 0.25, "the phone is dry")
	view.free()
	var built := GreyboxBuilder.build(_layout())
	for part: String in ["SwimCord", "Floats0", "Floats1", "Buoys"]:
		check(built.find_child(part, true, false) != null, "%s is there" % part)
	built.free()
