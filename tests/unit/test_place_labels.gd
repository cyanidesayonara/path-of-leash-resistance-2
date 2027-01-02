extends TestCase
## Plaza and street labels (PlaceLabels), so that the zoomed-out view says
## where Plaça de la Vila, Sol, Diamant, Virreina, Revolució and Travessera are.

const GRACIA := "res://data/layouts/gracia_loop.json"
const FOV := CameraRig.FOV_DEG
const FRONT := 60.0  # m, for the barri's own name
const NAMED: Array[String] = ["gracia_loop", "gotic"]  # every square and street is


func test_gracia_labels_cover_all_five_plazas_and_streets() -> void:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(GRACIA, r)
	check_eq(r.errors, [] as Array[String], "gracia_loop loads")
	var labels := PlaceLabels.new()
	labels.bind(lay, true)
	check(labels.places.size() >= 11, "5 plazas + 6 streets labeled (%d)" % labels.places.size())
	labels.free()


func _gracia() -> Layout:
	return _layout("gracia_loop")


func _layout(id: String) -> Layout:
	return LayoutFiles.load_layout("res://data/layouts/%s.json" % id, DataReader.new())


func test_a_name_is_split_into_what_it_is_and_what_it_is_called() -> void:
	var said: Dictionary[String, String] = {
		"Plaça de la Vila de Gràcia": "PLAÇA DE LA|VILA DE GRÀCIA",
		"Plaça del Sol": "PLAÇA DEL|SOL",
		"Carrer de l'Or": "CARRER DE|L'OR",
		"Carrer d'Asturies": "CARRER|D'ASTURIES",
		"Mirador": "|MIRADOR",
		"Torre de Sant Sebastià": "TORRE DE|SANT SEBASTIÀ",
		"Temple d'August": "TEMPLE|D'AUGUST",
	}
	for label in said:
		check_eq("|".join(Plaque.split(label)), said[label], label)


func test_no_name_floats_in_the_air_in_play() -> void:
	var labels := PlaceLabels.new()
	labels.bind(_gracia(), true)
	labels.update(0.0)
	check_eq(labels.pins.size(), labels.places.size(), "a plate each for the zoomed-out view")
	for pin in labels.pins:
		check(not pin.visible, "%s is down" % pin.name)
	check(labels.find_children("*", "Label3D", true, false).is_empty(), "and no loose text")
	labels.free()


func test_plates_come_up_in_the_zoomed_out_view() -> void:
	var labels := PlaceLabels.new()
	labels.bind(_gracia(), true)
	labels.update(1.0, 0.5)
	for pin in labels.pins:
		check(pin.visible and is_equal_approx(pin.scale.y, 1.0), "%s is up" % pin.name)
		check_near(pin.rotation.y, 0.5, 0.001, "and faces the camera")
	labels.update(0.0)
	check(not labels.pins[0].visible, "and goes down again")
	labels.free()


func test_no_plate_hides_another_in_the_zoomed_out_view() -> void:
	for file in DirAccess.get_files_at("res://data/layouts"):
		var id := file.get_basename()
		var lay := _layout(id)
		var labels := PlaceLabels.new()
		labels.bind(lay, true)
		if labels.pins.is_empty():
			labels.free()
			continue
		var yaw := BarriAround.of(lay.style, DataReader.new()).from_yaw
		var to := Overview.pose(lay.world_bounds, lay.ground_y, yaw, FOV, FRONT)
		labels.arrange(to[0], to[1], FOV)
		labels.update(1.0, yaw, to[0])
		var seen := 0
		for i in labels.pins.size():
			seen += int(labels.pins[i].visible)
			var label: String = labels.places[i]["label"]
			var square := PlaceLabels.is_square(label)
			check(labels.pins[i].visible or not square, "%s: %s is up" % [id, label])
		if id in NAMED:
			check(seen >= 10, "%s: %d plates are up" % [id, seen])
		var taken := PinSpots.arrange(labels._spots, to[0], to[1], FOV)
		check_eq(taken.size(), seen, "%s: each has a spot" % id)
		for a in taken.size():
			check(taken[a].is_finite(), "%s: and room for it" % id)
			for b in a:
				check(not taken[a].intersects(taken[b]), "%s: two plates in one place" % id)
		labels.free()
