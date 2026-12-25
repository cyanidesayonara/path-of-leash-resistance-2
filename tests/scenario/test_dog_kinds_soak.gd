extends TestCase
## Dogs that are not Millie in body (docs/specs/dog-traits.md), played wild.

const TIER := "full"
const PLAZA := "res://data/layouts/placa_del_sol.json"
const STREET := "res://data/layouts/test_street.json"


## Two dogs that differ, wild input: nobody goes past the cap for good and
## every number stays finite.
func test_a_wild_minute_for_two_holds_together() -> void:
	_wild_minute("galgo", "chihuahua")


func test_another_with_a_leaper_and_a_herder() -> void:
	_wild_minute("podenco", "gos")


func test_another_with_a_digger() -> void:
	_wild_minute("ratonero", "mutt")


func test_another_with_a_barker_and_a_darling() -> void:
	_wild_minute("corgi", "bichon", PLAZA)


func _wild_minute(first: String, second: String, where := STREET) -> void:
	var lay := LayoutFiles.load_layout(where, DataReader.new())
	var w := SimWorld.new(4, 2, lay)
	w.set_dog(0, first)
	w.set_dog(1, second)
	var r := SimRng.for_system(8, "test-input")
	var soak := Soak.new(4, 2, 0.0)
	var inputs: Array[InputFrame] = []
	for t in 60 * SimClock.HZ:
		if t % 40 == 0:
			inputs = []
			for _p in 2:
				var m := Vector2(r.range_float(-1, 1), r.range_float(-1, 1))
				inputs.append(InputFrame.make(m, r.range_int(0, 3) | (8 * r.range_int(0, 3))))
		w.step(inputs)
		soak.ticks += 1
		soak.check_world(w)
	check(soak.breaches.is_empty(), "no invariant breaks: %s" % str(soak.breaches.slice(0, 3)))
