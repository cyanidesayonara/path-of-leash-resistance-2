extends TestCase
## Gracia barri budgets (backlog 30): visibility ranges by prop size and
## BoxOccluder3D on buildings, while LayoutAudit still passes.

const GRACIA := "res://data/layouts/gracia_loop.json"


func test_buildings_get_occluders_and_props_get_visibility_ranges() -> void:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(GRACIA, r)
	check_eq(r.errors, [] as Array[String], "gracia_loop loads")
	var built := GreyboxBuilder.build(lay)
	check_eq(LayoutAudit.audit(lay, built), [] as Array[String], "audit passes with occluders")
	var occluders := 0
	var ranged := 0
	var unlimited_buildings := 0
	for child in built.get_children():
		for sub in child.get_children():
			if sub is OccluderInstance3D:
				occluders += 1
			elif sub is MeshInstance3D:
				var mi: MeshInstance3D = sub
				var sid := str(mi.get_meta(GreyboxBuilder.META, ""))
				var s := lay.solid(sid)
				if s != null and s.kind.id == "building":
					check_near(mi.visibility_range_end, 0.0, 1e-6, "building stays visible")
					unlimited_buildings += 1
				elif mi.visibility_range_end > 0.0:
					ranged += 1
	built.free()
	check(occluders >= 10, "buildings carry OccluderInstance3D (%d)" % occluders)
	check(unlimited_buildings == occluders, "every building has an occluder")
	check(ranged >= 50, "street furniture carries visibility ranges (%d)" % ranged)
