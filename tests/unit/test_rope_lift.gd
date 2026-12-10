extends TestCase
## RopeLift (backlog 19b): a determined pull held while the leash is caught
## round a low snag box lifts it over low snag boxes, and nothing else does.

const PLAZA := "res://data/layouts/placa_del_sol.json"
const STEPS := 1.0 / SimClock.DT
## Points laid on the arc round the obstacle, all touching it.
const ARC_FROM := 6
const ARC_TO := 17
const HALF_TURN := TAU / 2.0

var _rope: RopeSim
var _obs: RopeObstacles


func test_a_held_pull_lifts_the_rope_after_the_heave_time() -> void:
	_rope_on("chair_1b", 0.5, 1.0, HALF_TURN)
	check(RopeLift.caught_turn(_rope, _obs) >= RopeLift.CAUGHT_TURN, "caught round the chair")
	var first := -1
	for t in roundi(2.0 * STEPS):
		RopeLift.step(_rope, _obs, true)
		if first < 0 and _rope.lift > 0.0:
			first = t + 1
	check_near(first * SimClock.DT, RopeLift.HEAVE_TIME, SimClock.DT, "lifted after the heave")
	check(_rope.lift <= RopeLift.LIFT_TIME, "the lift ends")


func test_letting_up_starts_the_heave_again() -> void:
	_rope_on("chair_1b", 0.5, 1.0, HALF_TURN)
	for _t in roundi(RopeLift.HEAVE_TIME * 0.75 * STEPS):
		RopeLift.step(_rope, _obs, true)
	RopeLift.step(_rope, _obs, false)
	check_eq(_rope.heave, 0.0, "a step without the pull")
	for _t in roundi(RopeLift.HEAVE_TIME * 0.75 * STEPS):
		RopeLift.step(_rope, _obs, true)
	check_eq(_rope.lift, 0.0, "not lifted by two short pulls")


func test_a_leash_brushing_a_chair_keeps_its_grip() -> void:
	# A dog dragging her human past a row of chairs bends the leash a little
	# round each.
	_rope_on("chair_1b", 0.5, 1.0, TAU * 0.15)
	check(RopeLift.caught_turn(_rope, _obs) < RopeLift.CAUGHT_TURN, "only bent round it")
	for _t in roundi(2.0 * STEPS):
		RopeLift.step(_rope, _obs, true)
	check_eq(_rope.lift, 0.0, "a brush never lifts")


func test_a_box_above_both_ends_is_never_ridden_over() -> void:
	# Both ends low under the chair's top: it is not low enough to ride over.
	_rope_on("chair_1b", 0.3, 0.4, HALF_TURN)
	for _t in roundi(2.0 * STEPS):
		RopeLift.step(_rope, _obs, true)
	check_eq(_rope.lift, 0.0, "a chair above the leash")


func test_a_pole_never_lifts_the_rope() -> void:
	_rope_on("lamp_4", 0.5, 1.0, HALF_TURN)
	for _t in roundi(2.0 * STEPS):
		RopeLift.step(_rope, _obs, true)
	check_eq(_rope.lift, 0.0, "a lamppost holds a wrap")


func test_the_ride_top_is_set_only_while_lifted() -> void:
	_rope_on("chair_1b", 0.5, 1.0, HALF_TURN)
	var d := Vector3(0.0, 0.5, 0.0)
	var h := Vector3(1.0, 1.0, 0.0)
	check_eq(RopeLift.ride_top(_rope, d, h), -INF, "not lifted")
	_rope.lift = RopeLift.LIFT_TIME
	check_near(RopeLift.ride_top(_rope, d, h), 1.0 + RopeLift.LIFT_OVER, 1e-9, "the higher end")


## A rope wound `sweep` rad round solid `id`, every point on the arc touching
## it, from an end at height a to one at height b.
func _rope_on(id: String, a: float, b: float, sweep: float) -> void:
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	var world := SimWorld.new(1, 1, lay)
	_obs = world.rope_obstacles
	var s := lay.solid(id)
	var c := Vector2(s.center.x, s.center.z)
	var o := -1
	for k in _obs.center.size():
		if _obs.center[k].distance_to(c) < 1e-6:
			o = k
	check(o >= 0, "%s is a rope obstacle" % id)
	_rope = RopeSim.new()
	var r := _obs.reach[o]
	_rope.reset(Vector3(c.x - 2.0, a, c.y + r), Vector3(c.x - 2.0, b, c.y - r))
	for i in range(ARC_FROM, ARC_TO + 1):
		var f := float(i - ARC_FROM) / (ARC_TO - ARC_FROM)
		var ang := PI / 2.0 - sweep * f
		var y := lerpf(a, b, float(i) / (RopeSim.N - 1))
		_rope.points[i] = Vector3(c.x + cos(ang) * r, y, c.y + sin(ang) * r)
		_rope.touch[i] = o
