extends TestCase
## Millie's nose (docs/specs/dog-traits.md): what there is to smell, from how
## far, and that it is only drawn.

const WALK := "res://data/missions/first_walk.json"
const SNIFF := InputFrame.Act.SNIFF

var _lay: Layout


func _world() -> SimWorld:
	var r := DataReader.new()
	var m := MissionFiles.load_mission(WALK, r)
	check_eq(r.errors, [] as Array[String], "the walk loads")
	_lay = m[1]
	var w := SimWorld.new(1, 1, _lay)
	var mission: Mission = m[0]
	w.start_mission(mission)
	return w


func _nose(w: SimWorld) -> Scents:
	var s := Scents.new()
	s.bind(w)
	return s


func test_sniff_held_smells_from_anywhere_and_a_sprint_nothing() -> void:
	var d := DogSim.new()
	d.step(InputFrame.make(Vector2.ZERO, SNIFF), SimClock.DT)
	check(d.sniffing, "her nose is down")
	check_eq(Scents.strength(d, 80.0), 1.0, "from 80 m")
	d.step(InputFrame.make(Vector2.ZERO), SimClock.DT)
	check_eq(Scents.strength(d, 80.0), 0.0, "and not in passing")
	check(Scents.strength(d, 2.0) > Scents.strength(d, 6.0), "nearer is stronger")
	check(Scents.strength(d, 6.0) > 0.0, "a little, from 6 m")
	d.velocity = Vector3(DogSim.SPEED * DogSim.TURBO_MULT, 0.0, 0.0)
	check_eq(Scents.strength(d, 2.0), 0.0, "running, she smells nothing")


func test_what_is_done_no_longer_smells() -> void:
	var w := _world()
	var nose := _nose(w)
	var goals := func() -> int:
		var here := nose.around(w.dogs[0].position)
		return here.filter(func(s: Dictionary) -> bool: return s["of"] == Scents.Of.GOAL).size()
	check_eq(goals.call(), 2, "the two nearest jobs")
	for i in w.mission.done.size():
		w.mission.done[i] = 1
	check_eq(goals.call(), 0, "none left")
	nose.free()


func test_secrets_and_the_cat() -> void:
	var w := _world()
	var nose := _nose(w)
	var found := LlistaFiles.for_layout(
		"res://data/layouts/gracia_loop.json", _lay, DataReader.new()
	)
	nose.watch = LlistaWatch.new(found, w)
	var kinds: Array[int] = []
	for s in nose.around(w.dogs[0].position):
		var of: int = s["of"]
		kinds.append(of)
	check(Scents.Of.SECRET in kinds, "the Llista")
	check(Scents.Of.CAT in kinds, "Tofu")
	var tofu := Tofu.new()
	tofu.bind(_lay)
	check(nose.cat.distance_to(tofu.position) < 1.5, "where she sits")
	tofu.free()
	nose.free()


## Every errand a walk or a Llista asks for that has a place has a smell.
func test_every_named_place_in_every_walk_smells() -> void:
	for f in DirAccess.get_files_at("res://data/missions"):
		if not f.ends_with(".json"):
			continue
		var m := MissionFiles.load_mission("res://data/missions/" + f, DataReader.new())
		var mission: Mission = m[0]
		var lay: Layout = m[1]
		var w := SimWorld.new(1, 1, lay)
		var placeless := [
			MissionGoal.Kind.COMBO,
			MissionGoal.Kind.WHIRL,
			MissionGoal.Kind.NEAR_MISS,
			MissionGoal.Kind.BOSS
		]
		for g in mission.goals:
			if g.kind not in placeless:
				check(Scents.whereabouts(g, w).is_finite(), "%s: %s" % [f, g.id])


func test_the_ribbon_comes_and_goes() -> void:
	var w := _world()
	var nose := _nose(w)
	var at := PackedVector3Array([w.dogs[0].position])
	for d in w.dogs:
		d.sniffing = true
	for _k in 30:
		nose.draw(at, PackedByteArray([1]), 1.0 / 60.0)
	check(nose._airs.size() >= 2, "in the air")
	for d in w.dogs:
		d.sniffing = false
		d.velocity = Vector3(9.0, 0.0, 0.0)
	for _k in 90:
		nose.draw(at, PackedByteArray([1]), 1.0 / 60.0)
	check_eq(nose._airs.size(), 0, "gone")
	nose.free()


func test_a_dog_without_the_nose_gets_nothing() -> void:
	var w := _world()
	var view := CapsuleView.new()
	view.bind(w)
	w.dogs[0].sniffing = true
	view.set_breed("bichon")
	view.draw(1.0, 0.1)
	check_eq(view.scents._airs.size(), 0, "Lola just sniffs")
	view.set_breed("mutt")
	view.draw(1.0, 0.1)
	check(view.scents._airs.size() > 0, "Millie knows")
	view.free()


func test_holes_grow_and_the_oldest_goes() -> void:
	var h := DugHoles.new()
	h.dig(Vector3.ZERO, Vector3.FORWARD)
	h.dig(Vector3(0.1, 0.0, 0.0), Vector3.FORWARD)
	check_eq(h.count, 1, "the same hole")
	for k in DugHoles.MOST + 5:
		h.dig(Vector3(2.0 * k, 0.0, 9.0), Vector3.FORWARD)
	check_eq(h.count, DugHoles.MOST, "no more than that")
	h.free()
