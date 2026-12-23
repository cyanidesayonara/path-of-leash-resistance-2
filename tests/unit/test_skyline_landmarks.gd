extends TestCase
## Distant Barcelona skyline landmarks (docs/WORLD_MAP.md Principle 5):
## Tibidabo/Collserola, Sagrada Família, Torre Glories, Montjuïc & the sea.


func test_skyline_places_four_landmark_groups_outside_bounds() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/gracia_loop.json", DataReader.new())
	var sky := SkylineLandmarks.new()
	sky.bind(lay)
	check_eq(sky.landmark_count, 4, "Tibidabo, Sagrada Família, Torre Glories, Montjuic/Sea")
	check_eq(sky.dropped_parts, 0, "every silhouette triangulates")
	for child in sky.get_children():
		var n: Node3D = child
		var p := Vector2(n.position.x, n.position.z)
		check(not lay.world_bounds.has_point(p), "%s sits outside world_bounds" % n.name)
	sky.free()


func test_landmarks_stay_visible_near_small_plaza_bounds() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/placa_del_sol.json", DataReader.new())
	var sky := SkylineLandmarks.new()
	sky.bind(lay)
	var center := lay.world_bounds.get_center()
	for child in sky.get_children():
		var n: Node3D = child
		var p := Vector2(n.position.x, n.position.z)
		check(not lay.world_bounds.has_point(p), "%s outside placa_del_sol" % n.name)
		var dist := p.distance_to(center)
		check(dist <= 90.0, "%s close enough to see in V overview (dist=%.1f m)" % [n.name, dist])
	sky.free()
