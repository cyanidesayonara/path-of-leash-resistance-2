extends TestCase
## Something lost under loose earth (docs/specs/buried-find.md, backlog 90).

const WALKS: Array[String] = ["volta_de_gracia", "gotic_back", "barceloneta_back"]
const NEAR := 30.0  # m from the way their human goes


func _walk(id: String, seed_value := 1, pairs := 1) -> SimWorld:
	var r := DataReader.new()
	var got := MissionFiles.load_mission("res://data/missions/%s.json" % id, r)
	check_eq(r.errors, [] as Array[String], "%s loads" % id)
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(seed_value, pairs, lay)
	w.start_mission(m)
	return w


## Dog `i` stands at patch `n` and digs it.
func _dig(w: SimWorld, n: int, i := 0) -> void:
	var s := w.business.spots[w.buried.patches[n]]
	var at := Vector3(s.center.x, s.bottom(), s.center.z)
	var still: Array[InputFrame] = []
	for k in w.dogs.size():
		still.append(InputFrame.make(Vector2.ZERO, InputFrame.Act.DIG if k == i else 0))
	w.dogs[i].position = at
	w.humans[i].position = at + Vector3(1.5, 0.0, 0.0)
	w.reset_leash(i)
	for _t in ceili(DogBusiness.DIG_TIME * SimClock.HZ) + 2:
		w.step(still)


func _goal(w: SimWorld) -> int:
	for g in w.mission.mission.goals.size():
		if w.mission.mission.goals[g].kind == MissionGoal.Kind.FIND:
			return g
	return -1


func test_a_seed_says_which_patch_it_is_under() -> void:
	var under: Dictionary[int, bool] = {}
	for s in 12:
		var w := _walk("volta_de_gracia", s + 1)
		check_eq(w.buried.patches.size(), 4, "four patches")
		under[w.buried.under] = true
		check_eq(
			_walk("volta_de_gracia", s + 1).buried.under, w.buried.under, "the same for a seed"
		)
	check(under.size() >= 3, "and not always the same one: %s" % [under.keys()])


func test_the_right_patch_is_a_trick_and_the_goal_and_the_wrong_one_is_not() -> void:
	var w := _walk("volta_de_gracia")
	var g := _goal(w)
	var right := w.buried.patches.find(w.buried.under)
	_dig(w, (right + 1) % 4)
	check(w.buried.dug(0, w.buried.patches[(right + 1) % 4]), "she has dug the wrong one")
	check_eq(w.buried.found_by, -1, "nothing there")
	check_eq(w.mission.done[g], 0, "and no goal")
	var before := w.state_hash()
	_dig(w, right)
	check_eq(w.buried.found_by, 0, "here it is")
	check_eq(w.mission.done[g], 1, "the goal is met")
	check(w.combos[0].tricks.has(ComboSim.Trick.TREASURE), "and it is a trick")
	check(w.state_hash() != before, "it is in the hash")
	check_eq(w.combos[0].tricks.count(ComboSim.Trick.TREASURE), 1, "once")


func test_the_dog_who_digs_it_up_has_the_trick() -> void:
	var w := _walk("volta_de_gracia", 1, 2)
	_dig(w, w.buried.patches.find(w.buried.under), 1)
	check_eq(w.buried.found_by, 1, "the second dog found it")
	check(w.combos[1].tricks.has(ComboSim.Trick.TREASURE), "hers")
	check(not w.combos[0].tricks.has(ComboSim.Trick.TREASURE), "not the other one's")


func test_any_dog_smells_it_near_by_and_no_further() -> void:
	var w := _walk("volta_de_gracia")
	var at := w.buried.at
	check(w.buried.smelled_from(at + Vector3(BuriedFind.SCENT - 0.5, 0.0, 0.0)), "near by")
	check(not w.buried.smelled_from(at + Vector3(BuriedFind.SCENT + 0.5, 0.0, 0.0)), "too far")
	_dig(w, w.buried.patches.find(w.buried.under))
	check(not w.buried.smelled_from(at), "and it is gone once it is out")


func test_a_dog_without_a_nose_is_led_there_with_sniff_held() -> void:
	var w := _walk("volta_de_gracia")
	var view := CapsuleView.new()
	view.bind(w)
	view.set_breed("bichon")
	w.dogs[0].position = w.buried.at + Vector3(6.0, 0.0, 0.0)
	view.draw(1.0, 0.1)
	check_eq(view.scents._airs.size(), 0, "nothing in passing")
	w.dogs[0].sniffing = true
	view.draw(1.0, 0.1)
	check_eq(view.scents._airs.size(), 1, "one ribbon with her nose down, and no other smell")
	w.dogs[0].position = w.buried.at + Vector3(40.0, 0.0, 0.0)
	for _k in 90:
		view.draw(1.0, 1.0 / 60.0)
	check_eq(view.scents._airs.size(), 0, "too far off")
	# a dog with the nose has it among the rest, with nobody asking for it
	w.mission = null
	var near := view.scents.around(w.buried.at + Vector3(6.0, 0.0, 0.0))
	check(near.any(func(s: Dictionary) -> bool: return s["of"] == Scents.Of.BURIED), "Millie too")
	view.free()


func test_every_patch_can_be_stood_at_near_the_way() -> void:
	for id in WALKS:
		var w := _walk(id)
		check(_goal(w) >= 0, "%s asks for it" % id)
		check(w.buried.item in LostThings.ITEMS, "%s: %s is a thing" % [id, w.buried.item])
		var way: Array[Vector3] = [w.humans[0].position]
		way.append_array(w.humans[0].route)
		for k in w.buried.patches:
			var s := w.business.spots[k]
			check_eq(s.variant, w.buried.item, "%s: one thing in a barri" % s.id)
			var at := Vector3(s.center.x, s.bottom(), s.center.z)
			var out := Collide.push_out_near(w.solid_grid, at, 0.55, DogSim.HEIGHT)
			check(out.distance_to(at) < 0.01, "%s: %s has something on it" % [id, s.id])
			var gap := INF
			for n in range(1, way.size()):
				var a := Vector2(way[n - 1].x, way[n - 1].z)
				var b := Vector2(way[n].x, way[n].z)
				var p := Vector2(at.x, at.z)
				gap = minf(gap, Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p))
			check(gap < NEAR, "%s: %s is %.0f m off the way" % [id, s.id, gap])
