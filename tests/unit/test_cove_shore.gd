extends TestCase
## Where sand meets a harbor's cove (docs/specs/barri-style.md, The beach): its
## corner is rounded, not cut, and nothing a street gathers lies on the sea.


func test_the_sand_goes_round_the_corner() -> void:
	var at := Vector4(100.0, 98.0, 1.0, Coast.shelf_width(1.38))
	var mesh := CoveShore.rounded(at, 78.0, 0.08, 1.38)
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var box := mesh.get_aabb()
	check_near(box.position.x, 100.0, 0.01, "from the beach's own side")
	check(box.end.x > 100.0 + at.w, "out into the cove, past the waterline")
	check_near(box.position.z, 78.0, 0.01, "up to the cove's wall")
	check_near(box.end.y, 0.08, 0.001, "level with the beach where they meet")
	check(box.position.y < -1.3, "and down under the water")
	for k in verts.size():
		check(normals[k].y > 0.5, "it faces up")
	# the beach's own shelf ends where the corner begins, at the same heights
	var shelf := Coast.slope(Vector2(0.0, 100.0), 98.0, 0.08, 1.38)
	var there: PackedVector3Array = shelf.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for v in there:
		if absf(v.x - 100.0) < 0.001:
			var near := INF
			for w in verts:
				near = minf(near, v.distance_to(w))
			check(near < 0.01, "no step between beach and corner at %s" % v)


func test_a_corner_on_the_west_faces_up_too() -> void:
	var mesh := CoveShore.rounded(Vector4(198.0, 98.0, -1.0, 9.0), 78.0, 0.08, 1.38)
	check(mesh.get_aabb().position.x < 189.0, "out to the west")
	var normals: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
	for n in normals:
		check(n.y > 0.5, "it faces up")


func test_both_harbors_have_their_corners_and_a_clean_sea() -> void:
	var corners: Dictionary[String, Array] = {
		"sitges": ["Round_beach_sand_fragata", "Round_beach_sand_sebastia"],
		"tarragona": ["Round_beach_sand_miracle"],
	}
	for at: String in corners:
		var reader := DataReader.new()
		var lay := LayoutFiles.load_layout("res://data/layouts/%s.json" % at, reader)
		var root := Node3D.new()
		GroundBits.add(root, lay, BarriStyle.load_id(lay.style, reader))
		var lying := 0
		var wet := 0
		for node in root.get_children():
			var bits := node as MultiMeshInstance3D
			if bits == null or not String(bits.name).begins_with("Bits_"):
				continue
			for k in bits.multimesh.instance_count:
				var p := bits.position + MeshSpots.at(bits.multimesh, k).origin
				lying += 1
				for s in lay.solids:
					if not s.id.begins_with(BeachDressing.SEA) or p.y > s.top() + 0.1:
						continue  # a terrace may stand over the water's edge
					if GroundMesh.rect_of(s).has_point(Vector2(p.x, p.z)):
						wet += 1
		check(lying > 50, "%s: the streets are lived in" % at)
		check_eq(wet, 0, "%s: and nothing lies on the sea" % at)
		for name: String in corners[at]:
			var sand := lay.solid(name.trim_prefix("Round_"))
			check(CoveShore.side_of(sand, lay.solid(Coast.COVE)) != 0.0, "%s: %s" % [at, name])
		root.free()


func test_a_cove_at_the_edge_of_the_map_meets_the_coast_beyond() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/tarragona.json", DataReader.new())
	var root := Node3D.new()
	var water := MeshInstance3D.new()
	root.add_child(water)
	CoveShore.add(root, lay, func(_r: Node3D, _s: Solid) -> MeshInstance3D: return water)
	check(root.has_node("Round_beach_sand_miracle"), "the beach's own corner")
	check(root.has_node("Round_beyond"), "and one at the map's east end")
	var at: Vector4 = water.get_instance_shader_parameter(CoveShore.CORNERS[1])
	check_near(at.x, lay.world_bounds.end.x, 0.5, "where the map ends")
	check_eq(at.z, -1.0, "its cove on the west")
	root.free()
