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
