extends TestCase
## The planted beds (GardenFurniture): two kinds, and every bed of its own.


func test_two_beds_of_one_size_can_be_of_two_kinds() -> void:
	var cache: Dictionary[String, Material] = {}
	var meshes: Dictionary[String, Mesh] = {}
	var of: Dictionary[String, int] = {}
	for file: String in ["eixample", "barceloneta"]:
		var path := "res://data/layouts/%s.json" % file
		for s in LayoutFiles.load_layout(path, DataReader.new()).drawn():
			if s.kind.id != "border":
				continue
			var mesh := GardenFurniture.mesh_for(s, cache, meshes)
			var purple := s.id.hash() % 2 == 0
			var wanted := "_garden_bed_purple" if purple else "_garden_bed_mixed"
			var found := false
			for i in mesh.get_surface_count():
				found = found or mesh.surface_get_material(i) == cache[wanted]
			check(found, "%s is a %s" % [s.id, wanted])
			of[wanted] = of.get(wanted, 0) + 1
	check_eq(of.size(), 2, "both kinds are planted")
	for key in of:
		var bed: ShaderMaterial = cache[key]
		var blooms: PackedColorArray = bed.get_shader_parameter("blooms")
		check_eq(blooms.size(), 4, "%s has its four colors" % key)
