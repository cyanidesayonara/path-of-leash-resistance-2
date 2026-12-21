extends TestCase
## Each barri's second walk (backlog 59, docs/specs/missions.md, Second
## walks): its first walk run backwards, from where that one ends to where
## it starts, so every leg is a street the first walk proved clear.

const BACKS: Array[String] = [
	"gotic_back",
	"park_guell_back",
	"sagrada_back",
	"eixample_back",
	"montjuic_back",
	"barceloneta_back",
]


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
