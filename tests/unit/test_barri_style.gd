extends TestCase
## Barri styles (docs/specs/barri-style.md): every style file reads clean,
## mistakes in one are reported, every layout names a style that exists, the
## seven barris are each drawn in their own style and no two alike, and
## facade details hang only on free walls, a storey up or more.

const BARRIS: Array[String] = [
	"gracia", "gotic", "barceloneta", "eixample", "montjuic", "park_guell", "sagrada_familia"
]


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
	for barri: String in BARRIS:
		var file := "gracia_loop" if barri == "gracia" else barri
		var lay := LayoutFiles.load_layout("res://data/layouts/%s.json" % file, DataReader.new())
		check_eq(lay.style, barri, "%s is drawn in its own style" % barri)


## Backlog 50: no two barris are drawn alike. Each pair differs in its wall
## colours and in at least one of what lies underfoot, its street tree, its
## ground floor, its bays or its light.
func test_no_two_barris_are_drawn_alike() -> void:
	var r := DataReader.new()
	var styles: Array[BarriStyle] = []
	for barri: String in BARRIS:
		styles.append(BarriStyle.load_id(barri, r))
	check(r.errors.is_empty(), "every style reads: %s" % str(r.errors))
	for i in styles.size():
		for j in range(i + 1, styles.size()):
			var a := styles[i]
			var b := styles[j]
			var pair := "%s and %s" % [a.id, b.id]
			check(a.walls != b.walls, "%s: wall colours" % pair)
			var apart := 0
			apart += 1 if a.ground != b.ground else 0
			apart += 1 if a.tree != b.tree else 0
			apart += 1 if a.ground_floor != b.ground_floor else 0
			apart += 1 if absf(a.bay_width - b.bay_width) >= 0.3 else 0
			apart += 1 if not is_equal_approx(a.haze_density, b.haze_density) else 0
			check(apart >= 1, "%s differ in more than paint" % pair)


func test_every_ground_has_its_own_shader() -> void:
	var seen: Dictionary[String, String] = {}
	for g: String in BarriStyle.GROUNDS:
		var st := BarriStyle.new()
		st.ground = g
		var m: ShaderMaterial = st.ground_material(false)
		var path := m.shader.resource_path
		check(not seen.has(path), "%s has its own shader (%s)" % [g, path])
		seen[path] = g


func test_pines_grow_on_the_hills_and_palms_by_the_sea() -> void:
	var r := DataReader.new()
	var montjuic := BarriStyle.load_id("montjuic", r)
	var barceloneta := BarriStyle.load_id("barceloneta", r)
	var lay := LayoutFiles.load_layout("res://data/layouts/montjuic.json", DataReader.new())
	var tree: Solid = null
	for s in lay.solids:
		if s.kind.id == "tree" and s.variant == "" and not s.id.begins_with("palm_"):
			tree = s
			break
	check(tree != null, "Montjuïc has a street tree")
	if tree == null:
		return
	check_eq(BarriTrees.kind_of(tree, montjuic), "pine", "an umbrella pine on Montjuïc")
	check_eq(BarriTrees.kind_of(tree, barceloneta), "palm", "a palm in the Barceloneta")
	var node := Node3D.new()
	var cache: Dictionary[String, Material] = {}
	StreetFurniture.dress(node, tree, montjuic, cache)
	check(node.get_node_or_null("Crown") != null, "the pine has its crown")
	node.free()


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
	check(ga.shader != gb.shader, "panot underfoot in Gràcia, slabs in the Gòtic")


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
	check(placed > 100, "the Gòtic has balconies (%d)" % placed)
	root.free()


func _inside(s: Solid, p: Vector3) -> bool:
	return absf(p.x - s.center.x) <= s.half.x and absf(p.z - s.center.z) <= s.half.z


func _any(lines: Array[String], needle: String) -> bool:
	for line in lines:
		if line.contains(needle):
			return true
	return false
