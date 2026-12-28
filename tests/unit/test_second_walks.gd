extends TestCase
## Each barri's third walk (backlog 61): drawn through streets its first
## walk never takes, so most of it is new ground.
## Each barri's second walk (backlog 59, docs/specs/missions.md, Second
## walks): its first walk run backwards, from where that one ends to where
## it starts, so every leg is a street the first walk proved clear.

const BACKS: Array[String] = [
	"gotic_back",
	"park_guell_back",
	"sagrada_back",
	"eixample_back",
	"montjuic_back",
	"tibidabo_back",
	"collserola_back",
	"raval_back",
	"poblenou_back",
	"badalona_back",
	"santa_coloma_back",
	"sant_adria_back",
	"sitges_back",
	"tarragona_back",
	"barceloneta_back",
]

const FARS: Array[String] = [
	"gotic_far",
	"park_guell_far",
	"sagrada_far",
	"eixample_far",
	"montjuic_far",
	"tibidabo_far",
	"collserola_far",
	"raval_far",
	"poblenou_far",
	"badalona_far",
	"santa_coloma_far",
	"sant_adria_far",
	"sitges_far",
	"tarragona_far",
	"barceloneta_far",
]
## A metre of the third walk is new ground when it is this far from every
## leg of the first.
const NEW_GROUND := 8.0


func test_every_second_walk_runs_its_first_backwards() -> void:
	var net := Progression.load_network()
	for id in BACKS:
		var path := "res://data/missions/%s.json" % id
		var r := DataReader.new()
		var got := MissionFiles.load_mission(path, r)
		check_eq(r.errors, [] as Array[String], "%s loads" % id)
		if not r.errors.is_empty():
			continue
		var m: Mission = got[0]
		var layout: Layout = got[1]
		var first := layout.route("route")
		var back := m.route
		var end: Vector3 = first[first.size() - 1]
		var last: Vector3 = back[back.size() - 1]
		var home := last.is_equal_approx(layout.anchor("spawn_human"))
		var corners := back.size() - 1 if home else back.size()
		check_eq(corners, first.size() - 1, "%s: the first walk's corners but its last" % id)
		check(m.start_human.is_equal_approx(end), "%s starts where the first ends" % id)
		check(home or last.is_equal_approx(first[0]), "%s ends home or at its first corner" % id)
		for i in corners:
			var want: Vector3 = first[first.size() - 2 - i]
			check(back[i].is_equal_approx(want), "%s corner %d is the first's reversed" % [id, i])
		check(m.goals.size() >= 6, "%s has six goals or more" % id)
		check_eq(m.cracks, 2, "%s breaks the phone at two cracks (decision 37)" % id)
		var at := net.station_of(path)
		check(at != "", "%s is one of a barri's walks" % id)
		var core: Array[String] = net.barris[at]["core"] if at != "" else []
		check(not core.has(path), "%s is not core: the stamp rule is unchanged" % id)
		check(MissionMenu.WALKS.any(func(w: Dictionary) -> bool: return w["path"] == path), id)


func test_every_third_walk_is_mostly_new_ground() -> void:
	var net := Progression.load_network()
	for id in FARS:
		var path := "res://data/missions/%s.json" % id
		var r := DataReader.new()
		var got := MissionFiles.load_mission(path, r)
		check_eq(r.errors, [] as Array[String], "%s loads" % id)
		if not r.errors.is_empty():
			continue
		var m: Mission = got[0]
		var layout: Layout = got[1]
		var first: Array[Vector3] = [layout.anchor("spawn_human")]
		first.append_array(layout.route("route"))
		var far: Array[Vector3] = [m.start_human]
		far.append_array(m.route)
		var metres := 0
		var fresh := 0
		for i in far.size() - 1:
			var steps := maxi(1, floori(far[i].distance_to(far[i + 1])))
			for k in steps:
				var p := far[i].lerp(far[i + 1], float(k) / steps)
				metres += 1
				fresh += 1 if _off(first, p) > NEW_GROUND else 0
		check(fresh * 2 > metres, "%s: %d of %d m new ground" % [id, fresh, metres])
		check(m.goals.size() >= 6, "%s has six goals or more" % id)
		check_eq(m.cracks, 2, "%s breaks the phone at two cracks (decision 37)" % id)
		var at := net.station_of(path)
		check(at != "", "%s is one of a barri's walks" % id)
		var core: Array[String] = net.barris[at]["core"] if at != "" else []
		check(not core.has(path), "%s is not core" % id)
		check(MissionMenu.WALKS.any(func(w: Dictionary) -> bool: return w["path"] == path), id)


static func _off(route: Array[Vector3], p: Vector3) -> float:
	var best := INF
	var q := Vector2(p.x, p.z)
	for i in route.size() - 1:
		var a := Vector2(route[i].x, route[i].z)
		var b := Vector2(route[i + 1].x, route[i + 1].z)
		best = minf(best, q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b)))
	return best
