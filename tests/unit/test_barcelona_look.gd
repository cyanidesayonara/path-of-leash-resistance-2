extends TestCase
## Barcelona look pass (docs/ART_DIRECTION.md): Panot de flor paving, Catalan
## facade shader, asphalt road shader, sculpted trees/furniture and diorama
## plinth all pass LayoutAudit cleanly.

const PLAZA := "res://data/layouts/placa_del_sol.json"


func test_barcelona_dressing_applies_shaders_and_passes_audit() -> void:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(PLAZA, r)
	check_eq(r.errors, [] as Array[String], "plaza loads")
	var built := GreyboxBuilder.build(lay)
	check_eq(LayoutAudit.audit(lay, built), [] as Array[String], "audit passes with dressing")
	var shader_meshes := 0
	for n in built.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if mi.get_active_material(0) is ShaderMaterial:
			shader_meshes += 1
	built.free()
	check(shader_meshes >= 10, "world uses Barcelona shaders (%d meshes)" % shader_meshes)
	var uvs := RopeView.tube_uv(RopeView.ring_count(RopeSim.N), RopeView.SIDES)
	check_eq(uvs.size(), RopeView.ring_count(RopeSim.N) * RopeView.SIDES, "rope UVs match rings")


func test_evening_blend_lights_facade_windows_and_lamps() -> void:
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	var built := GreyboxBuilder.build(lay)
	BarcelonaDressing.set_evening(built, 1.0)
	var lit_facades := 0
	for n in built.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if mi.material_override is ShaderMaterial:
			var sm: ShaderMaterial = mi.material_override
			if sm.shader == BarcelonaDressing.FACADE_SHADER:
				var ev: float = sm.get_shader_parameter("evening")
				check_near(ev, 1.0, 1e-3, "facade evening uniform set to 1.0")
				lit_facades += 1
				break
	check(lit_facades >= 1, "found facade material to light")
	built.free()
