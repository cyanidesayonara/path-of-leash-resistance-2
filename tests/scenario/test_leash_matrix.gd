extends TestCase
## The leash's promises (docs/specs/leash.md), held across every scripted
## scenario in LeashScenario: the leash never ties up the human holding it,
## never drags the dog back except in a yank, and the whirl stays a move the
## dog makes, not one made to her. tools/leash_lab.sh prints the same numbers.

## Seconds a run may show the leash round its own human's body: one tick or
## so while the hand catches up with a dog cutting behind.
const OWN_WRAP_TIME := 0.1
## Meters a run may pull the dog backwards against her input outside a yank.
const PULL_BACK := 0.15
## Turns round anyone else's body: under one, so it always slides off.
const OTHER_WRAP := 1.0
## Seconds after a fling until the human is clear of leash and coil.
const UNTANGLE := 0.5

var _runs: Dictionary[String, Dictionary] = {}


func test_the_leash_never_ties_up_its_own_human() -> void:
	for label in _all():
		var r := _runs[label]
		var held: float = r["own_wrap_time"]
		check(held <= OWN_WRAP_TIME, "%s: %.2f s wound round its own human" % [label, held])


func test_the_leash_pulls_the_dog_back_only_in_a_yank() -> void:
	for label in _all():
		var back: float = _runs[label]["dog_pulled_back"]
		check(back <= PULL_BACK, "%s: dog pulled back %.2f m outside a yank" % [label, back])


func test_a_leash_never_coils_round_someone_else() -> void:
	for label in _all():
		var most: float = _runs[label]["other_wrap_max"]
		check(most < OTHER_WRAP, "%s: %.2f turns round another body" % [label, most])


func test_a_dog_at_heel_costs_nothing() -> void:
	var r := _run("heel")
	var held: float = r["dog_held"]
	var lost: float = r["reach_lost_max"]
	check(held < 0.05, "heel: dog held back %.2f m" % held)
	check(lost <= 0.0, "heel: %.2f m of leash lost to wraps" % lost)


func test_whirls_happen_when_asked_and_only_then() -> void:
	var want := {
		"lamp_pass": 0,
		"snub_lamp": 0,
		"bollard_weave": 0,
		"circle_human": 0,
		"whirl_ccw": 1,
		"whirl_cw": 1,
		"whirl_then_play": 1,
		"whirl_twice": 2,
	}
	for scenario_name: String in want:
		var got: int = _run(scenario_name)["whirls"]
		check_eq(got, want[scenario_name], "%s: whirls" % scenario_name)
	for scenario_name: String in ["whirl_ccw", "whirl_cw", "whirl_then_play", "whirl_twice"]:
		var r := _run(scenario_name)
		var wait: float = r["untangle_worst"]
		check(wait <= UNTANGLE, "%s: %.2f s to come clear after a fling" % [scenario_name, wait])


func test_a_snub_round_a_post_holds_the_human_without_moving_the_dog() -> void:
	var r := _run("snub_lamp")
	var moved: float = r["dog_dragged"]
	check(moved < 0.1, "snub: planted dog moved %.2f m" % moved)


func _all() -> Array[String]:
	var out: Array[String] = []
	for scenario_name in LeashScenario.ALL:
		_run(scenario_name)
	for label: String in _runs:
		out.append(label)
	return out


## Runs a scenario once per test file and keeps every pair's numbers, the
## first pair under the scenario's name and the rest as name/i.
func _run(scenario_name: String) -> Dictionary:
	if _runs.has(scenario_name):
		return _runs[scenario_name]
	var s := LeashScenario.new(scenario_name)
	s.run()
	for p in s.probes:
		var label := scenario_name if p.pair == 0 else "%s/%d" % [scenario_name, p.pair]
		_runs[label] = p.summary()
	return _runs[scenario_name]
