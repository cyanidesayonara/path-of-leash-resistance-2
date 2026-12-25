extends TestCase
## The kite over Barceloneta's beach (docs/specs/kite.md): it dives by the
## clock, wraps up a human it comes down on, and the dog pins it or barks it
## up again.

const LAYOUT := "res://data/layouts/barceloneta.json"


func _world() -> SimWorld:
	return SimWorld.new(1, 1, LayoutFiles.load_layout(LAYOUT, DataReader.new()))


func _run_to(w: SimWorld, phase: KiteSim.Phase, dog_away := true) -> void:
	var none: Array[InputFrame] = [InputFrame.new()]
	for i in 4000:
		if w.kite.phase == phase:
			return
		if dog_away:
			w.dogs[0].position = Vector3(60.0, 0.15, 85.0)
			w.humans[0].position = Vector3(62.0, 0.15, 85.0)
		w.step(none)
	check(false, "the phase never came")


func test_it_dives_skids_and_climbs_again() -> void:
	var w := _world()
	check(w.kite != null, "a kite over the beach")
	check_near(w.kite.pos.distance_to(w.kite.home), 0.0, 0.001, "up in the sky")
	_run_to(w, KiteSim.Phase.SKID)
	check_near(w.kite.pos.y, w.kite.land.y, KiteSim.HOP, "down on the sand")
	check(w.kite.gap(w.kite.pos) <= 0.0, "on its own ground")
	_run_to(w, KiteSim.Phase.CLIMB)
	check(w.kite.pos.distance_to(w.kite.haul) < 0.3, "hauled in: %s" % w.kite.pos)
	_run_to(w, KiteSim.Phase.FLY)
	check_eq(w.kite.hits[0], 0, "nobody was near")


func test_a_human_under_it_is_wrapped_once() -> void:
	var w := _world()
	_run_to(w, KiteSim.Phase.DIVE)
	var none: Array[InputFrame] = [InputFrame.new()]
	for i in 700:
		if w.kite.phase == KiteSim.Phase.DIVE:
			w.humans[0].position = w.kite.land
			w.dogs[0].position = w.kite.land + Vector3(-3.0, 0.0, 0.0)
		w.step(none)
	check_eq(w.kite.hits[0], 1, "wrapped up, once")


func test_a_dog_pins_it() -> void:
	var w := _world()
	_run_to(w, KiteSim.Phase.SKID)
	w.dogs[0].position = w.kite.pos + Vector3(0.4, 0.0, 0.0)
	var none: Array[InputFrame] = [InputFrame.new()]
	w.step(none)
	check_eq(w.kite.caught, 1, "caught")
	check_eq(w.kite.phase, KiteSim.Phase.PINNED, "under her paws")
	check_eq(w.kite.by, 0, "by her")
	check(not w.kite.low(), "and it wraps nobody up now")


func test_a_bark_sends_it_up() -> void:
	var w := _world()
	_run_to(w, KiteSim.Phase.STALL)
	w.dogs[0].position = w.kite.land
	w.dogs[0].woofs += 1
	var none: Array[InputFrame] = [InputFrame.new()]
	w.step(none)
	check_eq(w.kite.phase, KiteSim.Phase.CLIMB, "away again")
	check_eq(w.kite.barked, 1, "counted")


func test_the_view_ties_two_lines_to_his_hands() -> void:
	var w := _world()
	var v := KiteView.new()
	v.bind(w)
	v.draw(0.5)
	check_eq(v._hands.size(), 2, "two hands")
	for h in v._hands:
		check(h.distance_to(w.kite.flyer) < 1.5, "by the flyer: %s" % h)
	check(v.sail.position.y > 8.0, "the sail is up there")
	v.free()
