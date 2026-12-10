extends TestCase
## The short soak on the grey-box Placa del Sol: seeded random play among
## the terrace, the bollards and the stair rails with every invariant
## checked every tick (docs/specs/soak.md). The long soak plays it too.

const TIER := "full"  # run_tests.sh --fast skips this file

const PLAZA := "res://data/layouts/placa_del_sol.json"
const SECONDS := 15.0
## [seed, pairs]
const RUNS: Array[Vector2i] = [Vector2i(1, 1), Vector2i(2, 2)]


func test_short_soak_on_the_plaza_breaks_nothing() -> void:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(PLAZA, r)
	check_eq(r.errors, [] as Array[String], "the plaza loads")
	for run in RUNS:
		var s := Soak.new(run.x, run.y, SECONDS)
		s.run(lay, "placa_del_sol")
		check_eq(s.breaches, [] as Array[String], "seed %d, %d pair(s)" % [run.x, run.y])
