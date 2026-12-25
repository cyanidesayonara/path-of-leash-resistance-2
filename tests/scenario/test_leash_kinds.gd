extends TestCase
## Leash kinds (docs/specs/leash-types.md): standard is the rope as it was,
## a chain gives nothing, a bungee gives a lot and stays finite.

const TIER := "full"  # a few seconds: the fast tier stays under 30 s

const STREET := "res://data/layouts/test_street.json"
const PULL_S := 2.0
const WILD_S := 10.0


func test_a_standard_leash_hashes_as_the_rope_always_did() -> void:
	var plain := _world("")
	var standard := _world(LeashKind.STANDARD)
	var pull := InputFrame.make(Vector2(0.0, -1.0))
	for _t in roundi(PULL_S * SimClock.HZ):
		plain.step([pull])
		standard.step([pull])
	check_eq(standard.state_hash(), plain.state_hash(), "the same walk")


func test_an_unknown_leash_is_standard() -> void:
	var w := _world("spaghetti")
	check_eq(w.leash, LeashKind.STANDARD, "named standard")
	check_eq(w.ropes[0].rest, RopeSim.REST, "with the standard reel")


func test_each_kind_sets_its_numbers_on_every_pair() -> void:
	for kind in LeashKind.ids():
		var w := _world(kind, 2)
		var d: Dictionary = LeashKind.KINDS[kind]
		for i in 2:
			check_eq(w.ropes[i].rest, d["rest"], "%s pair %d reel" % [kind, i])
			check_eq(w.ropes[i].stretch_cap, d["stretch_cap"], "%s pair %d cap" % [kind, i])
			check_eq(w.tugs[i].base_rest, d["rest"], "%s pair %d tug's reel" % [kind, i])


func test_a_chain_holds_her_close_and_a_bungee_lets_her_run() -> void:
	var reach: Dictionary[String, float] = {}
	var most_stretch: Dictionary[String, float] = {}
	for kind in LeashKind.ids():
		var w := _world(kind)
		var pull := InputFrame.make(Vector2(0.0, -1.0))
		var far := 0.0
		var most := 0.0
		for _t in roundi(PULL_S * SimClock.HZ):
			w.step([pull])
			far = maxf(far, w.dogs[0].collar().distance_to(w.humans[0].hand()))
			most = maxf(most, w.ropes[0].length / w.ropes[0].rest)
		reach[kind] = far
		most_stretch[kind] = most
	var line := (
		"reach chain %.2f, standard %.2f, bungee %.2f m"
		% [reach["chain"], reach["standard"], reach["bungee"]]
	)
	check(reach["chain"] < reach["standard"] - 0.5, line)
	check(reach["bungee"] > reach["standard"] + 0.5, line)
	check(most_stretch["chain"] < 1.1, "the chain stretched %.3f" % most_stretch["chain"])
	check(most_stretch["bungee"] > 1.25, "the bungee stretched %.3f" % most_stretch["bungee"])


func test_a_reclip_keeps_the_kind() -> void:
	var w := _world("chain")
	w.reset_leash(0)
	check_eq(w.ropes[0].rest, 4.0, "the chain's reel after a re-clip")
	check_eq(w.tugs[0].base_rest, 4.0, "and the tug's")


func test_every_kind_survives_wild_input_with_two_pairs() -> void:
	for kind in LeashKind.ids():
		var w := _world(kind, 2)
		var rng := SimRng.for_system(11, "leash-kinds")
		var cap: float = LeashKind.KINDS[kind]["stretch_cap"]
		var ok := true
		var worst := 0.0
		for t in roundi(WILD_S * SimClock.HZ):
			var inputs: Array[InputFrame] = []
			for i in 2:
				var a := rng.next_float() * TAU
				var bits := (InputFrame.Act.PLANT as int) if rng.next_float() < 0.2 else 0
				inputs.append(InputFrame.make(Vector2(cos(a), sin(a)), bits))
			w.step(inputs)
			for r in w.ropes:
				worst = maxf(worst, r.length / r.rest)
				for p in r.points:
					ok = ok and is_finite(p.x) and is_finite(p.y) and is_finite(p.z)
		check(ok, "%s: every point finite" % kind)
		check(worst < cap + 0.35, "%s: stretch at most %.3f (cap %.2f)" % [kind, worst, cap])


func _world(kind: String, players := 1) -> SimWorld:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(STREET, r)
	check_eq(r.errors, [] as Array[String], "layout loads")
	var w := SimWorld.new(1, players, lay)
	for ap in w.autopilots:
		ap.enabled = false
	if kind != "":
		w.use_leash(kind)
	return w
