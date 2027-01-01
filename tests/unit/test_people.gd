extends TestCase
## CrowdSim alone (docs/specs/people.md): routes from layout, ping-pong
## patrol, body cylinders for rope clearance, NPC walker leashes, 20 walkers,
## and determinism.

const PLAZA := "res://data/layouts/placa_del_sol.json"
const GRACIA := "res://data/layouts/gracia_loop.json"


func _layout() -> Layout:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(PLAZA, r)
	check_eq(r.errors, [] as Array[String], "plaza loads")
	return lay


func test_plaza_routes_spawn_pedestrians_and_dog_walkers() -> void:
	var lay := _layout()
	var defs := CrowdSim.routes_of(lay)
	check(defs.size() >= 3, "at least three crowd routes on the plaza")
	var c := CrowdSim.new(defs)
	check(c.size() >= 4, "at least four walkers spawned")
	check(c.ropes.size() >= 1, "at least one NPC dog walker with a leash")


func test_walkers_patrol_ping_pong_and_expose_bodies() -> void:
	var rt: Array[Vector3] = [Vector3(0.0, 0.15, 0.0), Vector3(6.0, 0.15, 0.0)]
	var c := CrowdSim.new([{"walker": true, "route": rt, "count": 1}])
	var obs := RopeObstacles.new()
	var bodies: Array[Vector4] = []
	c.append_bodies(bodies)
	check_eq(bodies.size(), 2, "dog walker exposes human + NPC dog bodies")
	var x0 := c.pos[0].x
	for _t in roundi(2.0 * SimClock.HZ):
		c.step(SimClock.DT)
		c.step_ropes(obs, bodies)
	check(c.pos[0].x > x0 + 1.5, "walker moved east")
	# Continue past end so it turns around.
	for _t in roundi(2.0 * SimClock.HZ):
		c.step(SimClock.DT)
		c.step_ropes(obs, bodies)
	check_eq(c.dir[0], -1, "walker reversed at route end")
	check(c.ropes[0].length > 0.5, "NPC dog walker leash is active")


func test_twenty_walkers_are_deterministic_and_in_hash() -> void:
	var rt: Array[Vector3] = [Vector3(10.0, 0.15, 20.0), Vector3(40.0, 0.15, 20.0)]
	var a := CrowdSim.new([{"walker": false, "route": rt, "count": 20}])
	var b := CrowdSim.new([{"walker": false, "route": rt, "count": 20}])
	check_eq(a.size(), 20, "twenty walkers spawned")
	for _t in 240:
		a.step(SimClock.DT)
		b.step(SimClock.DT)
	var ba := StreamPeerBuffer.new()
	var bb := StreamPeerBuffer.new()
	a.write_state(ba)
	b.write_state(bb)
	check_eq(ba.data_array, bb.data_array, "twenty walkers step identically")


func test_a_leash_nobody_is_near_hangs_between_its_ends() -> void:
	var w := SimWorld.new(1, 1, LayoutFiles.load_layout(GRACIA, DataReader.new()))
	var c := w.crowd
	check(c.ropes.size() > 0, "somebody walks a dog")
	var dogs: Array[DogSim] = [DogSim.new()]
	var who := c.pos[c.rope_owner[0]]
	for far: bool in [true, false]:
		dogs[0].position = who + Vector3(CrowdSim.AFAR + 5.0 if far else 5.0, 0.0, 0.0)
		for i in 30:
			c.step_ropes(w.rope_obstacles, [], dogs)
			var rope := c.ropes[0]
			for p in rope.points:
				check(p.y > -0.05 and p.distance_to(who) < 4.0, "the leash is by them: %s" % p)
			check(rope.stretch < 1.2, "and does not snap tight when somebody comes")
