extends TestCase
## Plaza furniture and the beach (backlog 51): every sculpted piece is drawn
## inside its collider, chairs face their tables, a beach's sand and sea
## agree where the waterline is, and nothing laid on the sand is in the way.

const TIER := "full"  # builds every barri

const BARRIS: Array[String] = [
	"barceloneta",
	"gotic",
	"montjuic",
	"park_guell",
	"placa_del_sol",
	"sagrada_familia",
	"tibidabo",
	"collserola",
	"raval",
	"poblenou",
	"badalona",
	"santa_coloma",
	"sant_adria",
	"sitges",
	"tarragona",
]
const SCULPTED: Array[String] = [
	"kiosk", "cafe_table", "cafe_chair", "bollard", "hydrant", "guardrail", "fountain"
]


func test_sculpted_pieces_stay_inside_their_colliders() -> void:
	var seen: Dictionary[String, bool] = {}
	for barri in BARRIS:
		var lay := LayoutFiles.load_layout("res://data/layouts/%s.json" % barri, DataReader.new())
		var root := GreyboxBuilder.build(lay)
		for s in lay.solids:
			var palm := s.kind.id == "tree" and s.id.begins_with("palm_")
			if not s.kind.id in SCULPTED and not palm:
				continue
			var mesh := _solid_mesh(root, s)
			check(mesh.mesh is ArrayMesh, "%s %s is sculpted, not a plain shape" % [barri, s.id])
			var box := mesh.mesh.get_aabb()
			var room := AABB(-s.half - Vector3.ONE * 0.01, s.half * 2.0 + Vector3.ONE * 0.02)
			check(room.encloses(box), "%s %s: %s inside %s" % [barri, s.id, box, room])
			seen[s.kind.id] = true
		check_eq(LayoutAudit.audit(lay, root), [] as Array[String], "%s audit" % barri)
		root.free()
	for kind in SCULPTED:
		check(seen.has(kind), "a %s was built" % kind)


func test_a_box_is_closed_beveled_and_faces_out() -> void:
	var t := ToyMesh.new()
	t.box(StandardMaterial3D.new(), Vector3(1.0, 2.0, 0.5), Vector3.ZERO)
	var mesh := t.mesh()
	check(
		mesh.get_aabb().size.is_equal_approx(Vector3(1.0, 2.0, 0.5)), "its size is what was asked"
	)
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	check_eq(index.size() / 3.0, 44.0, "six faces, twelve edges, eight corners")
	var volume := 0.0
	for i in range(0, index.size(), 3):
		# Godot's fronts are clockwise: an outward face gives a negative share
		volume -= verts[index[i]].dot(verts[index[i + 1]].cross(verts[index[i + 2]])) / 6.0
	check(volume > 0.97 and volume < 1.0, "every face looks out: volume %.3f" % volume)


func test_terrace_chairs_face_their_tables() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/placa_del_sol.json", DataReader.new())
	var chairs := 0
	for s in lay.solids:
		if s.kind.id != "cafe_chair":
			continue
		chairs += 1
		var a := PlazaFurniture.facing(lay, s) * PI * 0.5
		var front := Vector3(sin(a), 0.0, cos(a))
		var near := INF
		var to := Vector3.ZERO
		for o in lay.solids:
			if o.kind.id == "cafe_table" and o.center.distance_to(s.center) < near:
				near = o.center.distance_to(s.center)
				to = o.center - s.center
		check(front.dot(to.normalized()) > 0.7, "%s faces its table" % s.id)
	check(chairs >= 18, "the terrace has its chairs")


func test_sand_and_sea_share_a_waterline() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/barceloneta.json", DataReader.new())
	var root := GreyboxBuilder.build(lay)
	var sand := _by_id(lay, "beach_sand_main")
	var sea := _by_id(lay, "sea_water_med")
	var line := BeachDressing.shoreline(sand, sea)
	check_eq(line, Vector4(0.0, 1.0, 119.0, 1.0), "the sea is south, from z 119")
	check_eq(BeachDressing.shoreline(sea, sand), Vector4(0.0, -1.0, -119.0, 1.0), "and back again")
	for s: Solid in [sand, sea]:
		var got: Vector4 = _solid_mesh(root, s).get_instance_shader_parameter("shore")
		check_eq(
			got,
			Coast.waterline(line, lay.sea.sand - lay.sea.level),
			"%s is told where it is" % s.id
		)
	var towels := 0
	for n in root.find_children("Towels*", "MultiMeshInstance3D", true, false):
		var mm := (n as MultiMeshInstance3D).multimesh
		for i in mm.instance_count:
			towels += 1
			var at := MeshSpots.at(mm, i).origin
			var wet := Coast.waterline(line, lay.sea.sand - lay.sea.level).z + Coast.bay(at.x)
			check(at.z < wet - 4.0, "a towel at z %.1f is out of the surf at %.1f" % [at.z, wet])
			check(at.y < sand.top() + LayoutAudit.DRESSING_STEP, "and flat on the sand")
	check(towels >= 15, "a beach with people's towels on it (%d)" % towels)
	check(root.has_node("OpenSea"), "water out to the haze")
	check(root.has_node("Boat0") and root.has_node("SwimCord"), "boats, and floats nearer in")
	root.free()


func test_a_park_has_no_surf() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/park_guell.json", DataReader.new())
	var root := GreyboxBuilder.build(lay)
	check(not root.has_node("OpenSea"), "no sea at Park Güell")
	root.free()


func _solid_mesh(root: Node3D, s: Solid) -> MeshInstance3D:
	var node := root.get_node(NodePath(s.id.validate_node_name()))
	for c in node.get_children():
		if c is MeshInstance3D and c.has_meta(GreyboxBuilder.META):
			return c
	return null


func _by_id(lay: Layout, id: String) -> Solid:
	for s in lay.solids:
		if s.id == id:
			return s
	return null


## The mesh and both shaders bend the beach with their own copy of one curve.
func test_the_shore_bends_the_same_in_the_mesh_and_the_shaders() -> void:
	var inc := FileAccess.get_file_as_string("res://world/shaders/shoreline.gdshaderinc")
	var told := inc.get_slice("return ", 1).get_slice(";", 0)
	var says := Expression.new()
	check_eq(says.parse(told, ["along"]), OK, "the shaders' curve can be read")
	var least := INF
	var most := -INF
	for x in range(-300, 400, 7):
		var here: float = says.execute([float(x)])
		check(absf(here - Coast.bay(x)) < 0.001, "one curve at x %d" % x)
		least = minf(least, here)
		most = maxf(most, here)
	check(most - least > 4.0, "and nobody drew it with a ruler (%.1f m)" % (most - least))
	check(least > -Coast.LEVEL_SHELF, "it never cuts into the sand people walk on")
