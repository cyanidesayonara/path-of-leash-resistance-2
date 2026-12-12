extends TestCase
## The pigeons (docs/specs/pigeons.md): pecking, what bursts the flock, where
## it flies, and that it lands. The flock alone, with stand-in bodies.

const SPOT_A := Vector3(0.0, 0.0, 0.0)
const SPOT_NEAR := Vector3(10.0, 0.0, 0.0)
const SPOT_FAR := Vector3(-20.0, 0.0, 0.0)
const DT := 1.0 / 120.0
const FAR_AWAY := Vector3(100.0, 0.0, 100.0)


func test_pecking_stays_inside_the_spread() -> void:
	var f := _flock()
	var dogs := _dog(FAR_AWAY, Vector3.ZERO)
	var humans: Array[HumanSim] = []
	for _t in 120 * 30:
		f.step(dogs, humans, DT)
	check_eq(f.state, PigeonSim.State.PECKING, "still pecking with nobody near")
	for b in f.birds:
		check(
			_flat(b, SPOT_A) <= PigeonSim.SPREAD + PigeonSim.HOP + 1e-6, "inside the spread: %s" % b
		)


func test_a_trot_bursts_it_from_inside_three_meters() -> void:
	var f := _flock()
	var trot := Vector3(DogSim.SPEED, 0.0, 0.0)
	var humans: Array[HumanSim] = []
	var nearest := _nearest_to(f, Vector3(-1000.0, 0.0, 0.0))
	var outside := nearest + Vector3(-PigeonSim.STARTLE_RADIUS - 0.2, 0.0, 0.0)
	f.step(_dog(outside, trot), humans, DT)
	check_eq(f.bursts, 0, "a trot from outside 3 m leaves it")
	var inside := nearest + Vector3(-PigeonSim.STARTLE_RADIUS + 0.2, 0.0, 0.0)
	f.step(_dog(inside, trot), humans, DT)
	check_eq(f.bursts, 1, "a trot inside 3 m bursts it")
	check_eq(f.state, PigeonSim.State.FLYING, "flying")


func test_a_creep_gets_to_one_meter() -> void:
	var f := _flock()
	var creep := Vector3(PigeonSim.STARTLE_SPEED * 0.5, 0.0, 0.0)
	var humans: Array[HumanSim] = []
	var nearest := _nearest_to(f, Vector3(-1000.0, 0.0, 0.0))
	f.step(_dog(nearest + Vector3(-1.2, 0.0, 0.0), creep), humans, DT)
	check_eq(f.bursts, 0, "a creep at 1.2 m leaves it")
	f.step(_dog(nearest + Vector3(-0.8, 0.0, 0.0), creep), humans, DT)
	check_eq(f.bursts, 1, "a creep at 0.8 m bursts it")


func test_a_human_walking_into_it_bursts_it() -> void:
	var f := _flock()
	var dogs := _dog(FAR_AWAY, Vector3.ZERO)
	var h := HumanSim.new()
	var nearest := _nearest_to(f, Vector3(-1000.0, 0.0, 0.0))
	h.position = nearest + Vector3(-PigeonSim.HUMAN_PANIC_RADIUS - 0.2, 0.0, 0.0)
	var humans: Array[HumanSim] = [h]
	f.step(dogs, humans, DT)
	check_eq(f.bursts, 0, "a human outside 1.2 m leaves it")
	h.position = nearest + Vector3(-PigeonSim.HUMAN_PANIC_RADIUS + 0.2, 0.0, 0.0)
	f.step(dogs, humans, DT)
	check_eq(f.bursts, 1, "a human inside 1.2 m bursts it")


func test_it_flies_to_the_spot_farthest_from_everyone_and_lands() -> void:
	var f := _flock()
	# The far spot has a human on it: the near one is farther from everyone.
	var h := HumanSim.new()
	h.position = SPOT_FAR
	var humans: Array[HumanSim] = [h]
	var dogs := _dog(SPOT_A + Vector3(-1.0, 0.0, 0.0), Vector3(DogSim.SPEED, 0.0, 0.0))
	f.step(dogs, humans, DT)
	check_eq(f.spot, 1, "the spot away from the dog and the human")
	var peak := 0.0
	var flight := maxf(PigeonSim.FLY_MIN, 10.0 / PigeonSim.FLY_SPEED)
	var ticks := ceili((flight + PigeonSim.LAUNCH_SPREAD) / DT) + 2
	var still := _dog(SPOT_A + Vector3(-1.0, 0.0, 0.0), Vector3.ZERO)
	for _t in ticks:
		f.step(still, humans, DT)
		for b in f.birds:
			peak = maxf(peak, b.y)
	check_eq(f.state, PigeonSim.State.PECKING, "landed")
	check(peak > PigeonSim.PEAK_BASE, "flew up in an arc (peak %.2f m)" % peak)
	for b in f.birds:
		check(_flat(b, SPOT_NEAR) <= PigeonSim.SPREAD + 1e-6, "landed in the new spread: %s" % b)
		check_near(b.y, SPOT_NEAR.y, 1e-6, "on the ground")


func test_one_spot_circles_back() -> void:
	var spots: Array[Vector3] = [SPOT_A]
	var f := PigeonSim.new(spots, SimRng.for_system(3, "pigeons"))
	var humans: Array[HumanSim] = []
	f.step(_dog(SPOT_A, Vector3.ZERO), humans, DT)
	check_eq(f.bursts, 1, "burst")
	check_eq(f.spot, 0, "the same spot")


func test_same_seed_same_flock() -> void:
	var a := _flock()
	var b := _flock()
	var humans: Array[HumanSim] = []
	for t in 120 * 10:
		var at := Vector3(-6.0 + t * 0.01, 0.0, 0.0)
		var dogs := _dog(at, Vector3(1.2, 0.0, 0.0))
		a.step(dogs, humans, DT)
		b.step(dogs, humans, DT)
	check(a.bursts > 0, "the walk burst it")
	var ha := StreamPeerBuffer.new()
	var hb := StreamPeerBuffer.new()
	a.write_state(ha)
	b.write_state(hb)
	check(ha.data_array == hb.data_array, "the same state")


func _flock() -> PigeonSim:
	var spots: Array[Vector3] = [SPOT_A, SPOT_NEAR, SPOT_FAR]
	return PigeonSim.new(spots, SimRng.for_system(7, "pigeons"))


func _dog(at: Vector3, vel: Vector3) -> Array[DogSim]:
	var d := DogSim.new()
	d.position = at
	d.velocity = vel
	var out: Array[DogSim] = [d]
	return out


## The bird nearest to `from`.
func _nearest_to(f: PigeonSim, from: Vector3) -> Vector3:
	var best := f.birds[0]
	for b in f.birds:
		if _flat(b, from) < _flat(best, from):
			best = b
	return best


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
