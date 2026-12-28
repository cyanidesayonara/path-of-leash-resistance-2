extends TestCase
## Gràcia's streets hung for its Festa Major (docs/specs/festa-de-gracia.md,
## The streets): each with a theme of its own, everything between the walls
## and over the heads, and only on the festival's walk.

const GRACIA := "res://data/layouts/gracia_loop.json"
const FESTA := "res://data/missions/festa_de_gracia.json"
const WALK := "res://data/missions/el_barri.json"


func test_each_street_has_a_theme_of_its_own() -> void:
	var lay := LayoutFiles.load_layout(GRACIA, DataReader.new())
	var got := FestaStreets.streets(lay)
	check(got.size() >= 5, "%d streets between houses" % got.size())
	var motifs: Dictionary[int, bool] = {}
	for s in got:
		motifs[s.theme] = true
		check(s.ground > 0.1, "%s stands on its paving" % s.rect)
	check_eq(motifs.size(), mini(got.size(), FestaShapes.Motif.size()), "no two alike")


func test_everything_hangs_between_the_walls_and_over_the_heads() -> void:
	var lay := LayoutFiles.load_layout(GRACIA, DataReader.new())
	var count := 0
	for s in FestaStreets.streets(lay):
		var things := FestaShapes.of(s.theme)
		var spots := FestaStreets.places(s, things.size(), ToyMesh.new())
		for t in things.size():
			var box := things[t].get_aabb()
			for at: Transform3D in spots[t]:
				count += 1
				var one := FestaStreets.frame_of(s) * at * box
				var flat := Rect2(one.position.x, one.position.z, one.size.x, one.size.z)
				for z: float in [flat.position.y, flat.end.y]:  # the walls beside it, there
					var walls := s.rect.grow(0.05)
					walls.position.x += s.aside(z - s.rect.get_center().y)
					check(walls.encloses(flat), "%s in %s" % [flat, walls])
				check(one.position.y > s.ground + 2.9, "%s is over the heads" % one)
	check(count > 400, "%d things hang" % count)
	var root := FestaStreets.build(lay, FestaStreets.material())
	check(root.get_child_count() >= 25, "and are drawn")
	root.free()


func test_the_streets_are_hung_for_the_festival_only() -> void:
	check(_hung(FESTA), "on the Festa's walk")
	check(not _hung(WALK), "not on an ordinary day")


func test_an_unknown_festival_is_refused() -> void:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(GRACIA, r)
	var doc := {
		"id": "x",
		"title": "X",
		"layout": GRACIA,
		"festival": "carnval",
		"goals": [{"id": "a", "kind": "scatter", "label": "A", "count": 1}],
	}
	Mission.from_dict(doc, lay, "x", r)
	check(" ".join(r.errors).contains("unknown festival carnval"), "%s" % [r.errors])


## Whether the streets are hung on the walk at `path`.
func _hung(path: String) -> bool:
	var got := MissionFiles.load_mission(path, DataReader.new())
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(1, 1, lay)
	w.start_mission(m)
	var root := Node3D.new()
	var v := FestaView.open(root, w, lay, null) as FestaView
	var there := v != null and v.get_child_count() == 1
	root.free()
	return there
