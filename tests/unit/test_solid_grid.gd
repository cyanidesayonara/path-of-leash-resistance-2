extends TestCase
## SolidGrid gives Collide the same answers as every solid, bit for bit:
## bodies collide through it, so a solid it left out would move a replay.

const STREET := "res://data/layouts/test_street.json"


func test_the_street_collides_the_same_through_the_grid() -> void:
	var lay := LayoutFiles.load_layout(STREET, DataReader.new())
	check(lay.solids.size() > 10, "the street has solids to leave out")
	# Off the cell grid, so points fall at every offset within a cell.
	_check_same(lay.solids, _box_round(lay.solids, 2.03), 0.67)


func test_yawed_boxes_poles_and_cell_edges_collide_the_same() -> void:
	var solids: Array[Solid] = []
	var wall := _kind("wall", KindRecord.Shape.BOX)
	var pole := _kind("bollard", KindRecord.Shape.POLE)
	var ground := _kind("slab", KindRecord.Shape.GROUND)
	# A long yawed wall across several cells, a pole on a cell corner, and a
	# kerb slab, all under SolidGrid.CELL = 4 m.
	solids.append(Solid.make("w", wall, "", Vector3(5.0, 1.0, 3.0), Vector3(6.0, 1.0, 0.2), 0.7))
	solids.append(Solid.make("p", pole, "", Vector3(4.0, 0.45, 4.0), Vector3(0.1, 0.45, 0.1)))
	solids.append(
		Solid.make("g", ground, "", Vector3(2.0, 0.075, -2.0), Vector3(5.0, 0.075, 2.0), -0.3)
	)
	_check_same(solids, Vector4(-6.0, -6.0, 14.0, 12.0), 0.13)


func test_a_push_past_the_margin_falls_back_to_every_solid() -> void:
	var solids: Array[Solid] = []
	var wall := _kind("wall", KindRecord.Shape.BOX)
	# Deep inside a 6 m block a body is pushed out farther than NEAR_MARGIN.
	solids.append(Solid.make("b", wall, "", Vector3.ZERO, Vector3(3.0, 1.0, 3.0)))
	var grid := SolidGrid.new(solids)
	var p := Vector3(0.4, 0.0, 0.2)
	var out := Collide.push_out_near(grid, p, 0.25, 0.5)
	check(absf(out.x - p.x) > Collide.NEAR_MARGIN, "the push carried it past the margin")
	check_eq(out, Collide.push_out(solids, p, 0.25, 0.5), "and still matches every solid")


func _check_same(solids: Array[Solid], area: Vector4, step: float) -> void:
	var grid := SolidGrid.new(solids)
	var pushes := 0
	var differ := 0
	var x := area.x
	while x <= area.z:
		var z := area.y
		while z <= area.w:
			for y: float in [0.0, 0.15]:
				var p := Vector3(x, y, z)
				for r: float in [HumanSim.RADIUS, DogSim.RADIUS]:
					var full := Collide.push_out(solids, p, r, HumanSim.HEIGHT)
					var near := Collide.push_out_near(grid, p, r, HumanSim.HEIGHT)
					if full != p:
						pushes += 1
					if full != near:
						differ += 1
				if Collide.floor_y(solids, p, -1.0) != Collide.floor_near(grid, p, -1.0):
					differ += 1
			z += step
		x += step
	check(pushes > 100, "%d pushes, so the test touches the solids" % pushes)
	check_eq(differ, 0, "the grid's answers match every solid's")


static func _box_round(solids: Array[Solid], pad: float) -> Vector4:
	var b := Vector4(INF, INF, -INF, -INF)
	for s in solids:
		b = Vector4(
			minf(b.x, s.center.x - pad),
			minf(b.y, s.center.z - pad),
			maxf(b.z, s.center.x + pad),
			maxf(b.w, s.center.z + pad)
		)
	return b


static func _kind(id: String, shape: KindRecord.Shape) -> KindRecord:
	var k := KindRecord.new()
	k.id = id
	k.shape = shape
	return k
