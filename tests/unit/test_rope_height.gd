extends TestCase
## RopeSim with height (docs/specs/rope.md, Height): sag, the ground, a kerb,
## over and round a bollard, across a bench, and the heights in the state.
## The ends are held still; obstacles are built by hand.

const SIDEWALK_TOP := 0.15
const COLLAR := 0.35  # m, DogSim.COLLAR_HEIGHT on flat ground
const HAND_Y := 0.9  # m, HumanSim.HAND_HEIGHT on flat ground
const SETTLE := 360  # ticks, 3 s
const STILL := 0.001  # m a step: a point moving less is at rest
const KERB_REACH := 0.25  # m, about a segment


func test_a_slack_rope_sags_between_collar_and_hand_and_comes_to_rest() -> void:
	var rope := RopeSim.new()
	var dog := Vector3(1.5, COLLAR, 0.0)
	var hand := Vector3(-1.5, HAND_Y, 0.0)
	rope.reset(dog, hand)
	var none := RopeObstacles.from_solids([])
	for _t in SETTLE:
		rope.step(dog, hand, none)
	var mid := rope.points[floori(RopeSim.N * 0.5)]
	var line_y := lerpf(COLLAR, HAND_Y, 0.5)
	check(mid.y < line_y - 0.15, "the middle sags (%.2f m under the chord)" % (line_y - mid.y))
	check(mid.y > RopeSim.CLEARANCE, "and hangs above the floor (%.2f m)" % mid.y)
	var fastest := 0.0
	for i in RopeSim.N:
		fastest = maxf(fastest, rope.points[i].distance_to(rope.prev[i]))
	check(fastest < STILL, "at rest (fastest %.4f m a step)" % fastest)
	_check_finite(rope)


func test_a_rope_with_both_ends_on_the_floor_lies_on_it() -> void:
	var rope := RopeSim.new()
	var dog := Vector3(2.0, 0.0, 0.0)
	var hand := Vector3(-2.0, 0.0, 0.0)
	rope.reset(dog + Vector3.UP, hand + Vector3.UP)
	var none := RopeObstacles.from_solids([])
	for _t in SETTLE:
		rope.step(dog, hand, none)
	for i in range(1, RopeSim.N - 1):
		var y := rope.points[i].y
		if y < RopeSim.CLEARANCE - 1e-4 or y > RopeSim.CLEARANCE + 0.01:
			check(false, "point %d at %.4f m, not resting on the floor" % [i, y])
			return
	check(true, "every point rests at the clearance")
	check_eq(rope.contacts, 0, "the ground is not a contact")


func test_a_rope_under_a_deck_stays_on_the_floor_it_is_over() -> void:
	# A hall's floor at 0 and a square over it at 4 m: a leash in the hall was
	# lifted onto the square, sixteen meters long.
	var over := Vector3(0.0, 4.0, 0.0)
	var slabs: Array[Solid] = [
		_ground("hall", Vector3.ZERO, Vector3(10.0, 0.0, 10.0)),
		_ground("square", over, Vector3(10.0, 0.3, 10.0), "deck"),
	]
	var obs := RopeObstacles.from_solids(slabs)
	for y: float in [0.0, over.y]:
		var rope := RopeSim.new()
		var dog := Vector3(1.5, y + COLLAR, 0.0)
		var hand := Vector3(-1.5, y + HAND_Y, 0.0)
		rope.reset(dog, hand)
		for _t in SETTLE:
			rope.step(dog, hand, obs)
		var low := INF
		var high := -INF
		for p in rope.points:
			low = minf(low, p.y)
			high = maxf(high, p.y)
		check(low > y and high < y + 1.0, "from %.2f to %.2f m over %.0f" % [low, high, y])
		check(rope.length < RopeSim.REST * 1.1, "%.2f m long" % rope.length)


func test_a_rope_over_a_kerb_steps_up_onto_the_sidewalk() -> void:
	# The sidewalk covers x > 0 at 0.15 m; the road is at 0.
	var obs := (
		RopeObstacles
		. from_solids(
			[
				_ground("road", Vector3(0.0, 0.0, 0.0), Vector3(10.0, 0.0, 10.0)),
				_ground("walk", Vector3(5.0, SIDEWALK_TOP, 0.0), Vector3(5.0, 0.0, 10.0)),
			]
		)
	)
	var rope := RopeSim.new()
	var dog := Vector3(2.0, SIDEWALK_TOP, 0.0)
	var hand := Vector3(-2.0, 0.0, 0.0)
	rope.reset(dog + Vector3.UP, hand + Vector3.UP)
	for _t in SETTLE:
		rope.step(dog, hand, obs)
	var on_walk := 0
	var on_road := 0
	for i in range(1, RopeSim.N - 1):
		var p := rope.points[i]
		var floor_y := SIDEWALK_TOP if p.x > 0.0 else 0.0
		check(p.y >= floor_y + RopeSim.CLEARANCE - 1e-4, "point %d above its floor" % i)
		if p.x > 0.3:
			on_walk += 1
			check_near(p.y, SIDEWALK_TOP + RopeSim.CLEARANCE, 0.01, "point %d on the sidewalk" % i)
		elif p.x < -0.3:
			on_road += 1
			check_near(p.y, RopeSim.CLEARANCE, 0.01, "point %d on the road" % i)
	check(on_walk > 3 and on_road > 3, "both sides seen (%d, %d)" % [on_walk, on_road])


func test_a_rope_above_a_bollard_passes_over_it_and_one_below_bends_round() -> void:
	var obs := RopeObstacles.from_solids([_pole("bollard", Vector3.ZERO, 0.1, 0.9)])
	# High: ends 1.5 m up on either side, the slack rope sagging over the
	# bollard, so its segments cross the pole's axis above the top (side
	# memory must let them).
	var high := RopeSim.new()
	var a := Vector3(-1.5, 1.5, 0.0)
	var b := Vector3(1.5, 1.5, 0.0)
	high.reset(a, b)
	for _t in SETTLE:
		high.step(a, b, obs)
	check_eq(high.contacts, 0, "a rope above the top touches nothing")
	check(_crosses_x(high), "and crosses the bollard")
	var over := INF
	for p in high.points:
		if absf(p.x) < 0.2:
			over = minf(over, p.y)
	check(over < 1.4 and over > 0.9, "sagging over it, above its top (%.2f m)" % over)
	# Low: collar height, the rope starting across the bollard's axis.
	var low := RopeSim.new()
	a = Vector3(-2.9, COLLAR, 0.0)
	b = Vector3(2.9, COLLAR, 0.0)
	low.reset(a, b)
	for _t in SETTLE:
		low.step(a, b, obs)
	check(low.contacts > 0, "a rope below the top touches it")
	var nearest := INF
	for p in low.points:
		if p.y < 0.9:
			nearest = minf(nearest, Vector2(p.x, p.z).length())
	check(nearest >= 0.1 + RopeSim.CLEARANCE - 1e-3, "and stays outside it (%.3f m)" % nearest)


func test_a_slack_rope_dropped_across_a_bench_lies_on_it() -> void:
	var bench := _box("bench", Vector3(0.0, 0.425, 0.0), Vector3(0.9, 0.425, 0.3))
	var obs := RopeObstacles.from_solids([bench])
	var rope := RopeSim.new()
	# Across the bench's short side, ends on the floor, starting a metre up.
	var a := Vector3(0.0, 0.0, -2.0)
	var b := Vector3(0.0, 0.0, 2.0)
	rope.reset(a + Vector3.UP * 1.2, b + Vector3.UP * 1.2)
	for i in RopeSim.N:
		rope.points[i].y = 1.2
		rope.prev[i].y = 1.2
	for _t in SETTLE:
		rope.step(a, b, obs)
	var on_top := 0
	for p in rope.points:
		if absf(p.z) < 0.25:
			on_top += 1
			check_near(p.y, 0.85 + RopeSim.CLEARANCE, 0.02, "on the bench's top")
	check(on_top >= 1, "a point over the bench (%d)" % on_top)
	check(rope.contacts > 0, "the bench is touched, so it grips")


## A dog crossing a kerb drags the slack rope over it: it steps up, and
## never takes the step as upward speed (found in review: 18 m/s launches).
func test_a_rope_dragged_over_a_kerb_stays_on_the_ground() -> void:
	var obs := (
		RopeObstacles
		. from_solids(
			[
				_ground("road", Vector3(0.0, 0.0, 0.0), Vector3(10.0, 0.0, 10.0)),
				_ground("walk", Vector3(5.0, SIDEWALK_TOP, 0.0), Vector3(5.0, 0.0, 10.0)),
			]
		)
	)
	var rope := RopeSim.new()
	var dog := Vector3(-1.0, 0.0, -1.5)
	var hand := Vector3(-1.0, 0.0, 1.5)
	rope.reset(dog, hand)
	for _t in SETTLE:
		rope.step(dog, hand, obs)
	var highest := 0.0
	for _t in roundi(2.0 * SimClock.HZ):
		dog.x += 1.4 * SimClock.DT
		hand.x += 1.4 * SimClock.DT
		var f := SIDEWALK_TOP if dog.x > 0.0 else 0.0
		dog.y = f
		hand.y = f
		rope.step(dog, hand, obs)
		for i in range(1, RopeSim.N - 1):
			var p := rope.points[i]
			# Within a segment of the kerb the rope may hang off its edge.
			highest = maxf(highest, p.y - (SIDEWALK_TOP if p.x > -KERB_REACH else 0.0))
	check(dog.x > 1.0, "the rope crossed the kerb")
	# The ends step up the kerb in one tick here, which tugs their neighbours
	# up a little; a launch was 0.2-0.4 m at 7-10 m/s.
	check(highest < 0.15, "at most %.3f m above its floor" % highest)
	for _t in SimClock.HZ:
		rope.step(dog, hand, obs)
	var after := 0.0
	for i in range(1, RopeSim.N - 1):
		var p := rope.points[i]
		after = maxf(after, p.y - (SIDEWALK_TOP if p.x > -KERB_REACH else 0.0))
	check(after < 0.05, "back on the ground a second later (%.3f m)" % after)


## A leash draped over a bollard's top stays on it while nothing pulls: the
## pole grips a rope on its top as it grips one round it (found in review:
## it slid off a thin pole in 15 steps).
func test_a_rope_dropped_over_a_thin_pole_stays_on_its_top() -> void:
	var obs := RopeObstacles.from_solids([_pole("bollard", Vector3.ZERO, 0.1, 0.9)])
	var rope := RopeSim.new()
	# Draped as an inverted V just above the top, its reel's length, ends on
	# the floor either side.
	var apex := Vector3(0.0, 0.9 + RopeSim.CLEARANCE + 0.01, 0.0)
	var a := Vector3(-2.3, 0.0, 0.0)
	var b := Vector3(2.3, 0.0, 0.0)
	rope.reset(a, b)
	for i in RopeSim.N:
		var t := float(i) / (RopeSim.N - 1)
		rope.points[i] = a.lerp(apex, t * 2.0) if t < 0.5 else apex.lerp(b, t * 2.0 - 1.0)
		rope.prev[i] = rope.points[i]
	for _t in SETTLE:
		rope.step(a, b, obs)
	var on_top := 0
	for p in rope.points:
		if Vector2(p.x, p.z).length() < 0.1 + RopeSim.CLEARANCE and p.y > 0.9:
			on_top += 1
	check(on_top >= 1, "a point still on the top after 3 s (%d)" % on_top)
	check(rope.contacts > 0, "touching the bollard")


## The cap moves bodies on the ground plane only, so a steep end needs a
## longer step to take out the same 3D overshoot (found in review).
func test_the_cap_takes_out_the_overshoot_when_the_end_is_steep() -> void:
	var rope := RopeSim.new()
	var dog := Vector3.ZERO
	var hand := Vector3(5.2, 3.0, 0.0)  # 30 degrees up, past the cap
	rope.reset(dog, hand)
	rope.step(dog, hand, RopeObstacles.from_solids([]))
	var over := rope.length - rope.rest * RopeSim.STRETCH_CAP
	check(over > 0.0, "past the cap (%.3f)" % over)
	var fix := rope.cap(1.0, 4.0)
	check_near(fix[0].y, 0.0, 1e-9, "on the ground plane")
	var along := fix[0].dot(rope.ends()[0])
	check_near(along, over * 0.8, over * 0.05, "the dog's share of the overshoot, along the rope")


## Soak seed 15, two pairs, tick 11194: a point snagged on a cafe chair kept
## part of its move round the chair's corner, and the chord between last
## step's face and this one's left it 0.13 m inside.
func test_a_point_snagged_round_a_box_corner_stays_outside_it() -> void:
	var chair := _box("cafe_chair", Vector3(0.0, 0.425, 0.0), Vector3(0.225, 0.425, 0.225))
	var obs := RopeObstacles.from_solids([chair])
	var rope := RopeSim.new()
	var dog := Vector3(-1.5, 0.5, 0.0)
	var hand := Vector3(1.5, 0.5, -1.5)
	rope.reset(dog, hand)
	rope.step(dog, hand, obs)
	# Last step on the west face, this step on the north face: keeping a
	# snag's share of the move cuts the corner.
	var face := 0.225 + RopeSim.CLEARANCE
	rope.prev[2] = Vector3(-face, 0.5, -0.12)
	rope.points[2] = Vector3(-0.12, 0.5, -face)
	rope.touch[2] = 0
	rope.stretch = 1.0
	rope._stick_slip()
	var p := rope.points[2]
	check(
		obs.distance(0, Vector2(p.x, p.z)) >= RopeSim.CLEARANCE - 1e-6,
		"the point stays outside (%.3f m)" % obs.distance(0, Vector2(p.x, p.z))
	)


func test_heights_are_in_the_state() -> void:
	var a := RopeSim.new()
	var b := RopeSim.new()
	a.reset(Vector3.ZERO, Vector3(-3.0, 0.0, 0.0))
	b.reset(Vector3.ZERO, Vector3(-3.0, 0.0, 0.0))
	b.points[5].y += 0.001
	check(_state(a) != _state(b), "a point's height")
	var c := RopeSim.new()
	c.reset(Vector3.ZERO, Vector3(-3.0, 0.0, 0.0))
	c.prev[5].y += 0.001
	check(_state(a) != _state(c), "a previous height")
	var d := RopeSim.new()
	d.reset(Vector3.ZERO, Vector3(-3.0, 0.0, 0.0))
	d.grounded[5] = 1
	check(_state(a) != _state(d), "a grounded flag")


func _crosses_x(rope: RopeSim) -> bool:
	for i in RopeSim.N - 1:
		if signf(rope.points[i].x) != signf(rope.points[i + 1].x):
			return true
	return false


func _check_finite(rope: RopeSim) -> void:
	for p in rope.points:
		if not (is_finite(p.x) and is_finite(p.y) and is_finite(p.z)):
			check(false, "a point is not finite")
			return
	check(true, "every point finite")


func _state(rope: RopeSim) -> PackedByteArray:
	var buf := StreamPeerBuffer.new()
	rope.write_state(buf)
	return buf.data_array


static func _pole(id: String, at: Vector3, radius: float, height: float) -> Solid:
	var k := KindRecord.new()
	k.id = id
	k.shape = KindRecord.Shape.POLE
	k.rope = KindRecord.Rope.WRAP
	var half := Vector3(radius, height * 0.5, radius)
	return Solid.make(id, k, "", at + Vector3(0.0, height * 0.5, 0.0), half)


static func _box(id: String, center: Vector3, half: Vector3) -> Solid:
	var k := KindRecord.new()
	k.id = id
	k.shape = KindRecord.Shape.BOX
	k.rope = KindRecord.Rope.SNAG
	return Solid.make(id, k, "", center, half)


## A ground slab whose top is at center.y.
static func _ground(id: String, center: Vector3, half: Vector3, kind := "ground") -> Solid:
	var k := KindRecord.new()
	k.id = kind
	k.shape = KindRecord.Shape.GROUND
	k.body = KindRecord.Body.WALK_THROUGH
	var h := Vector3(half.x, 0.05, half.z)
	return Solid.make(id, k, "", center - Vector3(0.0, 0.05, 0.0), h)
