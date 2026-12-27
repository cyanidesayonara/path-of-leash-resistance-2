extends TestCase
## Plaza and street labels (PlaceLabels + PlaceBanner) so players always know
## where Plaça de la Vila, Sol, Diamant, Virreina, Revolució and Travessera are.

const GRACIA := "res://data/layouts/gracia_loop.json"


func test_gracia_labels_cover_all_five_plazas_and_streets() -> void:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(GRACIA, r)
	check_eq(r.errors, [] as Array[String], "gracia_loop loads")
	var labels := PlaceLabels.new()
	labels.bind(lay, true)
	check(labels.places.size() >= 11, "5 plazas + 6 streets labeled (%d)" % labels.places.size())
	check_eq(
		labels.nearest_label(Vector3(120.0, 0.0, 314.0)),
		"Travessera de Gràcia",
		"identifies Travessera de Gràcia"
	)
	check_eq(
		labels.nearest_label(Vector3(65.0, 0.0, 278.0)),
		"Plaça de la Vila de Gràcia",
		"identifies Plaça de la Vila"
	)
	check_eq(
		labels.nearest_label(Vector3(115.0, 0.0, 270.0)),
		"Carrer de la Virtut",
		"identifies Carrer de la Virtut"
	)
	labels.free()


func _gracia() -> Layout:
	return LayoutFiles.load_layout(GRACIA, DataReader.new())


func test_a_name_is_split_into_what_it_is_and_what_it_is_called() -> void:
	var said: Dictionary[String, String] = {
		"Plaça de la Vila de Gràcia": "PLAÇA DE LA|VILA DE GRÀCIA",
		"Plaça del Sol": "PLAÇA DEL|SOL",
		"Carrer de l'Or": "CARRER DE|L'OR",
		"Carrer d'Asturies": "CARRER|D'ASTURIES",
		"Mirador": "|MIRADOR",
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


func test_every_squares_name_lies_on_open_paving() -> void:
	var lay := _gracia()
	var labels := PlaceLabels.new()
	labels.bind(lay, true)
	for p in labels.places:
		if not p["is_plaza"]:
			continue
		var laid: MeshInstance3D = labels.get_node_or_null("Inlay_%s" % p["id"])
		check(laid != null, "%s is laid in its square" % p["label"])
		if laid == null:
			continue
		var box := laid.mesh.get_aabb()
		var room := Rect2(
			laid.position.x + box.position.x,
			laid.position.z + box.position.z,
			box.size.x,
			box.size.z
		)
		for s in lay.solids:
			if s.kind.shape == KindRecord.Shape.GROUND or not is_zero_approx(s.yaw):
				continue
			var over := Rect2(
				s.center.x - s.half.x, s.center.z - s.half.z, s.half.x * 2, s.half.z * 2
			)
			check(
				not over.intersects(room), "%s: nothing stands on it (%s)" % [p["label"], s.kind.id]
			)
	labels.free()


func test_every_streets_name_is_on_its_corner_houses() -> void:
	var lay := _gracia()
	for p in PlaceLabels.places_of(lay):
		if p["is_plaza"]:
			continue
		var at: Vector3 = p["pos"]
		var corners := PlaceLabels.corners_of(lay, GreyboxBuilder.load_style(lay), at)
		check(corners.size() >= 2, "%s: on two corners or more (%d)" % [p["label"], corners.size()])
		for c in corners:
			check(_on_a_house(lay, c), "%s: on a wall at %s" % [p["label"], c.origin])


## Whether there is a house right behind `c`, and none right before it.
func _on_a_house(lay: Layout, c: Transform3D) -> bool:
	var behind := c * Vector3(1.0, 0.0, -0.4)
	var before := c * Vector3(1.0, 0.0, 0.4)
	var held := false
	for s in lay.solids:
		if s.kind.id != "building":
			continue
		var box := AABB(s.center - s.half, s.half * 2.0)
		if box.has_point(before):
			return false
		held = held or box.has_point(behind)
	return held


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
