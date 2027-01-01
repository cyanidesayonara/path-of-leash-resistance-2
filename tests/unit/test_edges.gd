extends TestCase
## Where the ground ends: what is paved on a riser, the wall under a terrace,
## and the land round a barri.


func test_every_paving_lies_on_an_upright_face_too() -> void:
	var source := FileAccess.get_file_as_string("res://world/paving.gd")
	var find := RegEx.create_from_string('preload\\("(res://world/shaders/\\w+\\.gdshader)"\\)')
	var seen := 0
	for hit in find.search_all(source):
		var code := FileAccess.get_file_as_string(hit.get_string(1))
		check(code.contains("laid_at("), "%s goes on down a riser" % hit.get_string(1))
		seen += 1
	check(seen >= 9, "%d pavings looked at" % seen)


func test_a_terraces_wall_hides_the_edge_of_its_paving_and_not_a_mural() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/tarragona.json", DataReader.new())
	var cache: Dictionary[String, Material] = {}
	var meshes: Dictionary[String, Mesh] = {}
	var seen := 0
	for s in lay.drawn():
		if s.kind.id != "retaining_wall":
			continue
		seen += 1
		var mesh := HillFurniture.mesh_for(s, cache, meshes)
		for i in mesh.get_surface_count():
			var at: PackedVector3Array = mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			var out := 0.0
			for v in at:
				out = maxf(out, absf(v.z))
			check(out > s.half.z + 0.01, "%s: before the paving" % s.id)
			if mesh.surface_get_material(i) != cache["_hill_coping"]:
				check(out < s.half.z + UnderpassArt.OFF - 0.005, "%s: behind a mural" % s.id)
	check(seen > 0, "there are walls")


func test_the_land_round_a_barri_has_a_side_toward_it() -> void:
	var around := BarriAround.of("tarragona", DataReader.new())
	var mesh := PaleCliffs.mesh(Rect2(0.0, 0.0, 100.0, 90.0), around)
	var arrays := mesh.surface_get_arrays(0)
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var facing: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for i in range(0, at.size(), 3):
		var mid := (at[i] + at[i + 1] + at[i + 2]) / 3.0
		check((Vector3(50.0, 0.0, 45.0) - mid).dot(facing[i]) > 0.0, "%s faces in" % mid)
		# as the shader has it: the tops lifted, seen clockwise
		var v: Array[Vector3] = []
		for k in 3:
			v.append(at[i + k] + Vector3.UP * (1.0 - uv[i + k].y))
		var front := (v[2] - v[0]).cross(v[1] - v[0])
		check(front.dot(facing[i]) > 0.0, "%s is seen from inside" % mid)
