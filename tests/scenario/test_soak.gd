extends TestCase
## The short soak (docs/specs/soak.md, Sizes): seeded random play on the test
## street with every invariant checked every tick. A failure names the seed
## and the tick; `bash tools/soak.sh` saves the replay of a breach.

const STREET := "res://data/layouts/test_street.json"
const SECONDS := 15.0
## [seed, pairs]
const RUNS: Array[Vector2i] = [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 2)]


func test_short_soak_breaks_nothing_and_covers_the_mechanics() -> void:
	var lay := _layout()
	var total: Dictionary[String, int] = {}
	for k in Soak.COVERAGE:
		total[k] = 0
	for run in RUNS:
		var s := Soak.new(run.x, run.y, SECONDS)
		s.run(lay, "test_street")
		check_eq(s.breaches, [] as Array[String], "seed %d, %d pair(s)" % [run.x, run.y])
		for k in Soak.COVERAGE:
			total[k] += s.coverage[k]
	for k in Soak.COVERAGE:
		check(total[k] > 0, "the short soak saw a %s (%s)" % [k, total])


func test_a_soak_is_its_replay() -> void:
	var lay := _layout()
	var a := Soak.new(9, 2, 2.0)
	a.run(lay, "test_street")
	var b := Soak.new(9, 2, 2.0)
	b.run(lay, "test_street")
	check_eq(a.final_hash, b.final_hash, "the same seed plays the same run")
	var w := SimWorld.new(9, 2, lay)
	for t in a.replay.tick_count():
		w.step(a.replay.inputs_at(t))
	check_eq(w.state_hash(), a.final_hash, "and its replay plays it back")


## The first long soak's last open finding: pair 1 starts between bollard_1
## and bollard_2, a whirl winds the rope round both, and the leash stayed past
## its cap (seed 38, two pairs, tick 2998). Played to just past that tick.
func test_the_two_bollard_whirl_holds_the_leash() -> void:
	var s := Soak.new(38, 2, 3010.0 / SimClock.HZ)
	s.run(_layout(), "test_street")
	check_eq(s.breaches, [] as Array[String], "seed 38, two pairs")
	check(s.coverage["whirl"] > 0, "it whirled")


func _layout() -> Layout:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(STREET, r)
	check_eq(r.errors, [] as Array[String], "layout loads")
	return lay
