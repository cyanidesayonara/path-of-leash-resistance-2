extends TestCase
## The Gracia five-plaza block-out (backlog 29, docs/specs/gracia.md):
## loads clean, passes LayoutAudit.audit and LayoutAudit.routes, keeps the
## open south diorama front, frames in Overview, and the human walks the loop.

const TIER := "full"  # a few seconds: the fast tier stays under 30 s

const GRACIA := "res://data/layouts/gracia_loop.json"
const SOUTH_FRONT_Z := 295.0


func test_gracia_loads_audits_and_keeps_diorama_front() -> void:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(GRACIA, r)
	check_eq(r.errors, [] as Array[String], "gracia_loop loads")
	var built := GreyboxBuilder.build(lay)
	check_eq(LayoutAudit.audit(lay, built), [] as Array[String], "layout audit passes")
	check_eq(LayoutAudit.routes(lay), [] as Array[String], "route audit passes")
	built.free()
	for id: String in [
		"plaza_vila", "plaza_sol", "plaza_diamant", "plaza_virreina", "plaza_revolucio"
	]:
		check(lay.anchors.has(id), "has plaza anchor %s" % id)
	for s in lay.solids:
		if s.kind.id == "building":
			check(
				s.center.z + s.half.z <= SOUTH_FRONT_Z + 0.01,
				"no building in south diorama front: %s" % s.id
			)
	var pose := Overview.pose(lay.world_bounds, lay.ground_y, 0.0, 58.0)
	check(pose[0].y > 80.0, "overview pulls high enough to frame the barri")
