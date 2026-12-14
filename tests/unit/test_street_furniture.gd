extends TestCase
## Street furniture comes from the barri's style (backlog 46): Gracia and the
## Gotic share no bench, lamp or tree pit; a sculpted piece is drawn inside
## its collider; the Gracia promenade has its recycling row and bike dock;
## Placa Reial's lamps are Gaudi's; the Gotic's wall lanterns light at dusk.

const TIER := "full"


func test_style_furniture_mistakes_are_reported() -> void:
	var r := DataReader.new()
	var doc := LayoutFiles.read_json(BarriStyle.DIR + "gotic.json", r)
	doc["lamp"] = "neon"
	doc["bench"] = "sofa"
	doc["tree_pit"] = "moat"
	doc["wall_lanterns"] = 2.0
	BarriStyle.from_dict(doc, r)
	for needle: String in [
		"lamp must be one of",
		"bench must be one of",
		"tree_pit must be one of",
		"wall_lanterns must be between 0 and 1",
	]:
		check(_any(r.errors, needle), needle)


func test_gracia_and_gotic_share_no_furniture() -> void:
	var r := DataReader.new()
	var gracia := BarriStyle.load_id("gracia", r)
	var gotic := BarriStyle.load_id("gotic", r)
	check_eq(r.errors, [] as Array[String], "both styles read")
	check(gracia.lamp != gotic.lamp, "lamps")
	check(gracia.bench != gotic.bench, "benches")
	check(gracia.tree_pit != gotic.tree_pit, "tree pits")
	check(gracia.leaf_color != gotic.leaf_color, "leaves")
	check(gotic.wall_lanterns > 0.0 and is_zero_approx(gracia.wall_lanterns), "wall lanterns")


func test_sculpted_furniture_stays_inside_its_collider() -> void:
	var seen: Dictionary[String, bool] = {}
	for f: String in ["gracia_loop.json", "gotic.json"]:
		var lay := LayoutFiles.load_layout("res://data/layouts/" + f, DataReader.new())
		var root := GreyboxBuilder.build(lay)
		for s in lay.solids:
			if not s.kind.id in ["bench", "bin", "container", "bike_dock"]:
				continue
			var node: Node3D = root.get_node(NodePath(s.id.validate_node_name()))
			var mesh: MeshInstance3D = null
			for c in node.get_children():
				if c is MeshInstance3D and c.has_meta(GreyboxBuilder.META):
					mesh = c
			var box := mesh.mesh.get_aabb()
			var room := AABB(-s.half - Vector3.ONE * 0.01, s.half * 2.0 + Vector3.ONE * 0.02)
			check(room.encloses(box), "%s %s: %s inside %s" % [f, s.id, box, room])
			seen[s.kind.id] = true
		root.free()
	for kind: String in ["bench", "bin", "container", "bike_dock"]:
		check(seen.has(kind), "a %s was built" % kind)


func test_the_promenade_has_its_recycling_row_and_bike_dock() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/gracia_loop.json", DataReader.new())
	var streams: Array[String] = []
	var docks := 0
	for s in lay.solids:
		if s.kind.id == "container":
			streams.append(s.variant)
		elif s.kind.id == "bike_dock":
			docks += 1
	streams.sort()
	check_eq(
		streams,
		["envasos", "organica", "paper", "resta", "vidre"] as Array[String],
		"one container per stream"
	)
	check_eq(docks, 1, "one bike dock")
	check_eq(LayoutAudit.routes(lay), [] as Array[String], "no route runs through them")


func test_placa_reial_lamps_are_gaudis() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/gotic.json", DataReader.new())
	var root := GreyboxBuilder.build(lay)
	var gaudi := 0
	for s in lay.solids:
		if s.kind.id != "lamppost":
			continue
		var node: Node3D = root.get_node(NodePath(s.id.validate_node_name()))
		var glass := 0
		for c in node.get_children():
			if c is MeshInstance3D and (c as MeshInstance3D).material_override is BaseMaterial3D:
				var m: BaseMaterial3D = (c as MeshInstance3D).material_override
				if m.emission_enabled:
					glass += 1
		if s.variant == "gaudi":
			gaudi += 1
			check_eq(glass, 6, "%s: six lanterns" % s.id)
		else:
			check_eq(glass, 1, "%s: one lantern" % s.id)
	check_eq(gaudi, 2, "two Gaudi lamps")
	root.free()


func test_gotic_wall_lanterns_light_at_dusk() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/gotic.json", DataReader.new())
	var root := GreyboxBuilder.build(lay)
	var glass: Array[MultiMeshInstance3D] = []
	for n in root.find_children("LanternGlass", "MultiMeshInstance3D", true, false):
		glass.append(n as MultiMeshInstance3D)
	var count := 0
	for g in glass:
		count += g.multimesh.instance_count
	check(count >= 10, "the Gotic has wall lanterns (%d)" % count)
	BarcelonaDressing.set_evening(root, 1.0)
	var m: StandardMaterial3D = glass[0].material_override
	check(m.emission_energy_multiplier > 3.0, "lit at dusk")
	root.free()
	var gracia := LayoutFiles.load_layout("res://data/layouts/gracia_loop.json", DataReader.new())
	var groot := GreyboxBuilder.build(gracia)
	check_eq(
		groot.find_children("LanternGlass", "MultiMeshInstance3D", true, false).size(),
		0,
		"none in Gracia"
	)
	groot.free()


func _any(lines: Array[String], needle: String) -> bool:
	for line in lines:
		if line.contains(needle):
			return true
	return false
