extends TestCase
## Barceloneta beach barri (M5 Season 1): layout audit, mission goals,
## 120-tick sim soak, and Metro L4 unlock.


func test_barceloneta_layout_mission_and_sim_step() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission("res://data/missions/barceloneta_walk.json", r)
	check(r.errors.is_empty(), "barceloneta_walk loads without errors: %s" % str(r.errors))
	var mission: Mission = got[0]
	var layout: Layout = got[1]
	check(mission != null and layout != null, "mission and layout both loaded")
	if mission == null or layout == null:
		return
	check_eq(mission.goals.size(), 5, "five Barceloneta beach goals")
	var built := GreyboxBuilder.build(layout)
	check_eq(LayoutAudit.audit(layout, built), [] as Array[String], "layout audit passes")
	check_eq(LayoutAudit.routes(layout), [] as Array[String], "route audit passes")
	built.free()
	var w := SimWorld.new(7, 1, layout)
	w.start_mission(mission)
	var idle: Array[InputFrame] = [InputFrame.make(Vector2.ZERO, 0)]
	for _i in 120:
		w.step(idle)
	check(w.dogs[0].position.is_finite(), "dog position finite after 120 ticks")
	check(w.humans[0].position.is_finite(), "human position finite after 120 ticks")
	check(w.mission.state == MissionSim.State.PLAYING, "mission stays live on opening walk")


func test_barceloneta_uses_sea_shader_and_palm_fronds() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/barceloneta.json", DataReader.new())
	var built := GreyboxBuilder.build(lay)
	var sea_shader_ok := false
	var crown: MeshInstance3D = null
	for c in built.get_children():
		if not c.has_meta(GreyboxBuilder.META):
			continue
		var sid: String = c.get_meta(GreyboxBuilder.META)
		if sid == "sea_water_med":
			for sub in c.get_children():
				if sub is MeshInstance3D:
					var mi: MeshInstance3D = sub
					if mi.material_override is ShaderMaterial:
						var sm: ShaderMaterial = mi.material_override
						sea_shader_ok = sm.shader == BarcelonaDressing.SEA_SHADER
		elif sid == "palm_c1":
			crown = c.get_node_or_null("Crown")
	check(sea_shader_ok, "Barceloneta sea uses animated med_sea.gdshader")
	check(crown != null, "a Passeig palm has a crown")
	var fronds := false
	for i in crown.mesh.get_surface_count():
		var leaf := crown.mesh.surface_get_material(i) as ShaderMaterial
		fronds = fronds or (leaf != null and leaf.shader == BarriTrees.FROND_SHADER)
	check(fronds, "of fronds that sway")
	built.free()


func test_volleyball_nets_sit_overhead() -> void:
	for path: String in ["res://data/layouts/barceloneta.json", "res://data/layouts/badalona.json"]:
		var lay := LayoutFiles.load_layout(path, DataReader.new())
		var found := false
		for s in lay.solids:
			if s.kind.id == "garland" and s.id.begins_with(BeachDressing.VOLLEY):
				found = true
				check(
					s.bottom() >= 2.0,
					"%s %s sits overhead (bottom %.2f)" % [path, s.id, s.bottom()]
				)
		check(found, "%s has a volleyball net" % path)
