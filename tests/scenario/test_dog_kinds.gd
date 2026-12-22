extends TestCase
## Dogs that are not Millie in body (docs/specs/dog-traits.md): Mochi, whom
## nothing on a leash moves while he is planted, and the replay of a walk
## whose dog changed.

const STREET := "res://data/layouts/test_street.json"
const PLAZA := "res://data/layouts/gracia_loop.json"
const PLANT: int = InputFrame.Act.PLANT


## What a yank did to a planted dog and her human.
class Held:
	var yanked := false
	var dog_moved := 0.0
	var human_moved := 0.0
	var stumbled := false
	var phone_broken := false
	var said_bonk := false
	var worst_stretch := 0.0


func test_every_kind_is_a_dog_that_says_so() -> void:
	for id: String in DogKind.KINDS:
		check(DogBreeds.ORDER.has(id), "%s is one of the nine" % id)
	for id in DogBreeds.ORDER:
		var says: String = DogBreeds.breed(id).get("does", "")
		check_eq(says != "", DogKind.differs(id), "%s says what he does, if he does" % id)


func test_a_plain_dog_hashes_as_she_always_did() -> void:
	var a := _world()
	var b := _world()
	b.set_dog(0, "gos")
	check_eq(b.state_hash(), a.state_hash(), "Bruna walks as Millie")
	b.set_dog(0, "bulldog")
	check(b.state_hash() != a.state_hash(), "Mochi does not")
	b.set_dog(0, "mutt")
	check_eq(b.state_hash(), a.state_hash(), "and gives it back")


func test_mochi_trots_slower() -> void:
	var w := _world()
	w.set_dog(0, "bulldog")
	var d := w.dogs[0]
	for _t in SimClock.HZ:
		d.step(InputFrame.make(Vector2(1.0, 0.0)), SimClock.DT)
	check_near(d.velocity.length(), DogSim.SPEED * 0.9, 1e-3, "nine tenths of Millie's")


func test_a_yank_brings_the_human_to_mochi() -> void:
	var millie := _held_yank("mutt")
	var mochi := _held_yank("bulldog")
	check(millie.yanked and mochi.yanked, "both are yanked")
	check(millie.dog_moved > 0.3, "Millie skids %.2f m" % millie.dog_moved)
	check(mochi.dog_moved < 1e-6, "Mochi, %.3f" % mochi.dog_moved)
	check(
		mochi.human_moved > millie.human_moved + 0.3,
		"the human comes instead (%.2f, %.2f)" % [mochi.human_moved, millie.human_moved]
	)
	check(mochi.stumbled, "over their own feet")
	check(not millie.stumbled, "which Millie cannot do to them")
	check(not mochi.phone_broken, "the phone survives")
	check(mochi.worst_stretch < 1.02, "the cap holds (%.3f)" % mochi.worst_stretch)


func test_tito_goes_under_a_bench_and_millie_round_it() -> void:
	var ends: Array[float] = []
	for kind: String in ["mutt", "chihuahua"]:
		var w := _world()
		w.set_dog(0, kind)
		var bench := _solid(w, "bench")
		var across := Vector3(bench.sin_yaw, 0.0, bench.cos_yaw)
		var d := w.dogs[0]
		d.position = bench.center - across * 1.5
		d.position.y = bench.bottom()
		for _t in SimClock.HZ:
			d.step(InputFrame.make(Vector2(across.x, across.z)), SimClock.DT)
			d.collide(w.solid_grid)
		ends.append((d.position - bench.center).dot(across))
	check(ends[0] < 0.0, "Millie is stopped by it (%.2f)" % ends[0])
	check(ends[1] > 1.0, "Tito comes out the far side (%.2f)" % ends[1])


func test_titos_leash_follows_him_under() -> void:
	var touched: Array[bool] = []
	for kind: String in ["mutt", "chihuahua"]:
		var w := _world()
		w.set_dog(0, kind)
		var bench := _solid(w, "bench")
		var across := Vector3(bench.sin_yaw, 0.0, bench.cos_yaw)
		w.dogs[0].position = bench.center + across
		w.humans[0].start(bench.center - across, [])
		w.humans[0].position.y = bench.bottom()
		w.dogs[0].position.y = bench.bottom()
		w.reset_leash(0)
		for _t in 30:
			w.step([InputFrame.make(Vector2.ZERO, PLANT)])
		touched.append(w.ropes[0].contacts > 0)
	check(touched[0], "Millie's lies against the bench")
	check(not touched[1], "Tito's runs beneath it")


## What the film showed before it was a check: a leash through the seat.
func test_titos_leash_is_drawn_below_the_seat() -> void:
	var w := _world()
	w.set_dog(0, "chihuahua")
	var bench := _solid(w, "bench")
	var across := Vector3(bench.sin_yaw, 0.0, bench.cos_yaw)
	w.humans[0].start(bench.center - across * 2.0, [])
	w.humans[0].position.y = bench.bottom()
	var view := RopeView.new()
	view.bind(w)
	for far: float in [0.6, 1.0, 1.6, 2.2]:
		w.dogs[0].position = bench.center + across * far
		w.dogs[0].position.y = bench.bottom()
		w.reset_leash(0)
		for _t in 30:
			view.before_step()
			w.step([InputFrame.make(Vector2.ZERO, PLANT)])
		view.draw(1.0)
		var top := -INF
		for p in view.center_line():
			if Collide.gap(bench, p) <= 0.0:
				top = maxf(top, p.y)
		var seat := bench.bottom() + bench.kind.under
		check(top > -INF and top < seat, "%.1f m past it: %.2f under %.2f" % [far, top, seat])
	view.free()


func test_tito_is_easily_reeled_in() -> void:
	var millie := _held_yank("mutt")
	var tito := _held_yank("chihuahua")
	check(tito.yanked, "he is yanked")
	check(
		tito.dog_moved > millie.dog_moved * 1.2,
		"farther than Millie (%.2f, %.2f)" % [tito.dog_moved, millie.dog_moved]
	)


## At 0.45 of Millie's pull he could not close a lap of a pole, and the bots
## failed every walk that asks for one.
func test_a_running_tito_pulls_as_hard_as_millie() -> void:
	var w := _world()
	w.set_dog(0, "chihuahua")
	w.step([InputFrame.make(Vector2.RIGHT)])
	check_eq(w.tugs[0].dog_mass, TugSim.DOG_MASS * TugSim.DOG_PULL_MULT, "running")
	w.step([InputFrame.make(Vector2.ZERO)])
	check(w.tugs[0].dog_mass < TugSim.DOG_MASS * 0.5, "standing, he is light")


func test_pipa_gathers_a_gallop_and_skids_out_of_it() -> void:
	var fast: Array[float] = []
	var slid: Array[float] = []
	for kind: String in ["mutt", "galgo"]:
		var d := DogSim.new()
		DogKind.apply(d, kind)
		for _t in 2 * SimClock.HZ:
			d.step(InputFrame.make(Vector2.RIGHT, InputFrame.Act.SPRINT), SimClock.DT)
		fast.append(d.velocity.length())
		var at := d.position
		for _t in 2 * SimClock.HZ:
			d.step(InputFrame.make(Vector2.ZERO, PLANT), SimClock.DT)
		slid.append(d.position.distance_to(at))
		check_eq(d.velocity, Vector3.ZERO, "%s stops" % kind)
	check(fast[1] > fast[0] * 1.3, "Pipa is faster flat out (%.1f, %.1f)" % [fast[1], fast[0]])
	check(slid[0] < 1e-6, "Millie stops where she plants")
	check(slid[1] > 3.0, "Pipa slides (%.1f m)" % slid[1])


func test_pipa_trots_as_millie_does() -> void:
	var d := DogSim.new()
	DogKind.apply(d, "galgo")
	for _t in SimClock.HZ:
		d.step(InputFrame.make(Vector2.RIGHT), SimClock.DT)
	check_near(d.velocity.length(), DogSim.SPEED, 1e-3, "it takes a sprint")


## From well behind the human, past them, to the end of the leash.
func test_a_run_up_brings_the_human_along() -> void:
	var millie := _run_up("mutt", 4.0)
	var pipa := _run_up("galgo", 4.0)
	check(not millie.stumbled, "Millie only pulls")
	check(pipa.stumbled, "Pipa hauls them")
	check(not pipa.phone_broken, "the phone survives")
	check(not pipa.said_bonk, "and nobody says it was a bonk")
	check(
		pipa.human_moved > millie.human_moved * 1.3,
		"farther than Millie does (%.1f, %.1f)" % [pipa.human_moved, millie.human_moved]
	)
	check(not _run_up("galgo", 1.0).stumbled, "from beside them there is no run-up")


func test_unplanted_he_is_pulled_like_anyone() -> void:
	var w := _world()
	w.set_dog(0, "bulldog")
	var from := w.dogs[0].position
	for _t in 14 * SimClock.HZ:
		w.step([InputFrame.make(Vector2.ZERO)])
	var went := w.dogs[0].position.distance_to(from)
	check(went > 0.5, "the walk takes him along (%.2f m)" % went)


func test_a_walk_with_a_change_of_dog_replays() -> void:
	var w := _world()
	var rec := Replay.new()
	rec.world_seed = 1
	rec.layout_id = "test_street"
	for t in 10 * SimClock.HZ:
		if t == 0 or t == 300:
			var kind := "bulldog" if t == 0 else "mutt"
			w.set_dog(0, kind)
			rec.record_dog(t, 0, kind)
		var inputs: Array[InputFrame] = [InputFrame.make(Vector2.from_angle(t * 0.004))]
		rec.record(inputs)
		w.step(inputs)
		rec.maybe_checkpoint(w)
	var back := Replay.from_bytes(rec.to_bytes())
	check_eq(back.dogs, rec.dogs, "both changes kept")
	var again := _world()
	check_eq(back.verify(again), -1, "every checkpoint matches")
	check_eq(again.state_hash(), w.state_hash(), "to the same end")
	back.dogs.clear()
	check(back.verify(_world()) != -1, "without the changes it does not")
	check_eq(rec.cut(200).dogs.size(), 1, "a cut keeps the changes inside it")


## Mochi and Tito, wild input: nobody goes past the cap for good and every
## number stays finite.
func test_a_wild_minute_for_two_holds_together() -> void:
	var lay := LayoutFiles.load_layout(STREET, DataReader.new())
	var w := SimWorld.new(4, 2, lay)
	w.set_dog(0, "galgo")
	w.set_dog(1, "chihuahua")
	var r := SimRng.for_system(8, "test-input")
	var soak := Soak.new(4, 2, 0.0)
	var inputs: Array[InputFrame] = []
	for t in 60 * SimClock.HZ:
		if t % 40 == 0:
			inputs = []
			for _p in 2:
				var m := Vector2(r.range_float(-1, 1), r.range_float(-1, 1))
				inputs.append(InputFrame.make(m, r.range_int(0, 3)))
		w.step(inputs)
		soak.ticks += 1
		soak.check_world(w)
	check(soak.breaches.is_empty(), "no invariant breaks: %s" % str(soak.breaches.slice(0, 3)))


## Plants from the start until the yank is over.
func _held_yank(kind: String) -> Held:
	var w := _world()
	w.set_dog(0, kind)
	var dog := w.dogs[0]
	var human := w.humans[0]
	var at_yank := Vector3.ZERO
	var human_at := Vector3.ZERO
	var out := Held.new()
	for _t in 16 * SimClock.HZ:
		w.step([InputFrame.make(Vector2.ZERO, PLANT)])
		var st := w.tugs[0].state
		if st == TugSim.Conv.YANK and not out.yanked:
			out.yanked = true
			at_yank = dog.position
			human_at = human.position
		if st == TugSim.Conv.GRACE:
			out.dog_moved = dog.position.distance_to(at_yank)
			out.human_moved = human.position.distance_to(human_at)
			break
	for _t in SimClock.HZ:
		out.stumbled = (out.stumbled or w.autopilots[0].state == HumanAutopilot.State.STUMBLE)
		w.step([InputFrame.make(Vector2.ZERO, PLANT)])
	var worst := w.ropes[0].length / (w.ropes[0].rest * w.ropes[0].stretch_cap)
	out.worst_stretch = worst
	out.phone_broken = w.autopilots[0].phone_broken
	return out


func _run_up(kind: String, back: float) -> Held:
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	var w := SimWorld.new(1, 1, lay)
	w.set_dog(0, kind)
	var h := w.humans[0]
	h.start(Vector3(62.0, 0.15, 279.0), [])
	w.dogs[0].position = h.position + Vector3(-back, 0.0, 0.7)
	w.reset_leash(0)
	var out := Held.new()
	var said: Dictionary[String, bool] = {}
	for _t in 2 * SimClock.HZ:
		w.step([InputFrame.make(Vector2.RIGHT, InputFrame.Act.SPRINT)])
		said[CapsuleView.callout_of(w.autopilots[0])] = true
		out.stumbled = out.stumbled or w.autopilots[0].state == HumanAutopilot.State.STUMBLE
	out.human_moved = h.position.x - 62.0
	out.said_bonk = said.has("Bonk!")
	out.phone_broken = w.autopilots[0].phone_broken
	return out


func _solid(w: SimWorld, kind: String) -> Solid:
	for s in w.solids:
		if s.kind.id == kind:
			return s
	return null


func _world() -> SimWorld:
	return SimWorld.new(1, 1, LayoutFiles.load_layout(STREET, DataReader.new()))
