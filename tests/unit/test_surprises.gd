extends TestCase
## The street's surprises (view/surprises.gd, docs/specs/street-life.md): one at a
## time, every quarter of a minute or so, and each of them does its trick.

const GRACIA := "res://data/layouts/gracia_loop.json"
const DT := 1.0 / 60.0

var _lay := LayoutFiles.load_layout(GRACIA, DataReader.new())


func _dog(at: Vector3) -> DogSim:
	var d := SimWorld.new(1, 1, _lay).dogs[0]
	d.position = at
	return d


func _balcony(at: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, at)


func _ready_made(a: Surprise) -> void:
	a.grid = SolidGrid.new(_lay.solids)
	a.rng = RandomNumberGenerator.new()
	a.rng.seed = 3


func test_one_at_a_time_and_often() -> void:
	var s := Surprises.new()
	s.bind(_lay)
	var world := SimWorld.new(1, 1, _lay)
	var balconies: Array[Transform3D] = []
	for k in 8:
		balconies.append(_balcony(world.dogs[0].position + Vector3(k - 4.0, 4.0, 7.0)))
	var seen: Dictionary[Surprise, int] = {}
	var was: Surprise = null
	var last: Surprise = null
	for _k in roundi(300.0 / DT / 2.0):
		s.update(DT * 2.0, world.dogs, balconies)
		if s.now != null and s.now != was:
			check(s.now != last, "never the same twice running")
			seen[s.now] = seen.get(s.now, 0) + 1
			last = s.now
		var shown := 0
		for a in s.acts:
			shown += int(a.visible)
		if shown > 1:
			check(false, "%d at once" % shown)
			break
		was = s.now
	var count := 0
	for a: Surprise in seen:
		count += seen[a]
	check(count >= 8 and count <= 24, "%d in five minutes" % count)
	check(seen.size() >= 4, "%d kinds of them" % seen.size())
	s.free()


func test_a_new_round_never_begins_with_the_last_one() -> void:
	var s := Surprises.new()
	s.bind(_lay)
	for k in 200:
		s._last = s.acts[k % s.acts.size()]
		s._fill_bag()
		if s._bag[-1] == s._last:
			check(false, "%s twice running" % s._last.name)
			break
		check_eq(s._bag.size(), s.acts.size(), "all of them, once")
	s.free()


func test_no_swifts_in_autumn_and_nothing_in_the_rain() -> void:
	var s := Surprises.new()
	s.bind(_lay)
	var summer := s.acts.size()
	var autumn := LayoutFiles.load_layout(GRACIA, DataReader.new())
	autumn.season = "autumn"
	s.bind(autumn)
	check_eq(s.acts.size(), summer - 1, "they have gone to Africa")
	var none: Array[Transform3D] = []
	var dogs: Array[DogSim] = [_dog(Vector3(65.0, 0.15, 270.0))]
	for _k in 1200:
		s.update(DT * 2.0, dogs, none, true)
	check(s.now == null, "nothing in the rain")
	s.free()


func test_swifts_keep_to_the_street() -> void:
	var a := SurpriseSwifts.new()
	_ready_made(a)
	var dog := Vector3(66.0, 0.15, 225.0)
	check(a.start(dog, Vector3.FORWARD, Transform3D.IDENTITY), "there is room in Verdi")
	var hit := 0
	var spots := 0
	while a.step(DT, []):
		for i in SurpriseSwifts.COUNT:
			var at := MeshSpots.at(a.birds, i)
			if at.basis.get_scale().x < 0.1:
				continue
			spots += 1
			hit += int(a.clear(at.origin, 0.1).distance_to(at.origin) > 0.01)
	check(spots > 200, "they fly (%d)" % spots)
	check_eq(hit, 0, "and not through a house")
	a.free()


func test_a_ball_rolls_out_and_a_dog_kicks_it_on() -> void:
	var a := SurpriseBall.new()
	_ready_made(a)
	var dog := _dog(Vector3(65.0, 0.15, 285.0))
	check(a.start(dog.position, Vector3.FORWARD, Transform3D.IDENTITY), "room in the square")
	var low := INF
	for _k in roundi(4.0 / DT):
		a.step(DT, [dog])
		low = minf(low, a.at.y)
	check(low >= 0.15 + SurpriseBall.R - 0.01, "it stays on the ground (%.2f)" % low)
	var from := a.at
	dog.position = Vector3(a.at.x, 0.15, a.at.z + 0.3)
	dog.velocity = Vector3.FORWARD * 4.0
	a.step(DT, [dog])
	dog.position += Vector3.BACK * 3.0
	for _k in 60:
		a.step(DT, [dog])
	check_eq(a.kicks, 1, "kicked once")
	check(a.at.z < from.z - 2.5, "away from her (%.1f m)" % (from.z - a.at.z))
	a.free()


func test_bubbles_burst_on_a_nose_and_on_the_ground() -> void:
	var a := SurpriseBubbles.new()
	_ready_made(a)
	var out := _balcony(Vector3(65.0, 3.4, 270.0))
	var dog := _dog(Vector3(65.0, 0.15, 273.0))
	a.start(dog.position, Vector3.FORWARD, out)
	var t := 0.0
	while a.step(DT, [dog]) and t < 40.0:
		t += DT
	check(t > 4.0 and t < 25.0, "all gone after %.0f s" % t)
	check(a.burst > 0, "%d on her nose" % a.burst)
	a.free()


func test_a_sheet_makes_a_cape_for_the_dog() -> void:
	var a := SurpriseSheet.new()
	_ready_made(a)
	var dog := _dog(Vector3(65.0, 0.15, 272.0))
	a.start(dog.position, Vector3.FORWARD, _balcony(Vector3(65.0, 3.4, 270.0)))
	var worn := 0.0
	var t := 0.0
	while a.step(DT, [dog]) and t < 40.0:
		t += DT
		dog.position.x += DT * float(a.state == SurpriseSheet.Is.WORN)
		if a.state == SurpriseSheet.Is.WORN:
			worn += DT
			check(a.at.distance_to(dog.position) < 1.0, "it goes with her")
	check_near(worn, SurpriseSheet.WEARS, 0.2, "for a few steps")
	check(t < 25.0, "and lies there after, until it is gone (%.0f s)" % t)
	a.free()


func test_a_plane_lands() -> void:
	var a := SurprisePlane.new()
	_ready_made(a)
	a.start(Vector3.ZERO, Vector3.FORWARD, _balcony(Vector3(65.0, 6.6, 262.0)))
	var t := 0.0
	while a.step(DT, []) and t < 60.0:
		t += DT
	check(a.down >= SurprisePlane.LIES and t < 40.0, "after %.0f s" % t)
	check_near(a.at.y, 0.2, 0.2, "on the ground")
	a.free()
