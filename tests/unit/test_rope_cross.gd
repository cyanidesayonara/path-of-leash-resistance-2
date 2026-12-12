extends TestCase
## Leash on leash, two ropes alone (RopeCross, docs/specs/rope.md, Leash on
## leash): a slack leash over a taut one drapes on it, pulled down it drags
## the other down instead of passing through, lifted it lets go, and the
## cross is in the state hash.

const STEPS := 600
## Leash B near taut across z, its ends 2.8 m up; leash A's ends 3 m apart
## across x, a little higher, so A's free hang just reaches B where they
## cross: caught, it drops free chord mode and drapes on its full reel.
const B0 := Vector3(0.0, 2.8, -2.48)
const B1 := Vector3(0.0, 2.8, 2.48)
const A_HALF := 1.5  # m
const A_Y := 2.85  # m
const CARRY := 1.0  # m along B
const CARRY_STEPS := 180


func _ropes() -> Array[RopeSim]:
	var a := RopeSim.new()
	var b := RopeSim.new()
	a.reset(Vector3(-A_HALF, A_Y, 0.0), Vector3(A_HALF, A_Y, 0.0))
	b.reset(B0, B1)
	return [a, b]


## Steps both ropes `n` times with A's ends at height `y`, then the cross.
static func _steps(ropes: Array[RopeSim], cross: RopeCross, n: int, y: float) -> void:
	var obs := RopeObstacles.new()
	for _i in n:
		ropes[0].step(Vector3(-A_HALF, y, 0.0), Vector3(A_HALF, y, 0.0), obs)
		ropes[1].step(B0, B1, obs)
		if cross != null:
			cross.step(ropes)


## A's point nearest B's line (x = 0), and B's point nearest A's (z = 0).
static func _meeting(ropes: Array[RopeSim]) -> Array[Vector3]:
	var pa := ropes[0].points[0]
	var pb := ropes[1].points[0]
	for p in ropes[0].points:
		if absf(p.x) < absf(pa.x):
			pa = p
	for p in ropes[1].points:
		if absf(p.z) < absf(pb.z):
			pb = p
	return [pa, pb]


func test_closest_points_of_two_crossing_segments() -> void:
	var uv := RopeCross._closest(
		Vector3(-1.0, 0.0, 0.0),
		Vector3(1.0, 0.0, 0.0),
		Vector3(0.0, 1.0, -1.0),
		Vector3(0.0, 1.0, 1.0)
	)
	check_near(uv.x, 0.5, 1e-6, "the middle of the first")
	check_near(uv.y, 0.5, 1e-6, "the middle of the second")


func test_a_slack_leash_drapes_over_a_taut_one() -> void:
	var ropes := _ropes()
	var cross := RopeCross.new(2)
	_steps(ropes, cross, STEPS, A_Y)
	var m := _meeting(ropes)
	check(m[0].y > m[1].y, "A rests on top of B (%.3f over %.3f)" % [m[0].y, m[1].y])
	check(m[0].y - m[1].y < 0.12, "touching (%.3f apart)" % (m[0].y - m[1].y))
	var lowest := INF
	for p in ropes[0].points:
		lowest = minf(lowest, p.y)
	check(lowest < m[1].y - 0.3, "its arms hang down either side (lowest %.2f)" % lowest)
	check(ropes[0].crossing > 0 and ropes[1].crossing > 0, "each knows the other is near")
	check_eq(cross.slips, 0, "nothing passed through")


func test_pulled_down_it_drags_the_other_instead_of_passing() -> void:
	var ropes := _ropes()
	var cross := RopeCross.new(2)
	_steps(ropes, cross, STEPS, A_Y)
	var b_before := _meeting(ropes)[1].y
	# A's ends sink to 1.5 m below B over two seconds, then hold there.
	for k in 240:
		_steps(ropes, cross, 1, lerpf(A_Y, B0.y - 1.5, (k + 1) / 240.0))
	_steps(ropes, cross, STEPS, B0.y - 1.5)
	var m := _meeting(ropes)
	check(m[0].y > m[1].y, "A still on top of B (%.3f over %.3f)" % [m[0].y, m[1].y])
	check(m[0].y > B0.y - 1.0, "A hangs over B, its ends 1.5 m below (%.2f)" % m[0].y)
	# B is near taut (4.96 m of a 5 m reel), so it gives only a little.
	check(m[1].y < b_before - 0.03, "B dragged down (%.2f from %.2f)" % [m[1].y, b_before])
	check_eq(cross.slips, 0, "nothing passed through")


## A draped on B, then A's ends carried 1 m along B over a second and a
## half and held there five seconds; A's point over B's line, along B.
## Free, the crossing slides along B until B's sag (it is lowest near its
## middle) holds it back; gripping, it stays nearer where it was.
func _carried(grip: bool) -> float:
	var ropes := _ropes()
	var cross := RopeCross.new(2)
	cross.grip = grip
	_steps(ropes, cross, STEPS, A_Y)
	var obs := RopeObstacles.new()
	for k in CARRY_STEPS + STEPS:
		var z := CARRY * minf(1.0, (k + 1) / float(CARRY_STEPS))
		ropes[0].step(Vector3(-A_HALF, A_Y, z), Vector3(A_HALF, A_Y, z), obs)
		ropes[1].step(B0, B1, obs)
		cross.step(ropes)
	return _meeting(ropes)[0].z


func test_a_crossing_grips_like_a_pole() -> void:
	var gripped := _carried(true)
	var slid := _carried(false)
	check(slid > 0.4, "without grip the crossing slides after A's ends (%.2f m)" % slid)
	check(gripped < 0.25, "with grip it holds near where it was (%.2f m)" % gripped)


func test_a_taut_crossing_slips() -> void:
	var slack := RopeCross.slip_of(1.0, 1.0, false)
	var taut := RopeCross.slip_of(1.0, 1.15, false)
	check_near(slack, RopeSim.pole_slip(1.0), 1e-9, "slack: a pole's grip")
	check_near(taut, RopeSim.pole_slip(1.15), 1e-9, "the tauter one rules")
	check_eq(RopeCross.slip_of(1.0, 1.0, true), 1.0, "in free slip or a whirl, no grip")


func test_lifted_away_it_lets_go() -> void:
	var ropes := _ropes()
	var cross := RopeCross.new(2)
	_steps(ropes, cross, STEPS, A_Y)
	for k in 120:
		_steps(ropes, cross, 1, lerpf(A_Y, A_Y + 4.0, (k + 1) / 120.0))
	_steps(ropes, cross, STEPS, A_Y + 4.0)
	check_eq(ropes[0].crossing, 0, "A free again")
	check_eq(ropes[1].crossing, 0, "B free again")
	check(_meeting(ropes)[1].y > B0.y - 0.6, "B hangs on its own again")
	check_eq(cross.slips, 0, "nothing passed through")


func test_without_the_cross_it_falls_through() -> void:
	var ropes := _ropes()
	ropes[0].crossing = 1  # hold A on its full reel, as the cross would
	var obs := RopeObstacles.new()
	for _i in STEPS:
		ropes[0].crossing = 1
		ropes[0].step(Vector3(-A_HALF, A_Y, 0.0), Vector3(A_HALF, A_Y, 0.0), obs)
		ropes[1].step(B0, B1, obs)
	var m := _meeting(ropes)
	check(m[0].y < m[1].y, "with nothing between them A sags through B: the drape is the cross")


func test_the_cross_is_in_the_state_hash() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/placa_del_sol.json", DataReader.new())
	var w1 := SimWorld.new(1, 2, lay)
	var w2 := SimWorld.new(1, 2, lay)
	check_eq(w1.state_hash(), w2.state_hash(), "same worlds, same hash")
	w2.cross.sides[0][0] = 1
	check(w1.state_hash() != w2.state_hash(), "a remembered side changes the hash")
