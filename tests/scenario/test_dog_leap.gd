extends TestCase
## Duna's leap (docs/specs/dog-traits.md): over a bench at a sprint, the
## leash after her, and never over what she could not clear or land beyond.

const STREET := "res://data/layouts/test_street.json"
const PLAZA := "res://data/layouts/gracia_loop.json"
const SPRINT: int = InputFrame.Act.SPRINT
const PLANT: int = InputFrame.Act.PLANT


## What a dog did when sent at a thing.
class Went:
	var past := 0.0  # m beyond its middle
	var highest := 0.0
	var ground := 0.0
	var across := 0  # points of the leash resting on its top


func test_duna_clears_a_bench_and_millie_does_not() -> void:
	var duna := _send("podenco", "bench", SPRINT)
	check(duna.past > 0.7, "Duna lands beyond it (%.2f)" % duna.past)
	check(duna.highest > 0.85, "over its back (%.2f)" % duna.highest)
	check_near(duna.ground, 0.0, 1e-6, "and on the ground again")
	check(duna.across > 0, "her leash lies over the seat")
	check(_send("mutt", "bench", SPRINT).past < 0.0, "Millie is stopped by it")


func test_a_trot_does_not_leap() -> void:
	var duna := _send("podenco", "bench", 0)
	check(duna.past < 0.0 and duna.highest < 0.01, "she can still sniff a bench")


func test_a_bollard_is_a_jump_and_a_bin_is_not() -> void:
	check(_send("podenco", "bollard", SPRINT).past > 0.4, "over the bollard")
	var bin := _send("podenco", "bin", SPRINT)
	check(bin.past < 0.0 and bin.highest < 0.01, "a bin is a bin")


func test_she_knows_how_long_her_leash_is() -> void:
	check(_send("podenco", "bench", SPRINT, 4.6).highest < 0.01, "too far from the hand")


## Every prop low enough in all of Gràcia, from four sides: up means over,
## and down means on clear ground.
func test_every_low_thing_in_gracia() -> void:
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	var grid := SolidGrid.new(lay.solids)
	var leaps := 0
	for s in lay.solids:
		if not s.kind.is_solid() or s.kind.shape == KindRecord.Shape.GROUND:
			continue
		if not DogLeap.clears(s, s.bottom()):
			continue
		for side in 4:
			var way := Vector3(s.cos_yaw, 0.0, -s.sin_yaw).rotated(Vector3.UP, side * PI / 2.0)
			var deep := s.half.x if side % 2 == 0 else s.half.z
			if s.kind.shape == KindRecord.Shape.POLE:
				deep = s.radius()
			var d := DogSim.new()
			DogKind.apply(d, "podenco")
			d.position = s.center - way * (deep + 0.8)
			d.position.y = Collide.floor_near(
				grid, Vector3(d.position.x, s.bottom(), d.position.z), 0.0
			)
			if DogLeap.what(grid, d.position, d.radius) != DogLeap.CLEAR:
				continue
			var intent := InputFrame.make(Vector2(way.x, way.z), SPRINT)
			DogLeap.try(d, intent, grid, d.position, 9.0)
			if d.air_left <= 0.0:
				continue
			leaps += 1
			var want := d.position + d.velocity * d.air_time
			while d.air_left > 0.0:
				d.step(intent, SimClock.DT)
				d.collide(grid)
			var off := Vector2(d.position.x - want.x, d.position.z - want.z).length()
			check(off < 0.1, "%s at %s: %.2f m off her landing" % [s.kind.id, s.center, off])
			check_near(d.position.y, d.air_floor, 1e-6, "with her feet down")
	check(leaps > 50, "%d leaps" % leaps)


func test_no_leap_with_her_mouth_or_her_feet_busy() -> void:
	for bits: int in [SPRINT | PLANT, SPRINT | InputFrame.Act.SNIFF]:
		check(_send("podenco", "bench", bits).highest < 0.01, "buttons %d" % bits)


## Runs her at the middle of the first `thing` on the street for a third of
## a second longer than it takes, her human `back` meters behind it.
func _send(kind: String, thing: String, bits: int, back := 1.6) -> Went:
	var w := SimWorld.new(1, 1, LayoutFiles.load_layout(STREET, DataReader.new()))
	w.set_dog(0, kind)
	var s: Solid = null
	for o in w.solids:
		if o.kind.id == thing:
			s = o
			break
	var way := Vector3(s.sin_yaw, 0.0, s.cos_yaw)
	var deep := s.radius() if s.kind.shape == KindRecord.Shape.POLE else s.half.z
	w.humans[0].start(s.center - way * (deep + back), [])
	w.dogs[0].position = s.center - way * (deep + 1.2)
	for p: Vector3 in [w.humans[0].position, w.dogs[0].position]:
		check(DogLeap.what(w.solid_grid, p, 0.0) == DogLeap.CLEAR, "%s: a clear start" % thing)
	w.humans[0].position.y = s.bottom()
	w.dogs[0].position.y = s.bottom()
	w.reset_leash(0)
	var out := Went.new()
	for t in SimClock.HZ:
		var going := t < 50 or bits & SPRINT == 0
		var move := Vector2(way.x, way.z) if going else Vector2.ZERO
		w.step([InputFrame.make(move, bits)])
		out.highest = maxf(out.highest, w.dogs[0].position.y - w.dogs[0].footing().y)
	out.past = (w.dogs[0].position - s.center).dot(way)
	out.ground = w.dogs[0].position.y - w.dogs[0].footing().y
	for p in w.ropes[0].points:
		if Collide.gap(s, p) <= 0.01 and p.y >= s.top() - 0.02:
			out.across += 1
	return out
