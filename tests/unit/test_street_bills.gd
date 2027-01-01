extends TestCase
## Bills on walls and lampposts (docs/specs/barri-style.md, Bills).

const RAVAL := "res://data/layouts/raval.json"


func test_the_sheet_has_a_bill_in_every_cell() -> void:
	var sheet := StreetBills.SHEET.get_image()
	if sheet.is_compressed():
		sheet.decompress()
	check_eq(int(StreetBills.CELLS.x * StreetBills.CELLS.y), StreetBills.COUNT, "as many as cells")
	var cell := Vector2(sheet.get_size()) / StreetBills.CELLS
	for n in StreetBills.COUNT:
		var at := Vector2(n % int(StreetBills.CELLS.x), floorf(n / StreetBills.CELLS.x))
		var corner := Vector2i(at * cell)
		check(sheet.get_pixelv(corner + Vector2i(cell * 0.3)).a > 0.9, "bill %d is printed" % n)
		check(sheet.get_pixelv(corner).a < 0.5, "and has nothing of the next one")


func test_walls_have_rows_of_them_where_there_is_room() -> void:
	var hung: Array[Vector2] = []
	var place := func(along: float, up: float, _lean: float) -> void:
		hung.append(Vector2(along, up))
	var what := StreetBills.on_wall(["a wall"], 2.0, 6.0, place)
	check(what.size() >= 3, "a row (%d)" % what.size())
	check_eq(what.size(), hung.size(), "one place for each")
	var half := StreetBills.ON_WALL * 0.5
	for i in hung.size():
		check(hung[i].x - half.x >= 2.0 and hung[i].x + half.x <= 6.0, "within the room there is")
		check(hung[i].y - half.y > 0.4, "off the ground")
		for j in i:
			var off := (hung[i] - hung[j]).abs()
			check(off.x > half.x * 2.0 or off.y > half.y * 1.9, "none over another")
	hung.clear()
	check(StreetBills.on_wall(["a wall"], 2.0, 2.9, place).is_empty(), "none where there is not")


func test_some_posts_have_them() -> void:
	var lay := LayoutFiles.load_layout(RAVAL, DataReader.new())
	var built := GreyboxBuilder.build(lay)
	var posts := 0
	for s in lay.solids:
		posts += 1 if s.kind.id == "lamppost" else 0
	var bills := built.find_children("Bills", "MeshInstance3D", true, false)
	check(
		bills.size() > posts / 5.0 and bills.size() < posts * 0.9,
		"%d of %d" % [bills.size(), posts]
	)
	for mi: MeshInstance3D in bills:
		var box := mi.mesh.get_aabb()
		check(box.size.x < 0.3 and box.size.z < 0.3, "close round the post")
	built.free()
