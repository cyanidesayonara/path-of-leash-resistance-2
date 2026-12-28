extends TestCase
## Badalona's Rambla (docs/specs/badalona.md): its palms, its statues and
## terraces, the arch over the main street, the wires over the line and the
## station.


func _layout() -> Layout:
	return LayoutFiles.load_layout("res://data/layouts/badalona.json", DataReader.new())


## The Rambla's two rows of palms, and what else is its own.
func test_the_rambla_has_two_full_rows_of_palms() -> void:
	var lay := _layout()
	var rows: Dictionary[bool, PackedFloat64Array] = {}
	for s in lay.solids:
		if s.id.begins_with("bad_palm_"):
			var north := s.center.z < 91.0
			var row: PackedFloat64Array = rows.get(north, PackedFloat64Array())
			row.append(s.center.x)
			rows[north] = row
	for north: bool in [true, false]:
		check(rows[north].size() >= 18, "%d palms in a row" % rows[north].size())
	for id: String in ["roca", "nens", "bad_arch_0", "bad_shade_0"]:
		check(lay.solid(id) != null, "%s stands there" % id)
	var here := lay.solid("bad_arch_0").center
	var there := lay.solid("bad_arch_1").center
	check_near(there.x - here.x, RamblaFurniture.ARCH_WIDE, 0.01, "the arch lands on its post")
	for n: int in [0, 1, 3, 4, 6]:
		var wide := lay.solid("bad_shade_%d" % (n + 1)).center.x
		wide -= lay.solid("bad_shade_%d" % n).center.x
		check_near(wide, RamblaFurniture.SHADE_WIDE, 0.01, "and canvas %d on its box" % n)


func test_the_wires_clear_the_trains_and_stay_in_the_line() -> void:
	var lay := _layout()
	var root := Node3D.new()
	Catenary.add(root, lay)
	var masts: MeshInstance3D = root.get_node("CatenaryMasts")
	var wires: MeshInstance3D = root.get_node("CatenaryWires")
	var line := PaleRails.bed(lay)
	var box := masts.mesh.get_aabb()
	check(box.position.z > line.position.y, "the masts are inside its walls")
	check(box.end.z < line.end.y, "and so are their arms")
	var rails := lay.anchor(CoastTrain.WEST).y
	var roof := rails + CoastLife.FOOT + CoastLife.CAR.y
	var low := wires.mesh.get_aabb().position.y + lay.ground_y
	check(low > roof + 0.2, "a train goes under: %.2f m over %.2f" % [low, roof])
	root.free()


func test_the_station_is_on_its_own_ground() -> void:
	var lay := _layout()
	var s := lay.solid("bad_station")
	var box := StationHouse.mesh(s, {}).get_aabb()
	check(box.size.x <= s.half.x * 2.0 + 0.7, "as wide as its parcel, and a cornice")
	check(box.position.y > -s.half.y - 0.01, "its feet on the ground")
	check(StationHouse.CANOPY_Y - 0.11 > 2.6, "its canopy is over a head")
	check(StationHouse.ROOF - 1.2 > 1.7, "and so are the platform's boards")
