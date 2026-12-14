extends TestCase
## Barri styles (docs/specs/barri-style.md): every style file reads clean,
## mistakes in one are reported, every layout names a style that exists, the
## two proven styles draw differently, and facade details hang only on free
## walls, a storey up or more.


func test_every_style_file_reads_clean() -> void:
	for f in DirAccess.get_files_at(BarriStyle.DIR):
		if not f.ends_with(".json"):
			continue
		var r := DataReader.new()
		var st := BarriStyle.load_id(f.get_basename(), r)
		check_eq(r.errors, [] as Array[String], f)
		check_eq(st.id, f.get_basename(), "%s: id matches the file name" % f)


func test_style_mistakes_are_reported() -> void:
	var r := DataReader.new()
	var doc := LayoutFiles.read_json(BarriStyle.DIR + "gotic.json", r)
	doc["ground"] = "lava"
	doc["grime"] = 1.4
	doc["walls"] = ["#zzzzzz"]
	doc["bay_width"] = 0.5
	BarriStyle.from_dict(doc, r)
	check(_any(r.errors, "ground must be one of"), "unknown ground")
	check(_any(r.errors, "grime must be between 0 and 1"), "grime out of range")
	check(_any(r.errors, "is not a #rrggbb colour"), "bad colour")
	check(_any(r.errors, "bay_width must be at least"), "bays too narrow")


func test_every_layout_names_a_style_that_exists() -> void:
	for f in DirAccess.get_files_at("res://data/layouts"):
		var lay := LayoutFiles.load_layout("res://data/layouts/" + f, DataReader.new())
		check(
			FileAccess.file_exists(BarriStyle.DIR + lay.style + ".json"),
			"%s: style %s" % [f, lay.style]
		)
	var gotic := LayoutFiles.load_layout("res://data/layouts/gotic.json", DataReader.new())
	check_eq(gotic.style, "gotic", "the Gotic is drawn as the Gotic")


func test_gracia_and_gotic_draw_differently() -> void:
	var r := DataReader.new()
	var gracia := BarriStyle.load_id("gracia", r)
	var gotic := BarriStyle.load_id("gotic", r)
	var cache: Dictionary[String, Material] = {}
	var a: ShaderMaterial = gracia.facade_material(cache, 0)
	var b: ShaderMaterial = gotic.facade_material(cache, 0)
	check(a != b, "one facade material per style")
	var bays_a: float = a.get_shader_parameter("bay_width")
	var bays_b: float = b.get_shader_parameter("bay_width")
	check(not is_equal_approx(bays_a, bays_b), "bays")
	var floor_a: int = a.get_shader_parameter("ground_floor")
	var floor_b: int = b.get_shader_parameter("ground_floor")
	check(floor_a != floor_b, "ground floors")
	var ga: ShaderMaterial = gracia.ground_material(false)
	var gb: ShaderMaterial = gotic.ground_material(false)
	check(ga.shader != gb.shader, "panot underfoot in Gracia, slabs in the Gotic")


func test_balconies_hang_on_free_walls_a_storey_up() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/gotic.json", DataReader.new())
	var root := GreyboxBuilder.build(lay)
	var buildings: Array[Solid] = []
	for s in lay.solids:
		if s.kind.id == "building":
			buildings.append(s)
	var placed := 0
	for b in buildings:
		var node: Node3D = root.get_node(NodePath(b.id.validate_node_name()))
		var mmi: MultiMeshInstance3D = node.get_node_or_null("Balconies")
		if mmi == null:
			continue
		for i in mmi.multimesh.instance_count:
			var at := node.transform * mmi.multimesh.get_instance_transform(i)
			var p := at.origin
			placed += 1
			if p.y < b.bottom() + Layout.FLOOR_HEIGHT:
				check(false, "%s: balcony below the first storey at %s" % [b.id, p])
				break
			var out := at.basis.z * 0.5
			for o in buildings:
				if o != b and _inside(o, p + out):
					check(false, "%s: balcony against %s at %s" % [b.id, o.id, p])
					break
	check(placed > 100, "the Gotic has balconies (%d)" % placed)
	root.free()


func _inside(s: Solid, p: Vector3) -> bool:
	return absf(p.x - s.center.x) <= s.half.x and absf(p.z - s.center.z) <= s.half.z


func _any(lines: Array[String], needle: String) -> bool:
	for line in lines:
		if line.contains(needle):
			return true
	return false
