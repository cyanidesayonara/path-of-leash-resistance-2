extends TestCase
## Leash on leash (backlog 23, docs/specs/rope.md, Leash on leash), in the
## plaza: two pairs get a cross and one pair none, and two dogs circling
## each other or sprinting round each other meet leashes without either
## ever passing through the other. A circling twist does not hold: the
## crossing slides off over a dog's back (bodies are slip-only), as
## tests/unit/test_rope_cross.gd and the spec say.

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
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	check(SimWorld.new(1, 1, lay).cross == null, "one pair: nothing to cross")
	check(SimWorld.new(1, 2, lay).cross != null, "two pairs: their leashes meet")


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
