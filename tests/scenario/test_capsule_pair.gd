extends TestCase
## The capsule pair on the test street: the dog goes where the actions say
## and stops at what the registry calls solid; the human walks the route.
## Bodies only: the leash is taken off (the rope's own tests are
## test_rope_pair.gd).

const STREET := "res://data/layouts/test_street.json"
const SIDEWALK_Y := 0.15


func test_dog_runs_right_at_her_top_speed() -> void:
	var w := _world(1)
	var start := w.dogs[0].position
	_drive(w, Vector2.RIGHT, 0, 2.0)
	var d := w.dogs[0]
	# Ramp to top speed takes SPEED / ACCEL; that part covers half the distance.
	var ramp := DogSim.SPEED / DogSim.ACCEL
	var expected := DogSim.SPEED * (2.0 - ramp * 0.5)
	check_near(d.position.x - start.x, expected, 0.02, "distance after 2 s")
	check_near(d.position.z, start.z, 1e-9, "no drift sideways")
	check_near(d.velocity.length(), DogSim.SPEED, 1e-6, "at top speed")


func test_sprint_and_plant() -> void:
	var w := _world(1)
	_drive(w, Vector2.RIGHT, InputFrame.Act.SPRINT, 1.0)
	check_near(w.dogs[0].velocity.length(), DogSim.SPEED * DogSim.TURBO_MULT, 1e-6, "sprinting")
	var at := w.dogs[0].position
	_drive(w, Vector2.RIGHT, InputFrame.Act.PLANT, 0.5)
	check_vec_near(w.dogs[0].position, at, 1e-9, "planted dog does not move")


func test_a_lamppost_stops_her() -> void:
	var w := _world(1)
	var lamp := _solid(w, "lamp_s1")
	w.dogs[0].position = Vector3(lamp.center.x - 4.0, SIDEWALK_Y, lamp.center.z)
	_drive(w, Vector2.RIGHT, 0, 3.0)
	var stop := lamp.center.x - lamp.radius() - DogSim.RADIUS
	check_near(w.dogs[0].position.x, stop, 0.01, "against the pole")


func test_a_building_stops_her_and_she_slides_along_it() -> void:
	var w := _world(1)
	w.dogs[0].position = Vector3(15.0, SIDEWALK_Y, -4.5)
	_drive(w, Vector2(0.6, -0.8), 0, 3.0)
	var d := w.dogs[0]
	check_near(d.position.z, -6.0 + DogSim.RADIUS, 0.01, "against the north facade")
	check(d.position.x > 18.0, "slid east along it (x %.2f)" % d.position.x)


func test_curbs_raise_and_lower_her() -> void:
	var w := _world(1)
	check_near(w.dogs[0].position.y, SIDEWALK_Y, 1e-6, "starts on the sidewalk")
	_drive(w, Vector2.UP, 0, 1.0)  # -z, onto the road
	check_near(w.dogs[0].position.y, 0.0, 1e-6, "down on the road")
	_drive(w, Vector2.DOWN, 0, 1.2)
	check_near(w.dogs[0].position.y, SIDEWALK_Y, 1e-6, "back up the curb")


func test_human_walks_the_route_to_its_end() -> void:
	var lay := LayoutFiles.load_layout(STREET, DataReader.new())
	var w := SimWorld.new(3, 1, lay)
	w.ropes.clear()
	w.autopilots[0].enabled = false
	var h := w.humans[0]
	var route := lay.route("route")
	check_eq(route.size(), 5, "five route points")
	var length := 0.0
	for i in range(1, route.size()):
		length += Vector2(route[i].x - route[i - 1].x, route[i].z - route[i - 1].z).length()
	var ticks := ceili(length / HumanSim.WALK_SPEED * SimClock.HZ) + 2
	for _t in ticks:
		w.step([InputFrame.make(Vector2.ZERO)])
	check(h.arrived, "arrived after %d ticks" % ticks)
	check_vec_near(h.position, route[-1], 1e-6, "at the last route point")


func test_two_pairs_start_apart() -> void:
	var w := _world(2)
	check_eq(w.humans.size(), 2, "a human per pair")
	check_near(w.dogs[1].position.x - w.dogs[0].position.x, 1.5, 1e-9, "dogs apart")


func test_the_street_session_is_deterministic() -> void:
	var a := _world(2)
	var b := _world(2)
	for t in 2400:
		var m := Vector2.from_angle(t * 0.01)
		var inputs: Array[InputFrame] = [InputFrame.make(m), InputFrame.make(-m, 1)]
		a.step(inputs)
		b.step(inputs)
	check_eq(a.state_hash(), b.state_hash(), "same inputs, same world")


func _solid(w: SimWorld, id: String) -> Solid:
	for s in w.solids:
		if s.id == id:
			return s
	return null


func _world(players: int) -> SimWorld:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(STREET, r)
	check_eq(r.errors, [] as Array[String], "layout loads")
	var w := SimWorld.new(1, players, lay)
	w.ropes.clear()
	return w


func _drive(w: SimWorld, move: Vector2, bits: int, seconds: float) -> void:
	for _t in roundi(seconds * SimClock.HZ):
		var inputs: Array[InputFrame] = []
		for _p in w.dogs.size():
			inputs.append(InputFrame.make(move, bits))
		w.step(inputs)
