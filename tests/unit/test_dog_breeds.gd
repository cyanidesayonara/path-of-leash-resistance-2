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
	check(v._dog_scales[0].is_equal_approx(Vector3.ONE), "mutt restores unit scale")
	v.set_breed("corgi")
	check(v._dog_scales[0].y < 0.85, "corgi is low-rider")
	check_eq(v._dog_upright[0], 1, "corgi has upright pointy ears")
	v.free()
