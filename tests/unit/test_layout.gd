extends TestCase
## The test street loads clean, builds, and passes the audit; planted
## mistakes in a layout or a build are each caught.

const STREET := "res://data/layouts/test_street.json"


func test_test_street_loads_without_errors() -> void:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(STREET, r)
	check_eq(r.errors, [] as Array[String], "no load errors")
	check(lay.solids.size() > 20, "solids built (%d)" % lay.solids.size())
	check(lay.anchors.has("spawn_dog"), "dog spawn anchor")
	check_eq(lay.anchor_kinds.get("route_2"), "poi", "anchor kind kept")


func test_every_solid_has_geometry_and_every_geometry_a_solid() -> void:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(STREET, r)
	var root := GreyboxBuilder.build(lay)
	check_eq(LayoutAudit.audit(lay, root), [] as Array[String], "audit clean")
	root.free()


func test_shapes_land_where_the_data_says() -> void:
	var lay := LayoutFiles.load_layout(STREET, DataReader.new())
	var lamp := lay.solid("lamp_n1")
	check_eq(lamp.kind.shape, KindRecord.Shape.POLE, "a lamppost is a pole")
	check_near(lamp.bottom(), 0.15, 1e-6, "stands on the sidewalk")
	check_near(lamp.top(), 4.65, 1e-6, "registry height")
	var rail := lay.solid("rail_plaza")
	check_near(rail.half.x, 2.0, 1e-6, "bar spans its two points")
	check_near(rail.top(), 0.15 + 0.9, 1e-6, "bar top at its height")
	var walk := lay.solid("carrer_test/0/left")
	check_near(walk.top(), 0.15, 1e-6, "sidewalk top at curb height")
	check(walk.center.z < 0.0, "left of a road running +x is -z (up cross forward)")
	check_near(lay.solid("north_b").top(), 5 * Layout.FLOOR_HEIGHT, 1e-6, "parcel floors")


func test_a_flight_goes_up_the_way_it_is_told() -> void:
	for up: String in ["n", "s", "e", "w"]:
		var doc := LayoutFiles.read_json(STREET, DataReader.new())
		var districts: Array = doc["districts"]
		var first: Dictionary = districts[0]
		var laid: Array = first["surfaces"]
		var flight := {"steps": 5, "rise": 0.18, "tread": 0.4, "up": up}
		var rect := {"x0": 10.0, "x1": 13.0, "z0": -2.0, "z1": 1.0, "elevation": 0.15}
		laid.append(rect.merged({"id": "up_there", "kind": "paving", "stairs": flight}))
		var r := DataReader.new()
		var lay := Layout.from_dict(doc, LayoutFiles.load_registry(r), r)
		check_eq(r.errors, [] as Array[String], "a flight to the %s loads" % up)
		var foot := lay.solid("up_there_1").center
		var top := lay.solid("up_there_5").center
		var way := Vector2(top.x - foot.x, top.z - foot.z).normalized()
		var want: Vector2 = {
			"n": Vector2.UP, "s": Vector2.DOWN, "e": Vector2.RIGHT, "w": Vector2.LEFT
		}[up]
		check(way.is_equal_approx(want), "it climbs %s" % up)
		check_near(top.y - foot.y, 0.18 * 4, 1e-6, "a step at a time")


func test_walk_through_kinds_get_no_collider() -> void:
	var lay := LayoutFiles.load_layout(STREET, DataReader.new())
	check(not lay.solid("bed_plaza").kind.is_solid(), "a flower bed is walk-through")
	check(lay.solid("hydrant_1").kind.is_solid(), "a hydrant is solid")


func test_audit_catches_missing_and_orphan_geometry() -> void:
	var lay := LayoutFiles.load_layout(STREET, DataReader.new())
	var root := GreyboxBuilder.build(lay)
	var hydrant := root.get_node("hydrant_1")
	for c in hydrant.get_children():
		if c is StaticBody3D:
			c.free()
	var orphan := MeshInstance3D.new()
	orphan.set_meta(GreyboxBuilder.META, "ghost_bench")
	root.add_child(orphan)
	var problems := LayoutAudit.audit(lay, root)
	check(_any(problems, "hydrant_1 (hydrant): 0 colliders"), "missing collider found")
	check(_any(problems, "ghost_bench: geometry with no registry solid"), "orphan found")
	root.free()


func test_audit_catches_a_route_through_a_solid() -> void:
	var lay := LayoutFiles.load_layout(STREET, DataReader.new())
	check_eq(LayoutAudit.routes(lay), [] as Array[String], "the street's route is clear")
	var bin := lay.solid("bin_1")
	var route := lay.route("route")
	bin.center = Vector3(44.0, bin.center.y, route[-1].z)  # coord-ok: on the last leg
	var problems := LayoutAudit.routes(lay)
	check(_any(problems, "route route, pair 1: blocked near"), "a bin on the route is caught")


func test_audit_catches_dressing_wider_than_its_collider() -> void:
	var lay := LayoutFiles.load_layout(STREET, DataReader.new())
	var root := GreyboxBuilder.build(lay)
	var hydrant: Node3D = root.get_node("hydrant_1")
	var ground_cover := MeshInstance3D.new()
	var flat := BoxMesh.new()
	flat.size = Vector3(3.0, 0.05, 3.0)
	ground_cover.mesh = flat
	ground_cover.name = "grate"
	ground_cover.position.y = -0.33
	hydrant.add_child(ground_cover)
	var canopy := MeshInstance3D.new()
	var high := BoxMesh.new()
	high.size = Vector3(3.0, 0.2, 3.0)
	canopy.mesh = high
	canopy.name = "canopy"
	canopy.position.y = 2.0
	hydrant.add_child(canopy)
	check_eq(LayoutAudit.dressing_inside(lay, root), [] as Array[String], "flat and high pass")
	var basin := MeshInstance3D.new()
	var wide := CylinderMesh.new()
	wide.top_radius = 1.5
	wide.bottom_radius = 1.5
	wide.height = 0.6
	basin.mesh = wide
	basin.name = "basin"
	hydrant.add_child(basin)
	var problems := LayoutAudit.audit(lay, root)
	check(_any(problems, "hydrant_1 (hydrant): dressing basin reaches"), "a wide basin is caught")
	root.free()


func test_layout_mistakes_are_reported() -> void:
	var r := DataReader.new()
	var reg := LayoutFiles.load_registry(r)
	var doc := LayoutFiles.read_json(STREET, r)
	var districts: Array = doc["districts"]
	var d: Dictionary = districts[0]
	var props: Array = d["props"]
	props.append({"id": "lamp_n1", "kind": "lamppost", "x": 1, "z": 1})
	props.append({"id": "mystery", "kind": "unicorn", "x": 1, "z": 1})
	props.append({"id": "far", "kind": "bollard", "x": 500, "z": 1})
	var parcels: Array = d["parcels"]
	var first: Dictionary = parcels[0]
	var overlap := first.duplicate()
	overlap["id"] = "overlap"
	parcels.append(overlap)
	var anchors: Array = d["anchors"]
	# six barris once named their pigeons this, and no flock landed there
	anchors.append({"id": "pigeon_x", "kind": "pigeon", "x": 1, "z": 1})
	Layout.from_dict(doc, reg, r)
	check(_any(r.errors, "solid lamp_n1: duplicate id"), "duplicate id")
	check(_any(r.errors, "kind unicorn is not in the registry"), "unknown kind")
	check(_any(r.errors, "prop far: lies outside"), "out of bounds")
	check(_any(r.errors, "overlap"), "parcel overlap")
	check(_any(r.errors, "anchor pigeon_x: unknown kind pigeon"), "unknown anchor kind")


func test_registry_mistakes_are_reported() -> void:
	var r := DataReader.new()
	var doc := {
		"version": 1,
		"kinds":
		[
			{"id": "pole_x", "shape": "pole", "rope": "tangle", "body": "solid", "threat": "stops"},
		]
	}
	Registry.from_dict(doc, r)
	check(_any(r.errors, "rope tangle is not one of"), "bad enum word")
	check(_any(r.errors, "a pole needs radius and height"), "missing pole size")
	check(_any(r.errors, "kind building is required"), "required kind")


func _any(lines: Array[String], needle: String) -> bool:
	for line in lines:
		if line.contains(needle):
			return true
	return false
