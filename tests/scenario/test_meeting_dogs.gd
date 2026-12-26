extends TestCase
## Where each dog is met (docs/specs/meeting-dogs.md): the data, the places,
## the meeting, the save and who can be picked.

const REACHABLE := 4.2  # m from a walk's line: the reel's length less a body
const CLEAR := 0.6  # m of floor round her
const OFF_LINE := 1.4  # m off anybody's line, so nobody walks through her
const OFF_TRAFFIC := 2.5
## Barris with nobody to meet, and that is meant (decision 47): the eight are
## spread from the first barri to the last.
const NOBODY: Array[String] = [
	"park_guell", "sagrada", "montjuic", "badalona", "sant_adria", "collserola", "raval", "poblenou"
]


func _cast() -> Array[Dictionary]:
	var r := DataReader.new()
	var out := CastFiles.all(r)
	check_eq(r.errors, [] as Array[String], "the cast loads")
	return out


static func _off(route: Array[Vector3], p: Vector3) -> float:
	var best := INF
	for i in route.size() - 1:
		var a := Vector3(route[i].x, p.y, route[i].z)
		var b := Vector3(route[i + 1].x, p.y, route[i + 1].z)
		best = minf(best, Geometry3D.get_closest_point_to_segment(p, a, b).distance_to(p))
	return best


func test_everyone_but_millie_is_met_once_and_they_are_spread_over_the_barris() -> void:
	var ids: Array[String] = ["mutt"]
	var stations: Dictionary[String, bool] = {}
	for d in _cast():
		ids.append(str(d["id"]))
		stations[str(d["station"])] = true
		for key: String in ["hint", "hello"]:
			check(str(d[key]).length() in range(15, 80), "%s has a %s that fits" % [d["id"], key])
	ids.sort()
	var nine := DogBreeds.ORDER.duplicate()
	nine.sort()
	check_eq(ids, nine, "each of the nine, once")
	for at: String in Progression.load_network().barris:
		check(stations.has(at) != NOBODY.has(at), "%s has somebody to meet" % at)


func test_each_waits_in_reach_and_in_nobodys_way() -> void:
	for d in _cast():
		var lay := LayoutFiles.load_layout(str(d["layout"]), DataReader.new())
		var at: Vector2 = d["at"]
		var p := CastFiles.foot(at, lay)
		var walk := INF
		for prefix in lay.route_names():
			if prefix in ["bout", "pigeon", "castellers"]:
				continue
			var off := _off(lay.route(prefix), p)
			var least := OFF_TRAFFIC if prefix.begins_with("hazard") else OFF_LINE
			check(off > least, "%s is %.1f m off %s" % [d["id"], off, prefix])
			if not (prefix.begins_with("crowd") or prefix.begins_with("hazard")):
				walk = minf(walk, off)
		check(walk < REACHABLE, "%s is %.1f m from a walk" % [d["id"], walk])
		for s in lay.solids:
			if s.center.y + s.half.y > p.y + 0.1 and s.center.y - s.half.y < p.y + 1.0:
				var gap := Collide.gap(s, p)
				check(gap > CLEAR, "%s has room by %s (%.2f m)" % [d["id"], s.id, gap])


func _by(p: Vector3) -> SimWorld:
	var lay := LayoutFiles.load_layout("res://data/layouts/placa_del_sol.json", DataReader.new())
	var w := SimWorld.new(1, 1, lay)
	w.dogs[0].position = p
	return w


func test_a_meeting_takes_standing_there() -> void:
	var w := _by(Vector3(20.0, 0.15, 20.0))
	var far := Meeting.new(Vector3(23.0, 0.15, 20.0))
	var near := Meeting.new(Vector3(21.0, 0.15, 20.0))
	var hash_was := w.state_hash()
	var met := 0
	for i in 240:
		met += 1 if near.step(w, SimClock.DT) else 0
		check(not far.step(w, SimClock.DT), "3 m off is not a meeting")
		if i * SimClock.DT < Meeting.TIME * 0.9:
			check_eq(met, 0, "not at once")
	check_eq(met, 1, "met, and only once")
	check_eq(w.state_hash(), hash_was, "and the walk never knew")


func test_running_past_is_not_a_meeting() -> void:
	var w := _by(Vector3(20.0, 0.15, 20.0))
	w.dogs[0].velocity = Vector3(DogSim.SPEED, 0.0, 0.0)
	var m := Meeting.new(Vector3(20.5, 0.15, 20.0))
	for _i in 240:
		check(not m.step(w, SimClock.DT), "too fast to say hello")


func test_strangers_cannot_be_picked_and_friends_can() -> void:
	var saved := SaveProgress.new()
	var p := DogPicker.new()
	p.set_dogs(SessionDogs.cast(saved))
	var got: Array[String] = []
	p.picked.connect(func(id: String, who: int) -> void: got.append("%s %d" % [id, who]))
	p.open(["mutt", "bichon"])
	for id in DogBreeds.ORDER:
		check_eq(p.knows(id), id == "mutt", "%s on the first day" % id)
	p.pick("galgo")
	p.pick("bichon")
	check(got.is_empty(), "nobody she has not met")
	check(p.showing, "and the screen stays")
	p.choose_for(1)
	check(p.knows("bichon"), "the second player has Lola from the start")
	check(p.knows("mutt"), "and may take Millie")
	check(saved.record_met("galgo", ""), "Pipa is met")
	check(not saved.record_met("galgo", ""), "once")
	p.set_dogs(SessionDogs.cast(saved))
	p.open(["mutt"])
	p.pick("galgo")
	check_eq(got, ["galgo 0"] as Array[String], "and then she can be picked")
	p.free()


func test_an_old_save_keeps_the_dogs_it_walked() -> void:
	var saved := SaveProgress.load_save("res://tests/fixtures/saves/v5_sample.json")
	check_eq(saved.dogs_met, PackedStringArray(["galgo"]), "Pipa was on the leash")
	check(not saved.has_met("bichon"), "Lola is still to be met")
	saved.record_met("corgi", "")
	var back := SaveProgress.from_dict(saved.to_dict())
	check_eq(back.dogs_met, PackedStringArray(["galgo", "corgi"]), "kept, in order")
	check(SaveProgress.new().dogs_met.is_empty(), "a new save has met nobody")


func test_a_walk_seats_its_dogs_and_a_meeting_is_saved() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/eixample.json", DataReader.new())
	var sess := Session.new()
	sess.layout = lay
	sess.world = SimWorld.new(1, 1, lay)
	sess.view = CapsuleView.new()
	sess.view.bind(sess.world)
	sess.progress = SaveProgress.new()
	sess.save_path = ""
	var cast := SessionCast.start(sess, "res://data/layouts/eixample.json")
	check_eq(cast.waiting.size(), 1, "Pep is here")
	check_eq(sess.view.scents.strangers.size(), 1, "and can be smelled")
	sess.world.dogs[0].position = cast.waiting[0].position + Vector3(1.0, 0.0, 0.0)
	sess.world.dogs[0].velocity = Vector3.ZERO
	for _i in 60:
		cast.advance(1.0 / 30.0)
	check(sess.progress.has_met("corgi"), "met")
	check(cast.waiting[0].body.alert, "up on his feet")
	check(sess.view.scents.strangers.is_empty(), "no stranger any more")
	SessionDogs.choose(sess, "corgi")
	cast.advance(0.1)
	check(not cast.waiting[0].visible, "he cannot be in two places")
	sess.view.free()
	sess.free()


func test_she_steps_aside_and_comes_back() -> void:
	var dog := WaitingDog.new()
	dog.seat("bichon", Vector3(5.0, 0.0, 5.0), Vector3(5.0, 0.0, 9.0))
	var least := INF
	for i in 180:  # a dog walks at her, slowly, and stops on her place
		var z := maxf(8.0 - i / 60.0, 5.0)
		dog.update(1.0 / 60.0, PackedVector3Array([Vector3(5.0, 0.0, z)]))
		least = minf(least, (dog.position + dog.body.position).distance_to(Vector3(5.0, 0.0, z)))
	check(least > 0.6, "nobody walks through her (%.2f m)" % least)
	for i in 180:
		dog.update(1.0 / 60.0, PackedVector3Array([Vector3(5.0, 0.0, 9.0)]))
	check(dog.body.position.length() < 0.05, "back where she was")
	dog.free()


func test_the_map_says_who_is_left() -> void:
	var saved := SaveProgress.new()
	check_eq(SessionCast.unmet_at("gracia", saved), 1, "Lola")
	saved.record_met("bichon", "")
	check_eq(SessionCast.unmet_at("gracia", saved), 0, "nobody left")
