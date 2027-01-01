extends TestCase
## The small map's sheet, its places and its ways (docs/specs/hud-wayfinding.md), in
## every barri.

const TIER := "full"
const SKIP: Array[String] = ["test_street"]
const NEAR := 5.0  # m from the street, a goal may lie, but for one in the water


func _layout(id: String) -> Layout:
	return LayoutFiles.load_layout("res://data/layouts/%s.json" % id, DataReader.new())


func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func test_every_place_is_named_where_it_is() -> void:
	for id in _all():
		var lay := _layout(id)
		var map := StreetMap.of(lay)
		for p in PlaceLabels.places_of(lay):
			var at: Vector3 = p["pos"]
			var label: String = p["label"]
			var said := map.label_at(at, label)
			check(
				said == label or PlaceLabels.is_square(said),
				"%s: at %s it says %s" % [id, label, said]
			)


func test_there_is_a_way_to_every_goal_and_through_no_house() -> void:
	var swatch := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	swatch.fill(StreetMap.SEA)
	var sea := swatch.get_pixel(0, 0)
	for path in _walks():
		var read := MissionFiles.load_mission(path, DataReader.new())
		if read[0] == null:
			continue
		var mission: Mission = read[0]
		var lay: Layout = read[1]
		var map := StreetMap.of(lay)
		if map.places.is_empty():  # no map there
			continue
		var sheet := map.picture.get_image()
		var w := SimWorld.new(1, 1, lay)
		w.start_mission(mission)
		var from := w.dogs[0].position
		var all := SessionWay.to_do(w)
		for i in all:
			var what := "%s goal %d" % [path.get_file(), i]
			var line := map.way(from, all[i])
			check(line.size() > 1, "%s: a way" % what)
			if line.size() < 2:
				continue
			check_eq(line[-1], _flat(all[i]), "%s: it gets there" % what)
			var last := line[-2].distance_to(line[-1])
			var px := Vector2i((line[-1] - map.bounds.position) * StreetMap.PX)
			var wet := sheet.get_pixelv(px).is_equal_approx(sea)
			check(last < NEAR or wet, "%s: the last %.1f m" % [what, last])
			for k in range(2, line.size() - 1):
				check(map.clear(line[k - 1], line[k]), "%s: clear at turn %d" % [what, k])


func test_what_is_left_of_a_way() -> void:
	var line := PackedVector2Array([Vector2.ZERO, Vector2(10, 0), Vector2(10, 10)])
	var left := StreetMap.left_of(line, Vector2(4, 1), 2.0)
	check_eq(left, PackedVector2Array([Vector2(4, 1), Vector2(10, 0), Vector2(10, 10)]), "ahead")
	check(StreetMap.left_of(line, Vector2(4, 5), 2.0).is_empty(), "off it, none")
	check_near(StreetMap.long(line), 20.0, 0.001, "its length")


func test_a_street_keeps_its_name_across_another() -> void:
	var map := StreetMap.of(_layout("gracia_loop"))
	check_eq(map.label_at(Vector3(65, 0, 278)), "Plaça de la Vila de Gràcia", "a square")
	check_eq(map.label_at(Vector3(120, 0, 306)), "Travessera de Gràcia", "a street")
	check_eq(map.label_at(Vector3(115, 0, 270)), "Carrer de la Virtut", "one between two squares")


func test_the_nearest_goal_leads_and_holds() -> void:
	var w := SimWorld.new(1, 1, _layout("test_street"))
	var all: Dictionary[int, Vector3] = {0: Vector3(20, 0, 0), 2: Vector3(-10, 0, 0)}
	check_eq(SessionWay.next(w, all, Vector3.ZERO, -1), 2, "the nearest")
	check_eq(SessionWay.next(w, all, Vector3.ZERO, 0), 0, "not for so little")
	check_eq(SessionWay.next(w, all, Vector3(-8, 0, 0), 0), 2, "much nearer now")
	check_eq(SessionWay.next(w, {}, Vector3.ZERO, 0), -1, "nothing left")


func _all() -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at("res://data/layouts"):
		if f.ends_with(".json") and not SKIP.has(f.get_basename()):
			out.append(f.get_basename())
	return out


func _walks() -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at("res://data/missions"):
		if f.ends_with(".json"):
			out.append("res://data/missions/%s" % f)
	return out
