extends TestCase
## Animated Barcelona Metro ride transition (docs/WORLD_MAP.md Principle 2).


func test_metro_ride_maps_barri_lines_and_arrives() -> void:
	var barc := MetroRide.destination_for("res://data/missions/barceloneta_walk.json")
	check_eq(barc["line"], "L4", "Barceloneta rides L4")
	check_eq(barc["stop"], "Barceloneta", "Barceloneta stop name")
	var gracia := MetroRide.destination_for("res://data/missions/first_walk.json")
	check_eq(gracia["line"], "L3", "Gràcia rides L3")
	var ride := MetroRide.new()
	var got: Array[String] = []
	ride.arrived.connect(func(p: String) -> void: got.append(p))
	ride.start_ride("res://data/missions/barceloneta_walk.json")
	check(ride.riding and ride.visible, "ride starts visible")
	ride.step_ride(1.0)
	check(ride.riding and got.is_empty(), "still riding mid-tunnel")
	ride.step_ride(2.0)
	check(not ride.riding and not ride.visible, "arrives after RIDE_SECONDS")
	check_eq(
		got,
		["res://data/missions/barceloneta_walk.json"] as Array[String],
		"emits target mission path on arrival"
	)
	ride.free()
