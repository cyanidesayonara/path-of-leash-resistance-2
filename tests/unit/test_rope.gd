extends TestCase
## RopeSim alone (docs/specs/rope.md, Tests): straight, wrap, unwrap, no
## tunnelling, grip, slack, a hard pull. Ported from PoLR 1 tests/test_wrap.gd
## and the walk; the human's hand is held still and the dog is moved by hand.

const HAND := Vector3(-3.0, 0.0, 0.0)
const CIRCLE := 1.2  # m, how far from the pole the dog runs round it
## Far heavier than the dog, so the stretch cap moves only her.
const STILL_HAND := 1e9


func test_a_rope_between_still_ends_settles_along_the_chord() -> void:
	var rope := RopeSim.new()
	var dog := Vector3(1.0, 0.0, 0.0)
	rope.reset(dog, HAND)
	var none := RopeObstacles.from_solids([])
	for _t in 240:
		rope.step(dog, HAND, none)
	# Free chord mode keeps FREE_SLACK of spare length (its sag, Height).
	check(
		rope.length >= 3.99 and rope.length <= 4.0 * RopeSim.FREE_SLACK + 0.02,
		"length is the chord plus its slack (%.3f)" % rope.length
	)
	check_eq(rope.contacts, 0, "touches nothing")
	_check_finite(rope)


func test_running_round_a_lamppost_wraps_it_and_running_back_unwraps() -> void:
	var obs := RopeObstacles.from_solids([_pole("lamp", Vector3.ZERO, 0.08)])
	var rope := RopeSim.new()
	var dog := _on_circle(PI * 0.5)
	rope.reset(dog, HAND)
	var before := _turns_round(rope, Vector3.ZERO)
	dog = _run_round(rope, obs, PI * 0.5, TAU, 3.0)
	_settle(rope, obs, dog, 120)
	var wound := _turns_round(rope, Vector3.ZERO) - before
	check_near(wound, 1.0, 0.1, "one lap, one turn round the pole")
	check(rope.contacts >= 1, "touches the pole (%d)" % rope.contacts)
	_check_clear_of(rope, Vector3.ZERO, 0.08)
	dog = _run_round(rope, obs, PI * 2.5, -TAU, 3.0)
	_settle(rope, obs, dog, 240)
	check_near(_turns_round(rope, Vector3.ZERO) - before, 0.0, 0.1, "unwound")
	check_eq(rope.contacts, 0, "free of the pole")
	_check_finite(rope)


## The point push alone holds here (points 0.22 m apart cannot pass a
## bollard 0.27 m across, clearance included); side memory is guarded by
## test_rope_pair.gd's lamppost lap, which fails with it switched off.
func test_a_sprint_bends_the_rope_round_a_bollard() -> void:
	var obs := RopeObstacles.from_solids([_pole("bollard", Vector3.ZERO, 0.1)])
	var rope := RopeSim.new()
	var hand := Vector3(-2.5, 0.0, 0.5)
	var dog := Vector3(2.5, 0.0, 0.5)
	rope.reset(dog, hand)
	var step := DogSim.SPEED * DogSim.TURBO_MULT * SimClock.DT
	for _t in 50:
		dog.z -= step
		rope.step(dog, hand, obs)
	# The rope started north (+z) of the bollard; wherever it crosses x = 0 it
	# must still pass north of it, wrapped round, not through.
	var crossings := 0
	for i in RopeSim.N - 1:
		var a := rope.points[i]
		var b := rope.points[i + 1]
		if (a.x < 0.0) != (b.x < 0.0):
			var z := lerpf(a.z, b.z, -a.x / (b.x - a.x))
			check(z > 0.1, "crosses x = 0 north of the bollard (z %.3f)" % z)
			crossings += 1
	check(crossings >= 1, "the rope spans the bollard")
	_check_finite(rope)


func test_poles_grip_snags_let_go_at_the_cap() -> void:
	check(RopeSim.pole_slip(1.0) <= 0.25, "a pole grips at rest")
	check(RopeSim.pole_slip(1.0) < RopeSim.snag_slip(1.0), "harder than a snag")
	check(RopeSim.snag_slip(RopeSim.STRETCH_CAP) >= 0.95, "a snag lets go at the cap")
	check_near(RopeSim.pole_slip(3.0), 1.0, 1e-9, "a pole slips when hauled hard")


func test_slack_hangs_instead_of_coiling() -> void:
	var rope := RopeSim.new()
	var dog := Vector3(-1.0, 0.0, 0.0)
	rope.reset(Vector3(2.0, 0.0, 0.0), HAND)
	var none := RopeObstacles.from_solids([])
	for _t in 240:
		rope.step(dog, HAND, none)
	var widest := 0.0
	for p in rope.points:
		widest = maxf(widest, absf(p.z))
	check(widest < 0.1, "no sideways coils (%.3f m)" % widest)
	check(rope.stretch < 1.0, "slack")


func test_a_hard_pull_holds_a_coil_without_cutting_through() -> void:
	var obs := RopeObstacles.from_solids([_pole("lamp", Vector3.ZERO, 0.08)])
	var rope := RopeSim.new()
	var dog := _on_circle(PI * 0.5)
	rope.reset(dog, HAND)
	var before := _turns_round(rope, Vector3.ZERO)
	# Nearly two laps, ending due east, so pulling east moves her straight away.
	dog = _run_round(rope, obs, PI * 0.5, 2.0 * TAU - PI * 0.5, 5.0)
	var wound := _turns_round(rope, Vector3.ZERO)
	check(wound - before > 1.6, "wound nearly twice (%.2f)" % (wound - before))
	var away := Vector3(1.0, 0.0, 0.0)
	for _t in roundi(10.0 * SimClock.HZ):
		dog += away * DogSim.SPEED * SimClock.DT
		rope.step(dog, HAND, obs)
		dog += rope.cap(1.0, STILL_HAND)[0]
	check_near(_turns_round(rope, Vector3.ZERO), wound, 0.1, "the coil holds")
	check(rope.stretch <= RopeSim.STRETCH_CAP + 0.02, "held at the cap (%.3f)" % rope.stretch)
	check(dog.x < RopeSim.REST * RopeSim.STRETCH_CAP, "the dog is held (x %.2f)" % dog.x)
	_check_clear_of(rope, Vector3.ZERO, 0.08)
	_check_finite(rope)


func test_the_cap_splits_by_inverse_mass() -> void:
	var rope := RopeSim.new()
	var dog := Vector3(4.0, 0.0, 0.0)
	rope.reset(dog, HAND)
	var none := RopeObstacles.from_solids([])
	rope.step(dog, HAND, none)
	var over := rope.length - rope.rest * RopeSim.STRETCH_CAP
	var fix := rope.cap(1.0, 4.0)
	# The ends lie a clearance off the floor, so the moves are a hair longer.
	check_near(fix[0].length(), over * 0.8, over * 0.01, "the dog moves four fifths")
	check_near(fix[1].length(), over * 0.2, over * 0.01, "the hand one fifth")
	check(fix[0].x < 0.0 and fix[1].x > 0.0, "towards each other")


func test_state_covers_every_field() -> void:
	var a := RopeSim.new()
	var b := RopeSim.new()
	a.reset(Vector3.ZERO, HAND)
	b.reset(Vector3.ZERO, HAND)
	check_eq(_state(a), _state(b), "same rope, same bytes")
	var base := _state(a)
	var changes: Dictionary[String, Callable] = {
		"points": func(r: RopeSim) -> void: r.points[5].z += 0.001,
		"prev": func(r: RopeSim) -> void: r.prev[5].x += 0.001,
		"touch": func(r: RopeSim) -> void: r.touch[5] = 2,
		"rest": func(r: RopeSim) -> void: r.rest += 0.1,
		"free_slip": func(r: RopeSim) -> void: r.free_slip = 0.5,
		"whirl": func(r: RopeSim) -> void: r.whirl = true,
	}
	for field: String in changes:
		var c := RopeSim.new()
		c.reset(Vector3.ZERO, HAND)
		changes[field].call(c)
		check(_state(c) != base, "%s is in the state" % field)


func _run_round(
	rope: RopeSim, obs: RopeObstacles, from: float, sweep: float, secs: float
) -> Vector3:
	var ticks := roundi(secs * SimClock.HZ)
	var dog := _on_circle(from)
	for t in ticks:
		dog = _on_circle(from + sweep * float(t + 1) / ticks)
		rope.step(dog, HAND, obs)
	return dog


func _settle(rope: RopeSim, obs: RopeObstacles, dog: Vector3, ticks: int) -> void:
	for _t in ticks:
		rope.step(dog, HAND, obs)


## Turns the rope sweeps round a point, seen from it, hand to dog: changes
## by one for every lap the rope is wound, whatever its shape.
func _turns_round(rope: RopeSim, center: Vector3) -> float:
	var total := 0.0
	for i in RopeSim.N - 1:
		var a := Vector2(rope.points[i].x - center.x, rope.points[i].z - center.z)
		var b := Vector2(rope.points[i + 1].x - center.x, rope.points[i + 1].z - center.z)
		total += wrapf(b.angle() - a.angle(), -PI, PI)
	return -total / TAU


func _on_circle(angle: float) -> Vector3:
	return Vector3(cos(angle), 0.0, sin(angle)) * CIRCLE


func _check_clear_of(rope: RopeSim, center: Vector3, radius: float) -> void:
	var nearest := INF
	for p in rope.points:
		nearest = minf(nearest, Vector2(p.x - center.x, p.z - center.z).length())
	check(
		nearest >= radius + RopeSim.CLEARANCE - 1e-3, "no point inside the pole (%.3f m)" % nearest
	)


func _check_finite(rope: RopeSim) -> void:
	for p in rope.points:
		if not (is_finite(p.x) and is_finite(p.z)):
			check(false, "a point is not finite")
			return
	check(true, "every point finite")


func _state(rope: RopeSim) -> PackedByteArray:
	var buf := StreamPeerBuffer.new()
	rope.write_state(buf)
	return buf.data_array


static func _pole(id: String, at: Vector3, radius: float) -> Solid:
	var k := KindRecord.new()
	k.id = id
	k.shape = KindRecord.Shape.POLE
	k.rope = KindRecord.Rope.WRAP
	return Solid.make(id, k, "", at + Vector3(0.0, 1.0, 0.0), Vector3(radius, 1.0, radius))
