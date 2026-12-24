extends TestCase
## A mountaintop barri (docs/specs/tibidabo.md, Hilltop): slopes instead of a
## tabletop, falling away from the edge everywhere, the city far below, and no
## treetop between a walker at the balustrade and the view.


func _sky(name: String) -> SkylineLandmarks:
	var sky := SkylineLandmarks.new()
	sky.bind(LayoutFiles.load_layout("res://data/layouts/%s.json" % name, DataReader.new()))
	return sky


func test_only_a_hilltop_gets_slopes_and_a_city() -> void:
	var sky := _sky("tibidabo")
	check(sky.has_node("Hilltop/Slopes"), "slopes")
	check(sky.has_node("Hilltop/City"), "a city below")
	check_eq(sky.landmark_count, 4, "the four landmark groups")
	check_eq(sky.dropped_parts, 0, "every silhouette triangulates")
	sky.free()
	var flat := _sky("montjuic")
	check(not flat.has_node("Hilltop"), "none under a flat barri")
	flat.free()
	for name: String in ["tibidabo", "montjuic"]:
		var lay := LayoutFiles.load_layout("res://data/layouts/%s.json" % name, DataReader.new())
		var built := GreyboxBuilder.build(lay)
		var plinth := built.find_child("*Plinth*", true, false) != null
		check_eq(plinth, name == "montjuic", "%s and its tabletop" % name)
		built.free()


func test_the_slopes_fall_away_and_face_up() -> void:
	var sky := _sky("tibidabo")
	var hill: Hilltop = sky.get_node("Hilltop")
	var slopes: MeshInstance3D = hill.get_node("Slopes")
	var arrays := slopes.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var up := 0
	var highest := -INF
	for i in points.size():
		highest = maxf(highest, points[i].y)
		up += 1 if normals[i].y > 0.0 else 0
	check(highest < 0.15, "nothing of it is above the paving (%.2f)" % highest)
	check(up > points.size() * 0.98, "it is seen from above (%d of %d)" % [up, points.size()])
	var city: MeshInstance3D = hill.get_node("City")
	check(city.position.y < -Hilltop.CITY_DEPTH + 1.0, "the city is far below")
	sky.free()


func test_the_view_south_is_clear() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/tibidabo.json", DataReader.new())
	var hill := Hilltop.new()
	hill.bind(lay)
	var edge := Hilltop.edge_of(lay)
	var pines: MultiMeshInstance3D = hill.get_node("Pines")
	var mm := pines.multimesh
	check(mm.visible_instance_count > Hilltop.PINES * 0.8, "a wood of them")
	for i in mm.visible_instance_count:
		var at := mm.get_instance_transform(i)
		if at.origin.z > edge.end.y:
			var top := at.origin.y + at.basis.get_scale().y
			check(top < lay.ground_y, "pine %d stays under the balustrade (%.1f)" % [i, top])
	hill.free()
