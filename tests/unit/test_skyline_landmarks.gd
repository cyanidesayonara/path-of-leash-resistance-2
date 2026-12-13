extends TestCase
## Distant Barcelona skyline landmarks (docs/WORLD_MAP.md Principle 5):
## Tibidabo/Collserola, Sagrada Familia, Torre Glories, Montjuic & the sea.


func test_skyline_places_four_landmark_groups_outside_bounds() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/gracia_loop.json", DataReader.new())
	var sky := SkylineLandmarks.new()
	sky.bind(lay)
	check_eq(sky.landmark_count, 4, "Tibidabo, Sagrada Familia, Torre Glories, Montjuic/Sea")
	for child in sky.get_children():
		var n: Node3D = child
		var p := Vector2(n.position.x, n.position.z)
		check(not lay.world_bounds.has_point(p), "%s sits outside world_bounds" % n.name)
	sky.free()
