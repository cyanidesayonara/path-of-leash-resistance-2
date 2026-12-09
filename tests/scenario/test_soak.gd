extends TestCase
## The short soak (docs/specs/soak.md, Sizes): seeded random play on the test
## street with every invariant checked every tick. A failure names the seed
## and the tick; `bash tools/soak.sh` saves the replay of a breach.

const TIER := "full"  # run_tests.sh --fast skips this file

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
## Since the whirl untangle (a leash on the pavement under the human's
## shoes) the seed no longer whirls there; the scripted whirl below keeps
## the case.
func test_seed_38_runs_clean() -> void:
	var s := Soak.new(38, 2, 3010.0 / SimClock.HZ)
	s.run(_layout(), "test_street")
	check_eq(s.breaches, [] as Array[String], "seed 38, two pairs")


## The same case scripted: a lap and a half round bollard_1 with the human
## past bollard_2, then a pull east whirls the human with the leash on both
## bollards; the soak's checks hold every tick.
func test_the_two_bollard_whirl_holds_the_leash() -> void:
	# Human spots where the whirl's orbit carries the leash onto bollard_2 as
	# well (PR 15: with the hand following the leash, nearer spots no longer do).
	for spot: Vector2 in [Vector2(21.5, 4.4), Vector2(22.0, 4.4)]:
		var hx := spot.x
		var w := SimWorld.new(1, 1, _layout())
		var b1: Solid = null
		for solid in w.solids:
			if solid.id == "bollard_1":
				b1 = solid
		var c := Vector3(b1.center.x, 0.15, b1.center.z)
		var h := w.humans[0]
		h.start(Vector3(hx, 0.15, spot.y), [] as Array[Vector3])
		var dog := w.dogs[0]
		dog.position = c + Vector3(0.0, 0.0, 0.9)
		w.ropes[0].reset(dog.collar(), h.hand())
		var soak := Soak.new(1, 1, 0.0)
		var swept := 0.0
		var last := atan2(dog.position.z - c.z, dog.position.x - c.x)
		var lapping := true
		var most := 0
		for _t in roundi(8.0 * SimClock.HZ):
			var to := dog.position - c
			var flat := Vector2(to.x, to.z)
			var move := Vector2(1.0, 0.0)
			lapping = lapping and absf(swept) < TAU * 1.5
			if lapping:
				move = (
					(
						Vector2(-to.z, to.x).normalized()
						+ flat.normalized() * (0.9 - flat.length()) * 2.0
					)
					. limit_length(1.0)
				)
			w.step([InputFrame.make(move)])
			soak.check_world(w)
			var now := atan2(dog.position.z - c.z, dog.position.x - c.x)
			swept += wrapf(now - last, -PI, PI)
			last = now
			if w.whirls[0].state == WhirlSim.State.WHIRLING:
				most = maxi(most, w.ropes[0].contacts)
		check(
			most >= 2, "human at x %.1f: whirled with the leash on both bollards (%d)" % [hx, most]
		)
		check_eq(soak.breaches, [] as Array[String], "human at x %.1f: the soak's checks hold" % hx)


func _layout() -> Layout:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(STREET, r)
	check_eq(r.errors, [] as Array[String], "layout loads")
	return lay
