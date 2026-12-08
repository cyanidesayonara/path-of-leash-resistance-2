extends TestCase
## The leash hand (docs/specs/leash.md, promise 1): it follows the leash round
## the body and stays on the human's side of whatever stands at its height.


## Review of PR 15: a radial push out of a post put the hand on its far side.
func test_the_hand_stops_short_of_a_post_it_is_aimed_at() -> void:
	var post := _solid(
		"lamppost", KindRecord.Shape.POLE, KindRecord.Rope.WRAP, Vector3(0.04, 2.25, 0.04)
	)
	var obs := RopeObstacles.from_solids([post])
	for yaw: float in [0.0, 0.3, -0.3]:
		var h := _human_at(
			Vector3(-HumanSim.RADIUS - 0.04, 0.0, 0.0),
			Vector3(1.0, 0.0, 0.0).rotated(Vector3.UP, yaw)
		)
		h.fit_hand(obs)
		# From the body's axis to the hand, the arm never passes through the post.
		var hand := h.hand()
		var a := Vector2(h.position.x, h.position.z)
		var b := Vector2(hand.x, hand.z)
		var gap := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, a, b).length()
		check(
			gap >= 0.04 + RopeSim.CLEARANCE - 1e-6,
			"yaw %.1f: the hand stops short of the post (%.3f m from its axis)" % [yaw, gap]
		)
	# Aimed straight at it, the hand stops on the near side.
	var h0 := _human_at(Vector3(-HumanSim.RADIUS - 0.04, 0.0, 0.0), Vector3(1.0, 0.0, 0.0))
	h0.fit_hand(obs)
	check(h0.hand().x < 0.0, "hand on the human's side of the post (x %.3f)" % h0.hand().x)


## Review of PR 15: a fence thinner than the hand's reach let it through.
func test_the_hand_stops_short_of_a_thin_fence() -> void:
	var fence := _solid(
		"rail_fence", KindRecord.Shape.BOX, KindRecord.Rope.SNAG, Vector3(0.04, 0.6, 2.0)
	)
	var obs := RopeObstacles.from_solids([fence])
	var h := _human_at(Vector3(-HumanSim.RADIUS - 0.04, 0.0, 0.0), Vector3(1.0, 0.0, 0.0))
	h.fit_hand(obs)
	var hand := h.hand()
	check(
		hand.x <= -0.04 - RopeSim.CLEARANCE + 1e-6,
		"hand on the human's side of the fence (x %.3f)" % hand.x
	)


func test_the_hand_reaches_out_in_the_open() -> void:
	var h := _human_at(Vector3.ZERO, Vector3(0.0, 0.0, 1.0))
	h.fit_hand(RopeObstacles.new())
	check_vec_near(
		h.hand_off, Vector3(0.0, 0.0, HumanSim.HAND_OUT), 1e-6, "held out its full reach"
	)


## A leash wound round the waist unwinds: the hand goes round after it by
## the whole sweep, not the short way to where the leash leaves.
func test_the_hand_unwinds_a_leash_wound_round_the_body() -> void:
	var h := _human_at(Vector3.ZERO, Vector3(1.0, 0.0, 0.0))
	var pts := PackedVector3Array()
	# Out to 3 m on -x, in to the body, a turn and a quarter round it at the
	# waist, ending at the hand on +x: the leash leaves a half turn from the
	# hand the short way, two and a half the way it is wound.
	pts.append(Vector3(-3.0, 0.5, 0.0))
	pts.append(Vector3(-1.0, 0.9, 0.0))
	for k in range(7):
		var a := TAU * 1.25 * (1.0 - float(k) / 6.0)
		pts.append(Vector3(cos(a), 0.0, sin(a)) * 0.4 + Vector3(0.0, 0.9, 0.0))
	pts.append(h.hand())
	var before := RopeWrap.from_end(pts, Vector2.ZERO, 0.5, 0.3)
	var turned := 0.0
	var last := h.hand_dir
	for _t in 120:
		h.follow_leash(pts, SimClock.DT)
		turned += Vector2(last.x, last.z).angle_to(Vector2(h.hand_dir.x, h.hand_dir.z))
		last = h.hand_dir
	check(absf(before) > 0.5, "the setup winds the leash (%.2f turns)" % before)
	check(
		signf(turned) == signf(before) and absf(turned) > TAU,
		"the hand went round the way the leash winds (%.2f rad for %.2f turns)" % [turned, before]
	)


static func _solid(
	id: String, shape: KindRecord.Shape, rope: KindRecord.Rope, half: Vector3
) -> Solid:
	var k := KindRecord.new()
	k.id = id
	k.shape = shape
	k.rope = rope
	return Solid.make(id, k, "", Vector3(0.0, half.y, 0.0), half)


static func _human_at(at: Vector3, toward: Vector3) -> HumanSim:
	var h := HumanSim.new()
	h.start(at, [] as Array[Vector3])
	h.hand_dir = toward.normalized()
	h.hand_off = h.hand_dir * HumanSim.HAND_OUT
	return h
