extends TestCase
## The cars of the road (docs/specs/street-life.md, Cars): they stop for whoever and
## whatever is in their way, go on when it is gone, and nobody walks through one.

const ROAD: Array[Vector3] = [Vector3(-60, 0, 0), Vector3(60, 0, 0)]
const EIXAMPLE := "res://data/layouts/eixample.json"


func test_it_stops_for_a_dog_and_goes_on() -> void:
	var w := _world()
	var cars := _one_car(w, 20.0)
	w.dogs[0].position = Vector3.ZERO
	w.humans[0].position = Vector3(0, 0, 6)
	_drive(w, cars, 6.0)
	check_near(cars.speed[0], 0.0, 1e-6, "it stands")
	var gap := -cars.pos[0].x - CarSim.LENGTH
	check(gap > 0.6 and gap < 3.0, "%.1f m from her" % gap)
	w.dogs[0].position = Vector3(0, 0, 6)
	_drive(w, cars, 3.0)
	check(cars.speed[0] > 3.0, "and goes on")


func test_it_sees_somebody_step_out() -> void:
	var w := _world()
	var cars := _one_car(w, 12.0)
	w.humans[0].position = Vector3(0, 0, 2.4)
	w.humans[0].velocity = Vector3(0, 0, -1.6)
	w.dogs[0].position = Vector3(0, 0, 8)
	_drive(w, cars, 3.0)
	check_near(cars.speed[0], 0.0, 1e-6, "before they are in the road")
	w.humans[0].velocity = Vector3.ZERO
	_drive(w, cars, 2.0)
	check(cars.speed[0] > 2.0, "somebody who only stands at the curb stops nobody")


func test_a_leash_over_the_road_holds_it() -> void:
	var w := _world()
	var cars := _one_car(w, 20.0)
	w.dogs[0].position = Vector3(0, 0, -2.5)
	w.humans[0].position = Vector3(0, 0, 2.5)
	w.reset_leash(0)
	_drive(w, cars, 6.0)
	check_near(cars.speed[0], 0.0, 1e-6, "it waits for the leash")
	check(cars.pos[0].x < -CarSim.LENGTH, "on its own side of it")


func test_nobody_walks_through_one() -> void:
	var w := _world()
	var cars := _one_car(w, 20.0)
	cars.held[0] = 1
	cars.speed[0] = 0.0
	var at := cars.pos[0]
	for k in 24:
		var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 24)
		w.dogs[0].position = at + way * 0.4
		cars.step(w, 0.0)
		var off := w.dogs[0].position - at
		var aside := absf(off.z) >= CarSim.WIDE + DogSim.RADIUS - 1e-4
		var past := absf(off.x) > CarSim.SPINE
		check(aside or past, "pushed out of it, not to %s" % off)


func test_two_cars_never_wait_for_each_other() -> void:
	var w := SimWorld.new(1, 1, LayoutFiles.load_layout(EIXAMPLE, DataReader.new()))
	var cars := w.riders.cars
	check(cars != null and cars.size() > 8, "there is traffic on the Passeig")
	w.dogs[0].position = Vector3(90, 0.15, 75)
	w.humans[0].position = Vector3(92, 0.15, 75)
	var stood := PackedFloat32Array()
	stood.resize(cars.size())
	var longest := 0.0
	for _k in 120 * 120:
		cars.step(w, SimClock.DT)
		for i in cars.size():
			stood[i] = stood[i] + SimClock.DT if cars.speed[i] < 0.1 else 0.0
			longest = maxf(longest, stood[i])
			for j in i:
				var apart := cars.pos[i].distance_to(cars.pos[j])
				if apart < CarSim.WIDE * 2.0 and cars.outside(i) < 1.0:
					check(false, "%d and %d are in one place at %s" % [i, j, cars.pos[i]])
					return
	check(longest < 30.0, "nobody waits for ever (%.0f s)" % longest)


func test_what_is_drawn_is_as_large_as_what_is_bumped_into() -> void:
	var cache: Dictionary[String, Material] = {}
	for body: int in CarSim.Body.values():
		var box := CarMesh.build(body, Color.WHITE, cache).get_aabb()
		check(box.size.x <= CarSim.LENGTH * 2.0 + 0.25, "as long")
		check(box.size.z <= CarSim.WIDE * 2.0 + 0.25, "and as wide")
		check_near(box.position.y, 0.0, 0.03, "on its wheels")


func _world() -> SimWorld:
	var bare := Layout.new()
	bare.anchors["spawn_dog"] = Vector3(0, 0, 8)
	bare.anchors["spawn_human"] = Vector3(0, 0, 6)
	return SimWorld.new(1, 1, bare)


func _one_car(w: SimWorld, before: float) -> CarSim:
	var cars := CarSim.new([PackedVector3Array(ROAD)] as Array[PackedVector3Array], 0.01)
	cars.seg[0] = 0
	cars.along[0] = CarSim.OUT + 60.0 - before
	cars.pos[0] = Vector3(-before, 0, 0)
	w.reset_leash(0)
	return cars


func _drive(w: SimWorld, cars: CarSim, seconds: float) -> void:
	for _k in roundi(seconds * SimClock.HZ):
		cars.step(w, SimClock.DT)
