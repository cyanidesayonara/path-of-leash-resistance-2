extends TestCase
## Food in the street and litter (docs/specs/street-life.md): a dog eats what
## she gets her nose to, once, and it is a trick in her own pair's combo; every
## food and every thrown away thing has a mesh of a sensible size.

const GRACIA := "res://data/layouts/gracia_loop.json"


func test_a_dog_eats_what_she_reaches_once() -> void:
	var w := _world(2)
	var s := w.snacks
	check(s != null and s.spots.size() >= 3, "Gràcia has food in the street")
	var there := s.spots[0]
	w.dogs[0].position = there + Vector3(SnackSim.REACH + 0.05, 0, 0)
	w.dogs[1].position = there + Vector3(0, 3.0, 0)
	s.step(w.dogs)
	check_eq(s.eaten[0], 0, "out of reach, and out of reach on another floor")
	var before := w.state_hash()
	w.dogs[1].position = there + Vector3(0, 0, SnackSim.REACH - 0.05)
	s.step(w.dogs)
	check_eq(s.eaten[0], 2, "dog 1 had it")
	check_eq(Array(s.had), [0, 1], "and it is counted hers")
	check(w.state_hash() != before, "the state is in the hash")
	w.dogs[0].position = there
	s.step(w.dogs)
	check_eq(Array(s.had), [0, 1], "nothing left for dog 0")
	w.combos[0].step(w, SimClock.DT)
	w.combos[1].step(w, SimClock.DT)
	check_eq(w.combos[0].multiplier, 0, "no trick for pair 0")
	check_eq(Array(w.combos[1].tricks), [ComboSim.Trick.SNACK], "a SNACK for pair 1")
	w.combos[1].step(w, SimClock.DT)
	check_eq(w.combos[1].multiplier, 1, "one, not one a step")


func test_every_food_is_drawn_and_is_eaten_on_screen() -> void:
	var cache: Dictionary[String, Material] = {}
	for food in SnackSim.FOODS:
		var box := SnackView.mesh_of(food, cache).get_aabb()
		check(box.position.y > -0.012, "%s lies on the ground (%.3f)" % [food, box.position.y])
		var longest := maxf(box.size.x, box.size.z)
		check(longest > 0.14 and longest < 0.4, "%s is %.2f m long" % [food, longest])
	var w := _world(1)
	for food in w.snacks.foods:
		check(food in SnackSim.FOODS, "%s is a food" % food)
	var root := Node3D.new()
	var v := SnackView.open(root, w)
	check_eq(v._food.size(), w.snacks.spots.size(), "one for each")
	w.snacks.eaten[0] = 1
	v._process(0.1)
	check(v._crumbs[0] != null and v._food[0].scale.x < v._food[1].scale.x, "it goes down")
	v._process(0.2)
	check(not v._food[0].visible and v._food[1].visible, "gone, the others lie there")
	root.free()


func test_nobody_dropped_any_in_a_layout_without() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/test_street.json", DataReader.new())
	var w := SimWorld.new(1, 1, lay)
	check(w.snacks == null, "no food, no state")
	check(SnackView.open(null, w) == null, "and no view")


func test_litter_is_drawn_within_its_collider() -> void:
	var lay := LayoutFiles.load_layout(GRACIA, DataReader.new())
	var cache: Dictionary[String, Material] = {}
	var seen: Dictionary[String, bool] = {}
	for s in lay.loose:
		if not s.id.begins_with("litter_") or seen.has(s.kind.id):
			continue
		seen[s.kind.id] = true
		var mesh := Litter.mesh(s, cache)
		check(mesh != null, "%s has a mesh" % s.kind.id)
		if mesh != null:
			var room := AABB(-s.half, s.half * 2.0).grow(0.015)
			check(
				room.encloses(mesh.get_aabb()), "%s: %s in %s" % [s.kind.id, mesh.get_aabb(), room]
			)
	check(seen.size() >= 5, "%d kinds of litter" % seen.size())


func _world(players: int) -> SimWorld:
	return SimWorld.new(5, players, LayoutFiles.load_layout(GRACIA, DataReader.new()))
