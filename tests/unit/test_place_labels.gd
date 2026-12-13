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
		"Travessera de Gracia",
		"identifies Travessera de Gracia"
	)
	check_eq(
		labels.nearest_label(Vector3(65.0, 0.0, 278.0)),
		"Placa de la Vila de Gracia",
		"identifies Placa de la Vila"
	)
	check_eq(
		labels.nearest_label(Vector3(115.0, 0.0, 270.0)),
		"Carrer de la Virtut",
		"identifies Carrer de la Virtut"
	)
	labels.free()


func test_overview_scales_labels_for_high_altitude_readability() -> void:
	var lay := LayoutFiles.load_layout(GRACIA, DataReader.new())
	var labels := PlaceLabels.new()
	labels.bind(lay, true)
	labels.update(1.0)
	check(labels._labels.size() >= 11, "created 3D labels")
	for lbl in labels._labels:
		var world_h := lbl.pixel_size * float(lbl.font_size)
		check(world_h >= 5.0, "overview label >= 5 m tall for 280 m altitude (got %.2f)" % world_h)
		check(lbl.no_depth_test, "overview label draws cleanly over roofs")
		check(lbl.position.y >= 16.0, "overview label sits above rooftops")
	labels.update(0.0)
	check(not labels._labels[0].no_depth_test, "play view restores depth test")
	labels.free()
