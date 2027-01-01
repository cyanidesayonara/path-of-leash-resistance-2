extends TestCase
## Plaza and street labels (PlaceLabels + PlaceBanner) so players always know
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


func test_every_squares_name_lies_on_open_paving() -> void:
	for file in DirAccess.get_files_at("res://data/layouts"):
		var id := file.get_basename()
		var lay := _layout(id)
		var labels := PlaceLabels.new()
		labels.bind(lay, true)
		for p in labels.places:
			var laid: MeshInstance3D = labels.get_node_or_null("Inlay_%s" % p["id"])
			var label: String = p["label"]
			if id in NAMED and label.begins_with("Pla"):
				check(laid != null, "%s is laid in its square" % label)
			if laid != null:
				_lies_open(lay, laid, label)
		labels.free()


func _lies_open(lay: Layout, laid: MeshInstance3D, label: String) -> void:
	var box := laid.mesh.get_aabb()
	var from := laid.position + box.position
	var room := Rect2(from.x, from.z, box.size.x, box.size.z)
	for s in lay.solids:
		if s.kind.shape == KindRecord.Shape.GROUND or not is_zero_approx(s.yaw):
			continue
		var over := Rect2(s.center.x - s.half.x, s.center.z - s.half.z, s.half.x * 2, s.half.z * 2)
		check(not over.intersects(room), "%s: nothing stands on it (%s)" % [label, s.kind.id])


func test_every_streets_name_is_on_its_corner_houses() -> void:
	for file in DirAccess.get_files_at("res://data/layouts"):
		var id := file.get_basename()
		var lay := _layout(id)
		for p in PlaceLabels.places_of(lay):
			if p["is_plaza"]:
				continue
			var at: Vector3 = p["pos"]
			var corners := PlaceLabels.corners_of(lay, GreyboxBuilder.load_style(lay), at)
			if id in NAMED:
				check(corners.size() >= 2, "%s: on two corners (%d)" % [p["label"], corners.size()])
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
		var box := AABB(-s.half, s.half * 2.0)
		var turn := Transform3D(Basis(Vector3.UP, s.yaw), s.center).affine_inverse()
		if box.has_point(turn * before):
			return false
		held = held or box.has_point(turn * behind)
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


## Seen from behind, through a house that has faded, a plate's letters were
## there without it and mirrored (backlog 93).
func test_a_wall_plates_letters_are_only_faces() -> void:
	var plain := Plaque.painted(Color.WHITE)
	var plate := Plaque.strip("Carrer dels Àngels", 0.3, plain, plain)
	var a := plate.mesh.surface_get_arrays(1)
	var nor: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var order: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var fronts := 0
	for k in order:
		fronts += int(nor[k].z > 0.5)
	check_eq(fronts, order.size(), "nothing but faces, out from the wall")
	check(fronts > 100, "and they are all there from the front: %d" % fronts)
