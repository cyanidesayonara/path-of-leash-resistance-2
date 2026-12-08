extends TestCase
## Whirl and fling in the street (docs/specs/whirl.md): wrapping a lamppost and
## pulling taut whirls the human around it, flings them off, frees the coil,
## and replays deterministically.

const STREET := "res://data/layouts/test_street.json"
const SIDEWALK_Y := 0.15
const LAP_RADIUS := 1.0


func test_wrapping_a_lamppost_and_pulling_taut_whirls_and_flings_the_human() -> void:
	var w := _world(1)
	var lamp := _solid(w, "lamp_s1")
	var c := Vector3(lamp.center.x, SIDEWALK_Y, lamp.center.z)
	var h := w.humans[0]
	h.start(Vector3(c.x - 3.0, SIDEWALK_Y, c.z + 1.0), [] as Array[Vector3])
	w.dogs[0].position = c + Vector3(0.0, 0.0, LAP_RADIUS)
	w.ropes[0].reset(w.dogs[0].collar(), h.hand())
	# Dog runs 1.5 laps round lamp_s1, then pulls straight east.
	var swept := 0.0
	var last := atan2(w.dogs[0].position.z - c.z, w.dogs[0].position.x - c.x)
	var saw_whirl := false
	var saw_flung := false
	var fling_start := Vector3.ZERO
	var fling_end := Vector3.ZERO
	for _t in roundi(10.0 * SimClock.HZ):
		var move := Vector2(1.0, 0.0)
		if absf(swept) < TAU * 1.5 and not saw_whirl:
			var to := w.dogs[0].position - c
			var tangent := Vector2(-to.z, to.x).normalized()
			var radial := (
				Vector2(to.x, to.z).normalized() * (LAP_RADIUS - Vector2(to.x, to.z).length())
			)
			move = (tangent + radial * 2.0).limit_length(1.0)
		w.step([InputFrame.make(move)])
		var now := atan2(w.dogs[0].position.z - c.z, w.dogs[0].position.x - c.x)
		swept += wrapf(now - last, -PI, PI)
		last = now
		var st := w.whirls[0].state
		if st == WhirlSim.State.WHIRLING:
			saw_whirl = true
		elif st == WhirlSim.State.FLUNG and not saw_flung:
			saw_flung = true
			fling_start = h.position
		elif st == WhirlSim.State.COOLDOWN and saw_flung:
			fling_end = h.position
			break
	check(saw_whirl, "human whirled around the lamppost")
	check(saw_flung, "human was flung off the lamppost")
	var slid := Vector2(fling_end.x - fling_start.x, fling_end.z - fling_start.z).length()
	check(slid > 1.0, "human slid %.2f m on fling" % slid)
	check(
		absf(w.ropes[0].static_winding) < 0.25,
		"coil cleared after fling (%.2f turns)" % w.ropes[0].static_winding
	)


func test_whirl_and_fling_replays_to_the_same_hash() -> void:
	var lay := LayoutFiles.load_layout(STREET, DataReader.new())
	var replay := Replay.new()
	replay.world_seed = 17
	replay.players = 1
	replay.layout_id = "test_street"
	var w := SimWorld.new(replay.world_seed, replay.players, lay)
	var lamp := lay.solid("lamp_s1")
	var c := Vector3(lamp.center.x, SIDEWALK_Y, lamp.center.z)
	var saw_whirl := false
	var saw_flung := false
	var swept := 0.0
	var last := atan2(w.dogs[0].position.z - c.z, w.dogs[0].position.x - c.x)
	for _t in roundi(12.0 * SimClock.HZ):
		var move := Vector2(1.0, 0.0)
		if absf(swept) < TAU * 1.5 and not saw_whirl:
			var to := w.dogs[0].position - c
			var flat := Vector2(to.x, to.z)
			move = (
				(
					Vector2(-to.z, to.x).normalized()
					+ flat.normalized() * (LAP_RADIUS - flat.length())
				)
				. limit_length(1.0)
			)
		var inputs: Array[InputFrame] = [InputFrame.make(move)]
		replay.record(inputs)
		w.step(inputs)
		replay.maybe_checkpoint(w)
		var now := atan2(w.dogs[0].position.z - c.z, w.dogs[0].position.x - c.x)
		swept += wrapf(now - last, -PI, PI)
		last = now
		if w.whirls[0].state == WhirlSim.State.WHIRLING:
			saw_whirl = true
		elif w.whirls[0].state == WhirlSim.State.FLUNG:
			saw_flung = true
	check(saw_whirl and saw_flung, "replay exercised both whirl and fling")
	var back := Replay.from_bytes(replay.to_bytes())
	var again := SimWorld.new(back.world_seed, back.players, lay)
	check_eq(back.verify(again), -1, "every checkpoint matches")
	check_eq(again.state_hash(), w.state_hash(), "identical world after whirl and fling replay")


## Playtest of PR 12: "way too easy to do even accidentally". A dog that
## loops a lamppost while her human walks on, then stands or trots after
## them, pulls the coil taut by the human's walk, not her own: no whirl.
## The long loop with a trot winds and pulls past every threshold but the
## strain gate: the test shows that gate is what holds it.
func test_looping_a_lamppost_in_passing_does_not_whirl() -> void:
	for laps: float in [0.75, 1.0, 1.5, 2.5]:
		for trot: float in [0.0, 1.0]:
			var w := _world(1)
			var lamp := _solid(w, "lamp_s1")
			var c := Vector3(lamp.center.x, SIDEWALK_Y, lamp.center.z)
			var h := w.humans[0]
			var walk: Array[Vector3] = [Vector3(c.x + 20.0, SIDEWALK_Y, c.z + 1.0)]
			h.start(Vector3(c.x - 3.0, SIDEWALK_Y, c.z + 1.0), walk)
			var dog := w.dogs[0]
			dog.position = c + Vector3(0.0, 0.0, 0.8)
			w.ropes[0].reset(dog.collar(), h.hand())
			var swept := 0.0
			var last := atan2(dog.position.z - c.z, dog.position.x - c.x)
			var looping := true
			var whirled := false
			var ungated := 0.0
			var ungated_most := 0.0
			for _t in roundi(8.0 * SimClock.HZ):
				var to := dog.position - c
				var flat := Vector2(to.x, to.z)
				var move: Vector2
				looping = looping and absf(swept) < TAU * laps
				if looping:
					move = (
						(
							Vector2(-to.z, to.x).normalized()
							+ flat.normalized() * (0.8 - flat.length()) * 2.0
						)
						. limit_length(1.0)
					)
				else:
					var after := h.position - dog.position
					move = Vector2(after.x, after.z).normalized() * trot
				w.step([InputFrame.make(move)])
				var now := atan2(dog.position.z - c.z, dog.position.x - c.x)
				swept += wrapf(now - last, -PI, PI)
				last = now
				# WhirlSim's arm timer as it would run without the strain gate.
				var rope := w.ropes[0]
				var turns := maxf(absf(rope.nearest_pole_coil) / TAU, absf(rope.static_winding))
				var bar := WhirlSim.ARM_TENSION if ungated <= 0.0 else WhirlSim.ARM_TENSION_HOLD
				if turns >= WhirlSim.ARM_TURNS and w.tugs[0].tension >= bar:
					ungated += SimClock.DT
				else:
					ungated = maxf(0.0, ungated - SimClock.DT)
				ungated_most = maxf(ungated_most, ungated)
				whirled = whirled or w.whirls[0].state != WhirlSim.State.IDLE
			check(not whirled, "%.2f laps, trot %.1f: no whirl" % [laps, trot])
			if laps > 2.0 and trot > 0.0:
				check(
					ungated_most >= WhirlSim.ARM_TIME,
					"2.5 laps and a trot would arm without the strain gate (%.2f s)" % ungated_most
				)


## The other side of the gate: a lap and a half round lamp_s1, the human
## standing, then pulling straight out from the post arms the whirl soon
## after the leash comes taut, and so does a pull away east.
func test_a_wrap_and_a_pull_away_whirls_promptly() -> void:
	for pull: String in ["out", "east"]:
		var w := _world(1)
		var lamp := _solid(w, "lamp_s1")
		var c := Vector3(lamp.center.x, SIDEWALK_Y, lamp.center.z)
		var h := w.humans[0]
		h.start(Vector3(c.x - 3.0, SIDEWALK_Y, c.z + 1.0), [] as Array[Vector3])
		var dog := w.dogs[0]
		dog.position = c + Vector3(0.0, 0.0, LAP_RADIUS)
		w.ropes[0].reset(dog.collar(), h.hand())
		var swept := 0.0
		var last := atan2(dog.position.z - c.z, dog.position.x - c.x)
		var lap_end := -1
		var armed := -1
		for t in roundi(6.0 * SimClock.HZ):
			var to := dog.position - c
			var flat := Vector2(to.x, to.z)
			var move := flat.normalized() if pull == "out" else Vector2(1.0, 0.0)
			if lap_end < 0 and absf(swept) < TAU * 1.5:
				move = (
					(
						Vector2(-to.z, to.x).normalized()
						+ flat.normalized() * (LAP_RADIUS - flat.length()) * 2.0
					)
					. limit_length(1.0)
				)
			elif lap_end < 0:
				lap_end = t
			w.step([InputFrame.make(move)])
			var now := atan2(dog.position.z - c.z, dog.position.x - c.x)
			swept += wrapf(now - last, -PI, PI)
			last = now
			if w.whirls[0].state == WhirlSim.State.WHIRLING:
				armed = t
				break
		check(armed >= 0, "pull %s: whirled" % pull)
		# ARM_TIME held, after the pull takes the slack up (about 0.3 s).
		var after := float(armed - lap_end) * SimClock.DT
		check(
			after <= WhirlSim.ARM_TIME + 0.5, "pull %s: armed %.2f s after the lap" % [pull, after]
		)


## Soak seed 42, one pair, tick 5124: flung while the dog stood against the
## bollard her leash wrapped, the cap gave the dog most of its move, the
## bollard took it back, and the rope stayed at 1.2-1.3 times its reel.
func test_a_flung_human_is_held_by_the_leash_when_the_dog_is_pinned() -> void:
	var w := _world(1)
	var b := _solid(w, "bollard_1")
	var c := Vector2(b.center.x, b.center.z)
	var h := w.humans[0]
	var dog := w.dogs[0]
	dog.position = Vector3(c.x + 0.42, SIDEWALK_Y, c.y)
	h.start(Vector3(c.x - 4.0, SIDEWALK_Y, c.y - 0.6), [] as Array[Vector3])
	h.facing = Vector3.LEFT
	var rope := w.ropes[0]
	rope.reset(dog.collar(), h.hand())
	# A turn and a quarter round the bollard from her collar, then to the hand.
	var coil := 10
	var hug := b.half.x + RopeSim.CLEARANCE
	for k in range(1, coil + 1):
		var a := -TAU * 1.25 * float(k) / coil
		rope.points[k] = Vector3(c.x + cos(a) * hug, 0.5, c.y + sin(a) * hug)
	var from := rope.points[coil]
	for k in range(coil + 1, RopeSim.N):
		rope.points[k] = from.lerp(h.hand(), float(k - coil) / (RopeSim.N - 1 - coil))
	rope.prev = rope.points.duplicate()
	var whirl := w.whirls[0]
	whirl.state = WhirlSim.State.FLUNG
	whirl.fling_vel = Vector3.LEFT * WhirlSim.FLING_MAX
	var cap := RopeSim.REST * (RopeSim.STRETCH_CAP + Soak.STRETCH_TOL)
	var over := 0
	var longest := 0
	for _t in roundi(0.5 * SimClock.HZ):
		w.step([InputFrame.make(Vector2.ZERO)])
		over = over + 1 if rope.length > cap else 0
		longest = maxi(longest, over)
	check(longest <= Soak.OVERSTRETCH_TICKS, "over the cap at most 0.1 s (%d ticks)" % longest)


func test_a_dog_the_cap_pins_against_a_bollard_loses_her_speed() -> void:
	var w := _world(1)
	var b := _solid(w, "bollard_1")
	var dog := w.dogs[0]
	dog.position = Vector3(b.center.x + 0.42, SIDEWALK_Y, b.center.z)
	dog.collide(w.solids)
	dog.velocity = Vector3(0.0, 0.0, 2.0)
	var into := Vector3.LEFT * 0.2
	var got := w._cap_body(dog, null, into, 0.2)
	check(got < 0.2 * SimWorld.CAP_HOLD_KEPT, "the bollard takes the move back (%.3f)" % got)
	check(dog.velocity.length() < 1e-6, "she circles it no further")
	dog.velocity = Vector3(0.0, 0.0, 2.0)
	got = w._cap_body(dog, null, Vector3.RIGHT * 0.2, 0.2)
	check(absf(got - 0.2) < 1e-6, "a free move takes it all (%.3f)" % got)
	check(dog.velocity.length() > 1.9, "and keeps her speed")


func _solid(w: SimWorld, id: String) -> Solid:
	for s in w.solids:
		if s.id == id:
			return s
	return null


func _world(players: int) -> SimWorld:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(STREET, r)
	check_eq(r.errors, [] as Array[String], "layout loads")
	return SimWorld.new(1, players, lay)
