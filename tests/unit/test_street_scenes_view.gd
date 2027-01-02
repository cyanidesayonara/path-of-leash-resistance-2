extends TestCase
## Who is in the small scenes (docs/specs/street-scenes.md, Tests): everybody is
## there, nobody stands in anybody, and the heaps and the sardines go.

const LAYOUT := "res://data/layouts/barceloneta.json"

var _city: Node3D
var _root: Node3D


func _open() -> SimWorld:
	var layout := LayoutFiles.load_layout(LAYOUT, DataReader.new())
	var w := SimWorld.new(3, 1, layout)
	_root = Node3D.new()
	_city = Node3D.new()
	_root.add_child(_city)
	for s in layout.solids:
		if s.kind.id == SceneThings.HEAP:
			var n := Node3D.new()
			n.name = s.id.validate_node_name()
			_city.add_child(n)
	return w


func test_everybody_has_a_place_of_their_own() -> void:
	var w := _open()
	var v := StreetScenesView.open(_root, w, _city)
	var all: Array[Vector3] = []
	for what in v.casts:
		for one in v.casts[what].people:
			for other in all:
				check(StreetScene.flat(one.position, other) > 0.5, "%s: in somebody" % what)
			all.append(one.position)
	check_eq(all.size(), 6, "six people")
	_root.free()


func test_they_go_through_their_phases() -> void:
	var w := _open()
	var v := StreetScenesView.open(_root, w, _city)
	for what in v.casts:
		var s := w.scenes.all[what]
		w.dogs[0].position = s.at + Vector3(0.0, 0.0, -2.0)
		for p in 7:
			s.phase = p
			s.t = 0.3
			v.draw(0.1)
		check(v.casts[what].visible, "%s is drawn near her" % what)
	w.dogs[0].position = Vector3(0.0, 0.0, 1000.0)
	v.draw(0.1)
	for what in v.casts:
		check(not v.casts[what].visible, "%s is not drawn far off" % what)
	_root.free()


func test_what_she_does_shows() -> void:
	var w := _open()
	var v := StreetScenesView.open(_root, w, _city)
	var grill: GrillCast = v.casts["grill"]
	w.scenes.all["grill"].wins = 1
	w.dogs[0].position = w.scenes.all["grill"].at
	v.draw(0.1)
	check(not grill.fish[0].visible and grill.fish[1].visible, "one sardine short")
	var bury: BuryCast = v.casts["bury"]
	var s: BuryScene = w.scenes.all["bury"]
	s.on_him.append(s.heaps[0])
	for _i in 10:
		v.draw(0.1)
	check(bury.mounds[0].visible and not bury.mounds[1].visible, "a third of him covered")
	var heap := w.business.spots[s.heaps[0]].id.validate_node_name()
	check(not (_city.get_node(heap) as Node3D).visible, "the heap is gone")
	_root.free()
