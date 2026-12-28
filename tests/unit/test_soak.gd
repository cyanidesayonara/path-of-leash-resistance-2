extends TestCase
## The soak's checks (docs/specs/soak.md): each invariant catches a planted
## fault, a clean world passes, the tolerances let through what the spec says
## they let through, and the monkey is deterministic.

const STREET := "res://data/layouts/test_street.json"
const SIDEWALK_Y := 0.15


func test_a_clean_world_passes() -> void:
	var w := _world(2)
	var s := Soak.new(1, 2, 0.0)
	var none: Array[InputFrame] = [
		InputFrame.make(Vector2.ZERO, 0), InputFrame.make(Vector2.ZERO, 0)
	]
	for _t in 120:
		w.step(none)
		s.check_world(w)
	check_eq(s.breaches, [] as Array[String], "a second of standing still breaks nothing")


func test_a_nan_is_caught() -> void:
	var w := _world(1)
	var s := Soak.new(1, 1, 0.0)
	w.dogs[0].velocity.x = NAN
	s.check_world(w)
	check(_has(s, "finite"), "a NaN velocity is a breach")


func test_a_point_under_the_floor_for_two_ticks_is_caught() -> void:
	var w := _world(1)
	var s := Soak.new(1, 1, 0.0)
	var p := w.ropes[0].points[5]
	var under := Vector3(p.x, SIDEWALK_Y - 0.3, p.z)
	w.ropes[0].points[5] = under
	s.check_world(w)
	check(not _has(s, "rope above floor"), "one tick under the floor is the kerb lag")
	w.ropes[0].points[5] = p
	s.check_world(w)
	w.ropes[0].points[5] = under
	s.check_world(w)
	check(_has(s, "rope above floor"), "under again a tick later is a breach")


func test_a_point_under_the_floor_now_and_then_passes() -> void:
	var w := _world(1)
	var s := Soak.new(1, 1, 0.0)
	var p := w.ropes[0].points[5]
	var under := Vector3(p.x, SIDEWALK_Y - 0.3, p.z)
	for t in 12:
		w.ropes[0].points[5] = under if t % 3 == 0 else p
		s.check_world(w)
	check(not _has(s, "rope above floor"), "one tick in three is a kerb crossed now and then")


func test_a_point_inside_a_pole_is_caught() -> void:
	var w := _world(1)
	var s := Soak.new(1, 1, 0.0)
	var lamp := _solid(w, "lamp_s1")
	w.ropes[0].points[5] = Vector3(lamp.center.x, 0.8, lamp.center.z)
	s.check_world(w)
	check(_has(s, "rope outside solids"), "a point in the lamppost is a breach")


func test_a_body_inside_a_solid_is_caught() -> void:
	var w := _world(1)
	var s := Soak.new(1, 1, 0.0)
	var bollard := _solid(w, "bollard_1")
	w.humans[0].position = Vector3(bollard.center.x + 0.2, SIDEWALK_Y, bollard.center.z)
	s.check_world(w)
	check(_has(s, "bodies outside solids"), "a human in the bollard is a breach")


func test_an_overstretched_rope_is_caught_after_a_tenth_of_a_second() -> void:
	var w := _world(1)
	var s := Soak.new(1, 1, 0.0)
	var rope := w.ropes[0]
	rope.length = rope.rest * (RopeSim.STRETCH_CAP + Soak.STRETCH_TOL + 0.05)
	for _t in Soak.OVERSTRETCH_TICKS:
		s.check_world(w)
	check(not _has(s, "leash holds"), "a spike of 0.1 s is the step order")
	s.check_world(w)
	check(_has(s, "leash holds"), "the next tick over the cap is a breach")


func test_a_yank_is_measured_against_the_full_reel() -> void:
	var w := _world(1)
	var s := Soak.new(1, 1, 0.0)
	var rope := w.ropes[0]
	var tug := w.tugs[0]
	tug.state = TugSim.Conv.YANK
	tug.base_rest = RopeSim.REST
	rope.rest = RopeSim.REST * TugSim.YANK_SHORTEN
	rope.length = RopeSim.REST * RopeSim.STRETCH_CAP
	for _t in 60:
		s.check_world(w)
	check(not _has(s, "leash holds"), "the reel eased in by a yank is not a longer leash")
	rope.length = RopeSim.REST * (RopeSim.STRETCH_CAP + Soak.STRETCH_TOL + 0.05)
	for _t in 60:
		s.check_world(w)
	check(_has(s, "leash holds"), "past the full reel is still a breach")


func test_a_dog_off_screen_is_caught() -> void:
	var w := _world(1)
	var s := Soak.new(1, 1, 0.0)
	var rig := CameraRig.new()
	rig.snap_world(w)
	s.check_camera(w, rig, 0.1)
	check(not _has(s, "dog framed"), "the dog starts framed")
	w.dogs[0].position += Vector3(80.0, 0.0, 0.0)  # aside: up the street she would be in view
	for _t in 5:
		s.check_camera(w, rig, 0.1)
	check(not _has(s, "dog framed"), "0.5 s off screen is allowed")
	s.check_camera(w, rig, 0.1)
	check(_has(s, "dog framed"), "longer is a breach")


func test_a_stuck_whirl_is_caught() -> void:
	var w := _world(1)
	var s := Soak.new(1, 1, 0.0)
	w.whirls[0].state = WhirlSim.State.WHIRLING
	for _t in ceili(WhirlSim.WHIRL_TIMEOUT / SimClock.DT):
		s.check_world(w)
	check(not _has(s, "whirls end"), "a whirl may run to its timeout")
	for _t in 3:
		s.check_world(w)
	check(_has(s, "whirls end"), "past it is a breach")


func test_each_invariant_is_reported_once() -> void:
	var w := _world(1)
	var s := Soak.new(1, 1, 0.0)
	w.dogs[0].velocity.x = NAN
	for _t in 10:
		s.check_world(w)
	check_eq(s.breaches.size(), 1, "one line per invariant, not per tick")
	check(s.breaches[0].contains("seed 1") and s.breaches[0].contains("tick"), "with seed and tick")


func test_the_monkey_is_deterministic() -> void:
	var w := _world(2)
	var a := Soak.Monkey.new(7, 0)
	var b := Soak.Monkey.new(7, 0)
	var other := Soak.Monkey.new(7, 1)
	var same := true
	var differs := false
	for _t in 1200:
		var fa := a.next(w, 0)
		var fb := b.next(w, 0)
		var fo := other.next(w, 0)
		same = same and fa.to_bytes() == fb.to_bytes()
		differs = differs or fa.to_bytes() != fo.to_bytes()
	check(same, "same seed and player give the same inputs")
	check(differs, "another player gets another stream")


func _has(s: Soak, invariant: String) -> bool:
	for b in s.breaches:
		if b.begins_with(invariant + ":"):
			return true
	return false


func _solid(w: SimWorld, id: String) -> Solid:
	for s in w.solids:
		if s.id == id:
			return s
	return null


func _world(players: int) -> SimWorld:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(STREET, r)
	check_eq(r.errors, [] as Array[String], "layout loads")
	return SimWorld.new(1, players, lay)
