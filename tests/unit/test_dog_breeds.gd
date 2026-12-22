extends TestCase
## Five Barcelona dog breeds / coats (B key / --dog=): mutt, corgi, galgo,
## bichon, podenco. Pure visual swap, zero sim changes.


func test_breed_switcher_cycles_all_five_breeds() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/test_street.json", DataReader.new())
	var w := SimWorld.new(1, 1, lay)
	var v := CapsuleView.new()
	v.bind(w)
	check_eq(v.breed_name, "mutt", "starts as mutt")
	check_eq(v.cycle_breed(), "corgi", "cycles to corgi")
	check_eq(v.cycle_breed(), "galgo", "cycles to galgo")
	check_eq(v.cycle_breed(), "bichon", "cycles to bichon")
	check_eq(v.cycle_breed(), "podenco", "cycles to podenco")
	check_eq(v.cycle_breed(), "mutt", "wraps back to mutt")
	var mutt := v._dogs[0].trunk.position.y
	v.set_breed("corgi")
	check(v._dogs[0].trunk.position.y < mutt * 0.85, "a corgi rides low")
	v.free()


func test_coop_dog_breeds_cycle_independently() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/placa_del_sol.json", DataReader.new())
	var w := SimWorld.new(1, 2, lay)
	var v := CapsuleView.new()
	v.bind(w)
	v.set_breed("mutt", 0)
	v.set_breed("bichon", 1)
	check_eq(v.cycle_breed(1), "podenco", "P2 cycles from bichon to podenco")
	check_eq(v.breed_names[0], "mutt", "P1 stays mutt when P2 cycles")
	check_eq(v.cycle_breed(0), "corgi", "P1 cycles independently to corgi")
	check_eq(v.breed_names[1], "podenco", "P2 stays podenco when P1 cycles")
	v.free()
