extends TestCase
## Dogs that are not Millie in body (docs/specs/dog-traits.md): Mochi, whom
## nothing on a leash moves while he is planted, and the replay of a walk
## whose dog changed.

const STREET := "res://data/layouts/test_street.json"
const PLANT: int = InputFrame.Act.PLANT


## What a yank did to a planted dog and her human.
class Held:
	var yanked := false
	var dog_moved := 0.0
	var human_moved := 0.0
	var stumbled := false
	var phone_broken := false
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


## Two dogs, one bulldog, wild input: he holds, nobody goes past the cap for
## good and every number stays finite.
func test_a_wild_minute_for_two_holds_together() -> void:
	var lay := LayoutFiles.load_layout(STREET, DataReader.new())
	var w := SimWorld.new(4, 2, lay)
	w.set_dog(0, "bulldog")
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


func _world() -> SimWorld:
	return SimWorld.new(1, 1, LayoutFiles.load_layout(STREET, DataReader.new()))
