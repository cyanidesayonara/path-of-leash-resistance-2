extends TestCase
## Barri dressing (terrace umbrellas, garland pennants) and golden-scene ambient
## life (circling swifts, floating dust motes) (backlogs 37-38).


func test_ambient_life_animates_swifts_and_motes() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/placa_del_sol.json", DataReader.new())
	var amb := AmbientLife.new()
	amb.bind(lay)
	check_eq(amb._swifts.instance_count, AmbientLife.SWIFT_COUNT, "12 Mediterranean swifts")
	check_eq(amb._motes.instance_count, AmbientLife.MOTE_COUNT, "48 sunlit dust motes")
	var p0 := amb.swift_position(0)
	amb.update(1.0)
	var p1 := amb.swift_position(0)
	check(p0.distance_to(p1) > 1.0, "swifts soar across the plaza")
	amb.free()


func test_terrace_umbrellas_and_garland_pennants_pass_layout_audit() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/gracia_loop.json", DataReader.new())
	var built := GreyboxBuilder.build(lay)
	check_eq(
		LayoutAudit.audit(lay, built), [] as Array[String], "gracia audit passes with dressing"
	)
	built.free()
