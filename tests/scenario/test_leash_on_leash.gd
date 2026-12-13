extends TestCase
## Leash on leash (backlog 23 and 23b, docs/specs/rope.md, Leash on leash),
## in the plaza: two pairs get a cross and one pair none; two dogs circling
## each other or sprinting round each other meet leashes without either
## ever passing through the other; and two dogs circling the centre lamp
## wind both leashes round it together, braided where they press on each
## other, then circling back unwind both. Circling each other does not
## braid: each leash wraps the other dog, and bodies are slip-only (15b).

const TIER := "full"  # run_tests.sh --fast skips this file

const PLAZA := "res://data/layouts/placa_del_sol.json"
const Y := 0.15  # the plaza's paving
## Two humans standing 8 m apart on open paving east of the centre lamp,
## their dogs orbiting each other halfway between.
const HUMAN_0 := Vector3(34.0, Y, 19.0)  # coord-ok: open paving
const HUMAN_1 := Vector3(42.0, Y, 19.0)  # coord-ok: open paving
const CENTER := Vector3(38.0, Y, 19.0)  # coord-ok: halfway
const ORBIT := 1.0  # m
const LAPS := 2
## The maypole: the centre lamp, the humans 4 m either side of it and their
## dogs circling it 1.2 m out for a little over two laps each way.
const LAMP := Vector3(32.0, Y, 22.0)  # coord-ok: lamp_centre
const MAYPOLE_HOME := Vector3(-4.0, 0.0, 0.0)
const MAYPOLE_DOG := Vector3(1.2, 0.0, 0.0)
const MAYPOLE_TICKS := 1000


func _world() -> SimWorld:
	var w := SimWorld.new(1, 2, LayoutFiles.load_layout(PLAZA, DataReader.new()))
	var homes: Array[Vector3] = [HUMAN_0, HUMAN_1]
	for i in 2:
		w.humans[i].start(homes[i], [] as Array[Vector3])  # stands still
		w.dogs[i].position = CENTER + Vector3(ORBIT if i == 1 else -ORBIT, 0.0, 0.0)
		w.reset_leash(i)
	return w


## Each dog's input to orbit CENTER at ORBIT, opposite each other;
## `sense` 1 or -1 picks the direction.
static func _orbit(w: SimWorld, sense: float) -> Array[InputFrame]:
	var out: Array[InputFrame] = []
	for d in w.dogs:
		var to := Vector2(d.position.x - CENTER.x, d.position.z - CENTER.z)
		var tangent := Vector2(-to.y, to.x).normalized() * sense
		var radial := to.normalized() * (ORBIT - to.length())
		out.append(InputFrame.make((tangent + radial * 2.0).limit_length(1.0)))
	return out


static func _angle(p: Vector3) -> float:
	return atan2(p.z - CENTER.z, p.x - CENTER.x)


func test_two_pairs_have_a_cross_and_one_pair_none() -> void:
	var street := LayoutFiles.load_layout("res://data/layouts/test_street.json", DataReader.new())
	check(SimWorld.new(1, 1, street).cross == null, "one pair alone: nothing to cross")
	check(SimWorld.new(1, 2, street).cross != null, "two pairs: their leashes meet")
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	check(SimWorld.new(1, 1, lay).cross != null, "plaza has NPC dog walkers to cross")


func test_dogs_circling_each_other_catch_and_never_pass_through() -> void:
	var w := _world()
	var touched := 0
	var swept := 0.0
	var last := _angle(w.dogs[0].position)
	var limit := roundi(30.0 * SimClock.HZ)
	while absf(swept) < LAPS * TAU and w.tick < limit:
		w.step(_orbit(w, 1.0))
		touched = maxi(touched, w.ropes[0].crossing)
		var now := _angle(w.dogs[0].position)
		swept += wrapf(now - last, -PI, PI)
		last = now
	check(w.tick < limit, "the laps end in time (%d ticks)" % w.tick)
	check(touched > 0, "the leashes met")
	check_eq(w.cross.slips, 0, "no leash passed through the other")


func _maypole() -> SimWorld:
	var w := SimWorld.new(1, 2, LayoutFiles.load_layout(PLAZA, DataReader.new()))
	var homes: Array[Vector3] = [LAMP + MAYPOLE_HOME, LAMP - MAYPOLE_HOME]
	for i in 2:
		w.humans[i].start(homes[i], [] as Array[Vector3])
		w.dogs[i].position = LAMP + (MAYPOLE_DOG if i == 1 else -MAYPOLE_DOG)
		w.reset_leash(i)
	return w


## Both dogs orbiting LAMP at MAYPOLE_DOG's distance, opposite each other.
static func _round_lamp(w: SimWorld, sense: float) -> Array[InputFrame]:
	var out: Array[InputFrame] = []
	for d in w.dogs:
		var to := Vector2(d.position.x - LAMP.x, d.position.z - LAMP.z)
		var tangent := Vector2(-to.y, to.x).normalized() * sense
		var radial := to.normalized() * (MAYPOLE_DOG.length() - to.length())
		out.append(InputFrame.make((tangent + radial * 2.0).limit_length(1.0)))
	return out


## Turns a leash makes round the lamp, dog to hand, touching the pole or
## lying on the other leash's coils.
static func _turns_round(rope: RopeSim) -> float:
	var total := 0.0
	for i in RopeSim.N - 1:
		var a := Vector2(rope.points[i].x - LAMP.x, rope.points[i].z - LAMP.z)
		var b := Vector2(rope.points[i + 1].x - LAMP.x, rope.points[i + 1].z - LAMP.z)
		total += wrapf(b.angle() - a.angle(), -PI, PI)
	return total / TAU


func test_a_maypole_winds_both_leashes_and_unwinds_them() -> void:
	var w := _maypole()
	var pressed := 0
	for _t in MAYPOLE_TICKS:
		w.step(_round_lamp(w, 1.0))
		pressed = maxi(pressed, w.ropes[0].crossing)
	for i in 2:
		var wound := absf(_turns_round(w.ropes[i]))
		check(wound > 1.5, "leash %d wound round the lamp (%.2f turns)" % [i, wound])
	check(pressed > 0, "the two leashes press on each other on the pole")
	var least: Array[float] = [INF, INF]
	for _t in MAYPOLE_TICKS:
		w.step(_round_lamp(w, -1.0))
		for i in 2:
			least[i] = minf(least[i], absf(_turns_round(w.ropes[i])))
	for i in 2:
		check(least[i] < 0.3, "leash %d unwound again (%.2f turns)" % [i, least[i]])
	check_eq(w.cross.slips, 0, "no leash passed through the other")


func test_a_sprinting_tangle_never_passes_through() -> void:
	var w := _world()
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	for _t in roundi(20.0 * SimClock.HZ):
		var inputs: Array[InputFrame] = []
		for d in w.dogs:
			var home := CENTER - d.position
			var wander := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
			var move := (wander + Vector2(home.x, home.z) * 0.4).limit_length(1.0)
			inputs.append(InputFrame.make(move, InputFrame.Act.SPRINT))
		w.step(inputs)
	check_eq(w.cross.slips, 0, "sprinting round each other for 20 s, no pass-through")
