class_name RopeCap
extends RefCounted
## The leash's stretch cap (docs/specs/rope.md): holds both ends within reach
## using effective masses, stepping each body in small strides so climbing a
## stair never skips a step.

## A dog whose cap move a solid takes back past this share loses her speed:
## circling the bollard her leash winds on, she would wind it past its cap.
const HOLD_KEPT := 0.5
## A cap move shorter than this can say nothing of a solid: 50 m out a
## single-precision position keeps about 4 micrometers, so a move of one
## rounds away and read as taken back whole, which took the dog's speed every
## few steps of a hard pull (backlog 19b, the `pull_far` scenario: pulled
## back 1 m in four seconds). 1 mm stays hundreds of steps of rounding clear.
const HOLD_MIN := 0.001  # m
## The cap can take a body several steps up a stair in one tick, and feet that
## skip a step end up under the rest of them: so it goes no further at once.
const STRIDE := 0.3  # m


## Holds both ends of `rope` within reach using `tug`'s effective masses.
static func hold(
	dog: DogSim, human: HumanSim, rope: RopeSim, tug: TugSim, whirl: WhirlSim, grid: SolidGrid
) -> void:
	var over := RopeEnds.over_cap(rope)
	if over <= 0.0:
		return
	# On the ground plane (RopeEnds.cap): bodies stand on their own floors.
	# Each end takes at most its reach (RopeEnds.reach), and a body its move
	# pushes into a solid (a dog against the bollard her leash wraps) takes
	# less: what one end cannot take goes to the other, so the cap holds
	# unless both ends are pinned (found by the soak, docs/specs/soak.md).
	# Whirling or flung, the human takes it all first: the dog is the anchor
	# the human swings from, and the whirl closes its orbit again (WhirlSim).
	# Were it the dog, each lap would reel her in by the orbit's swing in rope
	# length, faster than she can run it back, and a fling away from her would
	# drag her after it (PR 15 playtest: pulled back to the post).
	# Riding over a snag box (RopeSim.lift) the rope's path grows by the box's
	# height at once: the human takes that too, or the release would pull
	# back the dog it frees.
	var first_human := whirl.is_active() or rope.lift > 0.0
	var share := (
		0.0 if first_human or dog.immovable() else RopeEnds.cap_share(tug.dog_mass, tug.human_mass)
	)
	var reach_d := RopeEnds.reach(rope, 0)
	var want_d := minf(over * share, reach_d)
	var got_d := move_body(dog, null, RopeEnds.cap_end(rope, 0, want_d), want_d, grid)
	var want_h := minf(over - got_d, RopeEnds.reach(rope, 1))
	var got_h := move_body(null, human, RopeEnds.cap_end(rope, 1, want_h), want_h, grid)
	# An anchor stays put: what a flung human or lifted rope cannot take, the
	# rope slides off (let_go), never the dog. While whirling, a dog sprinting
	# away still meets the cap once the orbiting human cannot absorb the stretch.
	var anchor := whirl.state == WhirlSim.State.FLUNG or rope.lift > 0.0 or dog.immovable()
	var more := 0.0 if anchor else minf(over - got_d - got_h, reach_d - want_d)
	if more > 0.0:
		got_d += move_body(dog, null, RopeEnds.cap_end(rope, 0, more), more, grid)
	# What neither end could take is stretch the grips hold between them: the
	# tension is past what friction holds, so next step the rope slides.
	rope.let_go = over - got_d - got_h > RopeSim.LET_GO_OVER


## Moves one body (the dog or the human) by `move`, collides it, and returns
## how much of `by` the move still takes off the rope after the collision.
static func move_body(
	dog: DogSim, human: HumanSim, move: Vector3, by: float, grid: SolidGrid
) -> float:
	var m2 := move.length_squared()
	if m2 < 1e-12:
		return 0.0
	var before := dog.position if dog != null else human.position
	var strides := maxi(ceili(sqrt(m2) / STRIDE), 1)
	for _i in strides:
		if dog != null:
			dog.position += move / strides
			dog.collide(grid)
		else:
			human.position += move / strides
			human.collide(grid)
	var after := dog.position if dog != null else human.position
	var moved := Vector3(after.x - before.x, 0.0, after.z - before.z)
	var kept := clampf(moved.dot(move) / m2, 0.0, 1.0)
	if dog != null and kept < HOLD_KEPT and m2 >= HOLD_MIN * HOLD_MIN:
		# Pinned by the leash against what it winds on, she goes no further.
		dog.velocity = Vector3.ZERO
	return by * kept
