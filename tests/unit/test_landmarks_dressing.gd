extends TestCase
## Sculpted Barcelona landmark dressing: Placa Reial fountain, Sagrada Familia
## basilica spires, and Park Guell Trencadis mosaic benches.


func test_sculpted_fountain_spires_and_trencadis_benches() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/gotic.json", DataReader.new())
	var built := GreyboxBuilder.build(lay)
	var fountain_children := 0
	for c in built.get_children():
		if c.has_meta(GreyboxBuilder.META) and c.get_meta(GreyboxBuilder.META) == "reial_fountain":
			fountain_children = c.get_child_count()
	check(
		fountain_children >= 5, "Placa Reial fountain: basin solid, water, stem, bowl and collider"
	)
	built.free()
	var cache: Dictionary[String, Material] = {}
	var basilica := Solid.new()
	basilica.id = "basilica_temple"
	basilica.half = Vector3(18.0, 10.0, 18.0)
	var bnode := Node3D.new()
	BarcelonaLandmarks.dress_basilica_spires(bnode, basilica, cache)
	check(bnode.get_child_count() >= 10, "Basilica dressed with 5 soaring spires & finials")
	bnode.free()
	var bench := Solid.new()
	bench.id = "trencadis_bench_1"
	bench.half = Vector3(0.9, 0.42, 0.3)
	var tnode := Node3D.new()
	BarcelonaLandmarks.dress_trencadis_bench(tnode, bench, cache)
	check(tnode.get_child_count() >= 4, "Trencadis bench dressed with mosaic tiles")
	tnode.free()
