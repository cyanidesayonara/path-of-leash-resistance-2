extends TestCase
## Horizontal bars, body clearance, and audit regression guards
## (docs/specs/rope.md, Bars and bodies).

const BAR_Y := 0.9  # m, handrail top
const BAR_R := 0.04  # m, handrail radius
const SETTLE := 360  # ticks, 3 s
const STILL := 0.001  # m a step
const HUMAN_R := 0.28  # m, CapsuleView.HUMAN_RADIUS
const DOG_R := 0.22  # m, CapsuleView.DOG_RADIUS
## SHA-256 over a rope's state every step for 3 s round a handrail, from
## the code before backlog T8b's optimizations: dropped onto it, ends
## pulled up past it, and crossing it on the diagonal. A speed-up must keep
## them; one that skipped the bar's point push changed the last two
## (found by review). Pinned again when the rope's state gained heave and
## lift (backlog 19b): without those two fields the old pins still held.
const BAR_PINS: Array[String] = [
	"f564ad07d5fe9194704804180b7990bb22c0f5cdbf59c35d2c391e0cafa40654",
	"56b6e82f849601ef2b458ab7b6c76f5dc7110784ca344ed17f4026388ceb8ba6",
	"697a638b2f6c3e3ae9030e912d5e80f64294003f5036e784ed825621a6f33b32",
]


func test_a_slack_rope_dropped_across_a_handrail_rests_on_it() -> void:
	var bar := _bar("rail", Vector2(-2.0, 0.0), Vector2(2.0, 0.0), BAR_Y, BAR_R)
	var obs := RopeObstacles.from_solids([bar])
	var rope := RopeSim.new()
	var a := Vector3(0.0, 0.35, -2.1)
	var b := Vector3(0.0, 0.35, 2.1)
	rope.reset(a, b)
	for i in range(1, RopeSim.N - 1):
		rope.points[i].y = 1.4
		rope.prev[i].y = 1.4
	for _t in SETTLE:
		rope.step(a, b, obs)
	var highest := -INF
	var over := 0
	for p in rope.points:
		if absf(p.z) < 0.25:
			over += 1
			highest = maxf(highest, p.y)
	check(over >= 1, "at least one point spans the bar (%d)" % over)
	check_near(highest, BAR_Y + RopeSim.CLEARANCE, 0.03, "apex rests on top of the bar")
	check(rope.contacts >= 1, "touches the bar (%d)" % rope.contacts)
	var fastest := 0.0
	for i in range(1, RopeSim.N - 1):
		fastest = maxf(fastest, rope.points[i].distance_to(rope.prev[i]))
	check(fastest < STILL, "at rest (fastest %.4f m a step)" % fastest)
	_check_finite(rope)


func test_a_rope_between_low_ends_passes_under_a_handrail() -> void:
	var bar := _bar("rail", Vector2(-2.0, 0.0), Vector2(2.0, 0.0), BAR_Y, BAR_R)
	var obs := RopeObstacles.from_solids([bar])
	var rope := RopeSim.new()
	var a := Vector3(0.0, 0.35, -1.5)
	var b := Vector3(0.0, 0.35, 1.5)
	rope.reset(a, b)
	for _t in SETTLE:
		rope.step(a, b, obs)
	var bar_cy := BAR_Y - BAR_R
	for p in rope.points:
		check(p.y < bar_cy, "stays under the handrail (y %.3f)" % p.y)
	check_eq(rope.contacts, 0, "passes cleanly under without touching")
	_check_finite(rope)


func test_pulling_fast_across_a_handrail_never_tunnels_through() -> void:
	var bar := _bar("rail", Vector2(-2.0, 0.0), Vector2(2.0, 0.0), BAR_Y, BAR_R)
	var obs := RopeObstacles.from_solids([bar])
	var rope := RopeSim.new()
	var a := Vector3(0.0, 0.5, -2.0)
	var b := Vector3(0.0, 0.5, 2.0)
	rope.reset(a, b)
	# Pull both ends straight up past the bar's height; the rope started under
	# the bar and must hook underneath it instead of tunneling through.
	for _t in 60:
		a.y += 2.2 * SimClock.DT
		b.y += 2.2 * SimClock.DT
		rope.step(a, b, obs)
	var bar_cy := BAR_Y - BAR_R
	var under := 0
	for i in RopeSim.N - 1:
		var p := rope.points[i]
		var q := rope.points[i + 1]
		if (p.z < 0.0) != (q.z < 0.0):
			var y := lerpf(p.y, q.y, -p.z / (q.z - p.z))
			check(y < bar_cy, "crosses z = 0 underneath the bar (y %.3f)" % y)
			under += 1
	check(under >= 1, "the rope spans the bar")
	check(rope.contacts >= 1, "hooks the bar")
	_check_finite(rope)


func test_pulling_sideways_past_a_handrail_end_frees_the_rope() -> void:
	var bar := _bar("rail", Vector2(-1.0, 0.0), Vector2(1.0, 0.0), BAR_Y, BAR_R)
	var obs := RopeObstacles.from_solids([bar])
	var rope := RopeSim.new()
	var a := Vector3(0.0, 0.5, -2.0)
	var b := Vector3(0.0, 0.5, 2.0)
	rope.reset(a, b)
	for _t in 60:
		a.y += 2.2 * SimClock.DT
		b.y += 2.2 * SimClock.DT
		rope.step(a, b, obs)
	check(rope.contacts >= 1, "hooked under the bar first")
	# Slide both ends past x = 1.0 (the bar's east end).
	for _t in 180:
		a.x += 2.0 * SimClock.DT
		b.x += 2.0 * SimClock.DT
		rope.step(a, b, obs)
	check_eq(rope.contacts, 0, "slipped cleanly off the end")
	_check_finite(rope)


func test_rope_clears_a_human_body_without_counting_as_a_contact() -> void:
	var none := RopeObstacles.from_solids([])
	var rope := RopeSim.new()
	# Human at origin facing +x: hand is ahead and right (+0.25, 0.9, +0.20).
	# Dog stands behind the human at (-2.5, 0.35, -0.2), so the straight line
	# cuts straight through the human's torso.
	var dog := Vector3(-2.5, 0.35, -0.2)
	var hand := Vector3(0.25, 0.9, 0.2)
	var bodies: Array[Vector4] = [Vector4(0.0, HumanSim.HEIGHT, 0.0, HUMAN_R)]
	rope.reset(dog, hand)
	for _t in SETTLE:
		rope.step(dog, hand, none, bodies)
	var nearest := INF
	for i in range(1, RopeSim.N - 1):
		var p := rope.points[i]
		if p.y < HumanSim.HEIGHT:
			nearest = minf(nearest, Vector2(p.x, p.z).length())
	check(
		nearest >= HUMAN_R + RopeSim.CLEARANCE - 0.01,
		"no interior point inside the human's torso (nearest %.3f m)" % nearest
	)
	check_eq(rope.contacts, 0, "a body is not an obstacle contact")
	_check_finite(rope)


## PR 13 playtest: slack after a fling lay in a ring round the human's
## feet and cinched round the legs when the dog pulled. A leash on the
## pavement slides under a person's shoes; above the feet, and round the
## dog at any height, the body still pushes it out.
func test_a_leash_on_the_pavement_slides_under_a_persons_feet_not_a_dogs() -> void:
	var floor_y := 0.15 + RopeSim.CLEARANCE
	var on_ground := Vector3(0.1, floor_y, 0.0)
	var at_knee := Vector3(0.1, floor_y + RopeObstacles.FEET_GAP + 0.05, 0.0)
	var person := Vector4(
		0.0, 0.15 + HumanSim.HEIGHT + RopeSim.CLEARANCE, 0.0, HUMAN_R + RopeSim.CLEARANCE
	)
	var dog := Vector4(0.0, 0.15 + DogSim.HEIGHT + RopeSim.CLEARANCE, 0.0, 0.22 + RopeSim.CLEARANCE)
	for case: Array in [
		[person, on_ground, false], [person, at_knee, true], [dog, on_ground, true]
	]:
		var body: Vector4 = case[0]
		var p: Vector3 = case[1]
		var pushed: bool = case[2]
		var points := PackedVector3Array([Vector3(-3.0, 1.0, 0.0), p, Vector3(3.0, 1.0, 0.0)])
		var lifted := PackedByteArray([0, 0, 0])
		var floors := PackedFloat64Array([floor_y, floor_y, floor_y])
		RopePoints.push_bodies(
			points,
			lifted,
			floors,
			PackedFloat64Array([body.x]),
			PackedFloat64Array([body.y]),
			PackedFloat64Array([body.z]),
			PackedFloat64Array([body.w]),
			-1
		)
		var out := Vector2(points[1].x, points[1].z).length()
		var what := "%s at %.2f m" % ["a person" if body == person else "the dog", p.y]
		if pushed:
			check(out >= body.w - 1e-6, "%s: pushed out to %.3f m" % [what, out])
		else:
			check_near(out, 0.1, 1e-6, "%s: left under the feet" % what)


## Soak seed 35, one pair, tick 5156: wrapped round the human's own body,
## the hand's tangent ran along the wrap, so the stretch cap and the tug moved
## the human sideways and the rope stayed at 1.2 times its reel.
func test_the_hand_end_points_past_a_wrap_round_its_own_body() -> void:
	var none := RopeObstacles.from_solids([])
	var dog := Vector3(-2.0, 0.35, -1.4)
	var hand := Vector3(0.25, 0.9, 0.2)
	var bodies: Array[Vector4] = [Vector4(0.0, HumanSim.HEIGHT, 0.0, HUMAN_R)]
	var to_dog := Vector2(dog.x - hand.x, dog.z - hand.z).normalized()
	var aim: Array[float] = []
	for own: int in [-1, 0]:
		var rope := RopeSim.new()
		rope.reset(dog, hand)
		for _t in SETTLE:
			rope.step(dog, hand, none, bodies, -1, own)
		var e := rope.ends()[1]
		aim.append(Vector2(e.x, e.z).normalized().dot(to_dog))
	check(aim[0] < 0.8, "the wrap itself turns away from the dog (%.2f)" % aim[0])
	check(aim[1] > 0.95, "the hand end points at the dog past the wrap (%.2f)" % aim[1])


func test_rope_clears_the_dogs_own_body_except_collar_neighbor() -> void:
	var none := RopeObstacles.from_solids([])
	var rope := RopeSim.new()
	# Dog at origin, collar at (0, 0.35, 0), hand behind her at (-2.0, 0.35, 0).
	var dog := Vector3(0.0, 0.35, 0.0)
	var hand := Vector3(-2.0, 0.35, 0.0)
	var bodies: Array[Vector4] = [Vector4(0.0, DogSim.HEIGHT, 0.0, DOG_R)]
	rope.reset(dog, hand)
	# Force points 2..4 inside the dog's footprint to verify push-out.
	for i in range(2, 5):
		rope.points[i] = Vector3(0.05, 0.25, 0.02 * i)
		rope.prev[i] = rope.points[i]
	for _t in 60:
		rope.step(dog, hand, none, bodies, 0)
	for i in range(2, RopeSim.N - 1):
		var p := rope.points[i]
		if p.y < DogSim.HEIGHT + RopeSim.CLEARANCE - 0.01:
			var d := Vector2(p.x, p.z).length()
			check(
				d >= DOG_R + RopeSim.CLEARANCE - 0.01,
				"point %d clears dog body (d %.3f m, y %.3f)" % [i, d, p.y]
			)
	check_eq(rope.contacts, 0, "dog body is not a contact")
	_check_finite(rope)


func test_a_yawed_box_pushes_the_rope_outside_its_rotated_footprint() -> void:
	var k := KindRecord.new()
	k.id = "bench"
	k.shape = KindRecord.Shape.BOX
	k.rope = KindRecord.Rope.SNAG
	var yaw := PI * 0.25
	var box := Solid.make("bench", k, "", Vector3(0.0, 0.6, 0.0), Vector3(1.0, 0.6, 0.3), yaw)
	var obs := RopeObstacles.from_solids([box])
	var rope := RopeSim.new()
	var a := Vector3(-2.0, 0.4, 0.0)
	var b := Vector3(2.0, 0.4, 0.0)
	rope.reset(a, b)
	for _t in 120:
		rope.step(a, b, obs)
	check(rope.contacts >= 1, "touches the rotated box")
	for i in range(1, RopeSim.N - 1):
		var p := rope.points[i]
		if p.y < box.top():
			var d := obs.distance(0, Vector2(p.x, p.z))
			check(d >= RopeSim.CLEARANCE - 0.01, "point %d outside rotated box (d %.3f m)" % [i, d])
	_check_finite(rope)


func test_a_thin_pole_holds_the_rope_on_its_side_via_side_memory() -> void:
	# Diameter + 2*clearance = 0.15 m < segment length 0.22 m: point push alone
	# cannot stop a fast pull from tunneling; side memory must hold it.
	var k := KindRecord.new()
	k.id = "signpost"
	k.shape = KindRecord.Shape.POLE
	k.rope = KindRecord.Rope.WRAP
	var pole := Solid.make("sign", k, "", Vector3(0.0, 1.5, 0.0), Vector3(0.04, 1.5, 0.04))
	var obs := RopeObstacles.from_solids([pole])
	var rope := RopeSim.new()
	var hand := Vector3(-2.0, 0.5, 0.4)
	var dog := Vector3(2.0, 0.5, 0.4)
	rope.reset(dog, hand)
	var step := DogSim.SPEED * DogSim.TURBO_MULT * SimClock.DT
	for _t in 50:
		dog.z -= step
		rope.step(dog, hand, obs)
	var crossings := 0
	for i in RopeSim.N - 1:
		var p := rope.points[i]
		var q := rope.points[i + 1]
		if (p.x < 0.0) != (q.x < 0.0):
			var z := lerpf(p.z, q.z, -p.x / (q.x - p.x))
			check(z > 0.04, "crosses x = 0 on the starting side (z %.3f)" % z)
			crossings += 1
	check(crossings >= 1, "the rope spans the thin pole")
	_check_finite(rope)


func test_a_yawed_wrap_bar_pushes_cleanly_without_xz_rotation_bug() -> void:
	var k := KindRecord.new()
	k.id = "wrap_rail"
	k.shape = KindRecord.Shape.BAR
	k.rope = KindRecord.Rope.WRAP
	var bar := Solid.along(
		"wrap_rail",
		k,
		"",
		Vector2(-1.5, -1.5),
		Vector2(1.5, 1.5),
		BAR_Y - 2.0 * BAR_R,
		Vector2(BAR_R, BAR_R)
	)
	var obs := RopeObstacles.from_solids([bar])
	var rope := RopeSim.new()
	var a := Vector3(-1.4, 0.35, 1.4)
	var b := Vector3(1.4, 0.35, -1.4)
	rope.reset(a, b)
	for i in range(1, RopeSim.N - 1):
		rope.points[i].y = 1.4
		rope.prev[i].y = 1.4
	for _t in SETTLE:
		rope.step(a, b, obs)
	check(rope.contacts >= 1, "touches the yawed wrap bar")
	check_near(rope.static_winding, 0.0, 1e-6, "bars do not add bogus XZ winding")
	var apex := -INF
	for p in rope.points:
		apex = maxf(apex, p.y)
	check(apex >= BAR_Y + RopeSim.CLEARANCE - 0.03, "stays on top of yawed bar (%.3f)" % apex)
	_check_finite(rope)


func test_hooked_under_a_low_bar_never_pushes_below_the_floor() -> void:
	var bar := _bar("low_rail", Vector2(-2.0, 0.0), Vector2(2.0, 0.0), 0.12, BAR_R)
	var obs := RopeObstacles.from_solids([bar])
	var rope := RopeSim.new()
	var a := Vector3(0.0, 0.05, -2.0)
	var b := Vector3(0.0, 0.05, 2.0)
	rope.reset(a, b)
	for _t in 60:
		a.y += 1.5 * SimClock.DT
		b.y += 1.5 * SimClock.DT
		rope.step(a, b, obs)
	for i in range(1, RopeSim.N - 1):
		check(
			rope.points[i].y >= RopeSim.CLEARANCE - 1e-4,
			"point %d stays above floor (y %.4f)" % [i, rope.points[i].y]
		)
	_check_finite(rope)


func test_point_one_clears_another_pairs_dog_body() -> void:
	var none := RopeObstacles.from_solids([])
	var rope := RopeSim.new()
	var dog := Vector3(0.0, 0.35, 0.0)
	var hand := Vector3(2.0, 0.35, 0.0)
	# Body 0 is own_dog at origin; body 1 is another dog at (0.22, 0.55, 0) right on point 1.
	var bodies: Array[Vector4] = [
		Vector4(0.0, DogSim.HEIGHT, 0.0, DOG_R),
		Vector4(0.22, DogSim.HEIGHT, 0.0, DOG_R),
	]
	rope.reset(dog, hand)
	for _t in 60:
		rope.step(dog, hand, none, bodies, 0)
	var p1 := rope.points[1]
	var clear_xz := Vector2(p1.x - 0.22, p1.z).length() >= DOG_R + RopeSim.CLEARANCE - 0.015
	var clear_y := p1.y >= DogSim.HEIGHT + RopeSim.CLEARANCE - 0.015
	check(clear_xz or clear_y, "point 1 clears the other dog's body (%s)" % p1)


func test_a_rope_round_a_handrail_moves_as_it_did_before_the_speed_ups() -> void:
	var bar := _bar("rail", Vector2(-2.0, 0.0), Vector2(2.0, 0.0), BAR_Y, BAR_R)
	var obs := RopeObstacles.from_solids([bar])
	for scene in BAR_PINS.size():
		var rope := RopeSim.new()
		var a := Vector3(0.0, 0.35, -2.1)
		var b := Vector3(0.0, 0.35, 2.1)
		if scene == 1:
			a = Vector3(0.0, 0.5, -2.0)
			b = Vector3(0.0, 0.5, 2.0)
		elif scene == 2:
			a = Vector3(-1.0, 0.85, -1.0)
			b = Vector3(1.0, 0.85, 1.0)
		rope.reset(a, b)
		if scene == 0:
			for i in range(1, RopeSim.N - 1):
				rope.points[i].y = 1.4
				rope.prev[i].y = 1.4
		var ctx := HashingContext.new()
		ctx.start(HashingContext.HASH_SHA256)
		for t in SETTLE:
			if scene == 1 and t < 60:
				a.y += 2.2 * SimClock.DT
				b.y += 2.2 * SimClock.DT
			rope.step(a, b, obs)
			var buf := StreamPeerBuffer.new()
			rope.write_state(buf)
			ctx.update(buf.data_array)
		check_eq(ctx.finish().hex_encode(), BAR_PINS[scene], "handrail scene %d" % scene)


func _check_finite(rope: RopeSim) -> void:
	for p in rope.points:
		if not (is_finite(p.x) and is_finite(p.y) and is_finite(p.z)):
			check(false, "a point is not finite")
			return
	check(true, "every point finite")


static func _bar(id: String, a: Vector2, b: Vector2, top_y: float, radius: float) -> Solid:
	var k := KindRecord.new()
	k.id = id
	k.shape = KindRecord.Shape.BAR
	k.rope = KindRecord.Rope.SLIP
	return Solid.along(id, k, "", a, b, top_y - 2.0 * radius, Vector2(radius, radius))
