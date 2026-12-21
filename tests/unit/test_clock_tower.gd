extends TestCase
## Vila de Gracia's Torre del Rellotge clock tower and rooftop architectural
## dressing (cornices + chimneys), passing LayoutAudit cleanly.

const TIER := "full"  # a few seconds: the fast tier stays under 30 s


func test_vila_clock_tower_and_roof_cornices_pass_layout_audit() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/gracia_loop.json", DataReader.new())
	var built := GreyboxBuilder.build(lay)
	check_eq(LayoutAudit.audit(lay, built), [] as Array[String], "gracia audit passes")
	var tower := built.get_node_or_null("vila_clock_kiosk")
	check(tower != null, "vila_clock_kiosk node exists")
	check(tower.get_child_count() >= 8, "clock tower has shaft, rings, 4 clock faces and belfry")
	built.free()
