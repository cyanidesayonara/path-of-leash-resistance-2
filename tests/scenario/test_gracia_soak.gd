extends TestCase
## Short soak on the Gracia five-plaza loop (backlog 29, docs/specs/gracia.md):
## seeded random play with all soak invariants held every tick.

const TIER := "full"

const GRACIA := "res://data/layouts/gracia_loop.json"
const SECONDS := 25.0


func test_gracia_short_soak_holds_every_invariant() -> void:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(GRACIA, r)
	check_eq(r.errors, [] as Array[String], "gracia_loop loads")
	var s := Soak.new(1, 1, SECONDS)
	s.run(lay, "gracia_loop")
	check_eq(s.breaches, [] as Array[String], "no soak breaches on gracia_loop")


func test_human_walks_the_five_plaza_loop_to_its_end() -> void:
	var lay := LayoutFiles.load_layout(GRACIA, DataReader.new())
	var w := SimWorld.new(1, 1, lay)
	w.ropes.clear()
	w.autopilots[0].enabled = false  # route walkability only, without autopilot stops/drifts
	var route := lay.route("route")
	check(route.size() >= 10, "loop has waypoints through all five plazas")
	var length := 0.0
	for i in range(1, route.size()):
		length += Vector2(route[i].x - route[i - 1].x, route[i].z - route[i - 1].z).length()
	var ticks := ceili(length / HumanSim.WALK_SPEED * SimClock.HZ) + 120
	for _t in ticks:
		w.step([InputFrame.make(Vector2.ZERO)])
		if w.humans[0].arrived:
			break
	check(w.humans[0].arrived, "human walked the entire five-plaza loop")
