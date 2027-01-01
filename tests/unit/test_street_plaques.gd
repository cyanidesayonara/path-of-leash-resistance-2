extends TestCase
## Street and square names on the walls (StreetPlaques): small, on bare wall, of what
## each town makes them of, and nothing written on the ground.

const TIER := "full"
const NAMED: Array[String] = ["gracia_loop", "gotic"]  # every street is
const SMALL := Vector2(2.0, 0.36)  # m, no plaque is bigger


func _layout(id: String) -> Layout:
	return LayoutFiles.load_layout("res://data/layouts/%s.json" % id, DataReader.new())


## Hangs the plaques of every layout once, and says what hides one.
func test_every_plaque_hangs_small_and_in_sight() -> void:
	var made: Dictionary[String, bool] = {}
	for file in DirAccess.get_files_at("res://data/layouts"):
		var id := file.get_basename()
		var lay := _layout(id)
		var built := GreyboxBuilder.build(lay)
		var plaques := StreetPlaques.new()
		plaques.bind(lay, built)
		var streets: Dictionary[String, bool] = {}
		for h in plaques.hung:
			var label: String = h["label"]
			var size: Vector2 = h["size"]
			var at: Transform3D = h["at"]
			streets[label] = true
			check(size.x <= SMALL.x and size.y <= SMALL.y, "%s: %s is small %s" % [id, label, size])
			check(_before_a_wall(lay, at), "%s: %s is on the face of a house" % [id, label])
		for i in plaques.hung.size():
			for k in i:
				var a: Transform3D = plaques.hung[i]["at"]
				var b: Transform3D = plaques.hung[k]["at"]
				check(a.origin.distance_to(b.origin) > 0.3, "%s: one over another" % id)
		if not plaques.hung.is_empty():
			made[GreyboxBuilder.load_style(lay).plaque] = true
		if id in NAMED:
			for p in PlaceLabels.places_of(lay):
				var label: String = p["label"]
				if not p["is_plaza"]:
					check(streets.has(label), "%s: %s is on a wall" % [id, label])
		plaques.free()
		built.free()
	check_eq(made.size(), StreetPlaques.MADE.size(), "each kind of plaque is in some town")


## Whether there is a house right behind `at`, and none right before it.
func _before_a_wall(lay: Layout, at: Transform3D) -> bool:
	var behind := at * Vector3(0.0, 0.0, -0.7)
	var before := at * Vector3(0.0, 0.0, 0.5)
	var held := false
	for s in lay.solids:
		if s.kind.id != "building":
			continue
		var box := AABB(-s.half, s.half * 2.0)
		var turn := Transform3D(Basis(Vector3.UP, s.yaw), s.center).affine_inverse()
		if box.has_point(turn * before):
			return false
		held = held or box.has_point(turn * behind)
	return held


func test_a_window_and_what_hangs_on_the_wall_are_kept_clear() -> void:
	var wall := BoxMesh.new()
	wall.size = Vector3(4.0, 4.0, 1.0)  # coord-ok: a size
	var whole := wall.generate_triangle_mesh()
	var size := Vector2(1.0, 0.3)
	var on := Transform3D(Basis(), Vector3(0.0, 0.0, 0.4))
	check_near(StreetPlaques._flat(whole, Transform3D(), on, size), 0.1, 0.001, "it finds the face")
	var over := on.translated(Vector3.RIGHT * 1.8)
	check(is_nan(StreetPlaques._flat(whole, Transform3D(), over, size)), "and not past the edge")
	var pane := StandardMaterial3D.new()
	pane.roughness = 0.2
	check(StreetPlaques._glass_of(wall) == null, "a bare wall has no windows")
	wall.material = pane
	check(StreetPlaques._glass_of(wall) != null, "and a smooth one is all window")


## Seen from behind, through a house that has faded, a plate's letters were
## there without it and mirrored (backlog 93).
func test_a_wall_plates_letters_are_only_faces() -> void:
	var plain := Plaque.painted(Color.WHITE)
	var plate := Plaque.on_wall("Carrer dels Àngels", 0.3, plain, plain)
	var a := plate.mesh.surface_get_arrays(1)
	var nor: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var order: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var fronts := 0
	for k in order:
		fronts += int(nor[k].z > 0.5)
	check_eq(fronts, order.size(), "nothing but faces, out from the wall")
	check(fronts > 100, "and they are all there from the front: %d" % fronts)
