extends TestCase
## The barris that have grown (decision 55): each as big as every barri is to
## be, and its third walk goes by what is new.

const SIZE := 240.0  # m
const NEAR := 26.0  # m from the third walk: in sight of it
const FLIGHT := 90.0  # m the pigeons may fly on: a goal can ask for them twice
const PASSES := {
	"gotic": ["place_bisbe", "place_temple", "place_seu"],
	"barceloneta": ["place_borbo", "place_palau", "place_moll", "place_torre", "place_font"],
	"park_guell": ["place_portic", "place_larrard", "place_viaducte", "place_dragon"],
}


func test_grown_barris_are_about_one_size() -> void:
	for id: String in PASSES:
		var size := _layout(id).world_bounds.size
		check(minf(size.x, size.y) >= SIZE, "%s: %.0f x %.0f m" % [id, size.x, size.y])


func test_the_third_walk_passes_the_new_sights() -> void:
	for id: String in PASSES:
		var layout := _layout(id)
		var walk := layout.route("far")
		var places: Array = PASSES[id]
		for place: String in places:
			var at := layout.anchor(place)
			var best := INF
			for i in range(1, walk.size()):
				var close := Geometry3D.get_closest_point_to_segment(at, walk[i - 1], walk[i])
				best = minf(best, close.distance_to(at))
			check(best <= NEAR, "%s: the walk passes %s: %.0f m" % [id, place, best])


func test_the_pigeons_stay_round_their_squares() -> void:
	for id: String in PASSES:
		var spots := PigeonSim.spots_of(_layout(id))
		var most := 0.0
		for a in spots:
			for b in spots:
				most = maxf(most, a.distance_to(b))
		check(most <= FLIGHT, "%s: they fly on up to %.0f m" % [id, most])


func _layout(id: String) -> Layout:
	return LayoutFiles.load_layout("res://data/layouts/%s.json" % id, DataReader.new())
