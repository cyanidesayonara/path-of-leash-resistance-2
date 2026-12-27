extends TestCase
## Streets that bend (sim/layout/bend.gd, docs/specs/layout.md, bend): what a body
## meets is where the houses are drawn, and no street is pinched.

const TIER := "full"
const BENT: Array[String] = ["gracia_loop", "gotic", "raval", "badalona"]
const DOG := 0.3  # m
const PINCHED := 7.0  # m, what a street that bends is wide at least
const NARROWS := 0.75  # of how wide it was: one side of a street may stand straight


func _town(name: String) -> Layout:
	return LayoutFiles.load_layout("res://data/layouts/%s.json" % name, DataReader.new())


func _line(points: Array[Vector2]) -> PackedVector2Array:
	return PackedVector2Array(points)


func test_a_bend_is_straight_between_its_turns() -> void:
	var line := _line([Vector2(10, 0), Vector2(20, 2), Vector2(30, 0)])
	check_near(Bend.at(line, 5.0), 0.0, 0.0001, "in line before it")
	check_near(Bend.at(line, 15.0), 1.0, 0.0001, "half way to the turn")
	check_near(Bend.at(line, 20.0), 2.0, 0.0001, "at the turn")
	check_near(Bend.at(line, 40.0), 0.0, 0.0001, "in line after it")
	check_near(Bend.slope(line, 25.0), -0.2, 0.0001, "and which way it runs")
	check_eq(Bend.breaks(line, _line([]), 0.0, 40.0).size(), 5, "cut at each turn")


func test_what_lies_between_two_sides_goes_in_proportion() -> void:
	var bend := Bend.new()
	bend.rect = Rect2(0, 0, 10, 40)
	bend.west = _line([Vector2(0, 0), Vector2(20, 2), Vector2(40, 0)])
	bend.south = _line([Vector2(0, 0), Vector2(5, -1), Vector2(10, 0)])
	check_vec_near(bend.carry(Vector3(0, 0, 20)), Vector3(2, 0, 20), 0.001, "the wall that bends")
	check_vec_near(bend.carry(Vector3(5, 0, 20)), Vector3(6, 0, 19.5), 0.001, "half way in")
	check_vec_near(
		bend.carry(Vector3(10, 0, 20)), Vector3(10, 0, 20), 0.001, "the one that does not"
	)


func test_paving_goes_off_only_beside_what_does() -> void:
	var line := _line([Vector2(0, 0), Vector2(20, 2), Vector2(40, 0)])
	var edge := Bend.only(line, [Vector2(32, 36), Vector2(10, 30)])
	check_near(Bend.at(edge, 9.0), 0.0, 0.0001, "on the square before the block")
	check_near(Bend.at(edge, 10.0), 1.0, 0.0001, "at its corner")
	check_near(Bend.at(edge, 20.0), 2.0, 0.0001, "along it")
	check_near(Bend.at(edge, 31.0), 0.0, 0.0001, "and past it")


func test_walls_are_solid_where_they_are_drawn() -> void:
	for name in BENT:
		var lay := _town(name)
		check(not lay.bent.is_empty(), "%s: its streets bend" % name)
		var most := 0.0
		for b in lay.drawn():
			if b.kind.id != "building" or b.bend == null:
				continue
			var pieces: Array[Solid] = []
			for s in lay.solids:
				if s.piece_of == b.id:
					pieces.append(s)
			most = maxf(most, maxf(b.bend.most().x, b.bend.most().y))
			for side in 4:
				_along_wall(name, b, pieces, side)
		check(most > 1.2, "%s: and not by a little (%.1f m)" % [name, most])


## Every meter of one side of a block: a body on the wall is put out of it, and one
## beside it stands free.
func _along_wall(name: String, b: Solid, pieces: Array[Solid], side: int) -> void:
	var r := b.bend.rect
	var out: Vector3 = [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK][side]
	var along := Vector3(absf(out.z), 0.0, absf(out.x))
	var mid := Vector3(r.get_center().x, 0.15, r.get_center().y)
	var half := Vector3(r.size.x * 0.5, 0.0, r.size.y * 0.5)
	var long := along.dot(half)
	var a := -long + 1.013  # not on the joint of two boxes
	while a < long - 1.0:
		var wall := b.bend.carry(mid + out * absf(out.dot(half)) * 0.9999 + along * a)
		var here := "%s: %s, side %d at %.0f" % [name, b.id, side, a + long]
		var gone := (Collide.push_out(pieces, wall, DOG, 1.0) - wall).dot(out)
		check(absf(gone - DOG) < 0.12, "%s: off the wall by %.2f" % [here, gone])
		var clear := wall + out * (DOG + 0.06)
		var held := Collide.push_out(pieces, clear, DOG, 1.0)
		check(held.distance_to(clear) < 0.03, "%s: free beside it" % here)
		a += 1.0


func test_no_street_is_pinched_and_all_are_paved_to_the_wall() -> void:
	for name in BENT:
		var lay := _town(name)
		var town: Array[Solid] = []
		for s in lay.solids:
			if s.kind.id == "building":
				town.append(s)
		var walls := SolidGrid.new(town)
		for street in lay.bent:
			var along_x := street.bend.along_x()
			var long := street.half.x if along_x else street.half.z
			for i in floori(long * 2.0) - 1:
				var a := -long + i + 0.5
				var c := street.center + (Vector3(a, 0, 0) if along_x else Vector3(0, 0, a))
				var across := Vector3.BACK if along_x else Vector3.RIGHT
				var low := _to_wall(walls, c, -across)
				var high := _to_wall(walls, c, across)
				var here := "%s: %s at %d" % [name, street.id, i]
				var wide := (street.half.z if along_x else street.half.x) * 2.0
				if low > 0.0 and high > 0.0:
					check(
						low + high > minf(PINCHED, wide * NARROWS),
						"%s: %.1f m" % [here, low + high]
					)
				for way: float in [-low, high]:
					if absf(way) > 0.0 and absf(way) < wide:
						var at := c + across * (way - signf(way) * 0.1)
						check_near(
							Collide.floor_y(lay.solids, at, -9.0), 0.15, 0.001, "%s: paved" % here
						)


## m from `at` to the first wall that way, 0 where there is none near.
func _to_wall(town: SolidGrid, at: Vector3, way: Vector3) -> float:
	var on := Vector3(at.x, 1.0, at.z)
	for i in 80:
		var here := on + way * (i * 0.1)
		if Collide.push_out_near(town, here, 0.05, 1.0).distance_to(here) > 0.001:
			return i * 0.1
	return 0.0


func test_a_house_does_not_vanish_from_across_the_street() -> void:
	for name in BENT:
		var lay := _town(name)
		var city := GreyboxBuilder.build(lay)
		var fader := OcclusionFader.new()
		fader.bind(city, lay)
		var town: Array[Solid] = []
		for s in lay.solids:
			if s.kind.id == "building":
				town.append(s)
		var walls := SolidGrid.new(town)
		for street in lay.bent:
			var along_x := street.bend.along_x()
			var along := Vector3.RIGHT if along_x else Vector3.BACK
			var across := Vector3.BACK if along_x else Vector3.RIGHT
			var on := Vector3(street.center.x, 1.0, street.center.z)
			var low := _to_wall(walls, on, -across)
			var high := _to_wall(walls, on, across)
			if low == 0.0 or high == 0.0:
				continue
			for share: float in [0.36, 0.5, 0.64]:  # to one wall, in the middle, to the other
				var dog := on + across * lerpf(-low, high, share)
				var eye := dog + along * 3.0 + Vector3.UP * 3.0
				eye += street.bend.carry(on + along * 3.0) - street.bend.carry(on) - along * 3.0
				fader.update_from([eye], [dog], 1.0)
				for m in fader._meshes:
					var id := str(m.get_parent().name)
					var house := town.any(func(h: Solid) -> bool: return id in [h.id, h.piece_of])
					if house and m.transparency > 0.01:
						check(false, "%s, %s: %s is not in the way" % [name, street.id, id])
				fader.update_from([dog + Vector3.UP * 90.0], [dog + Vector3.UP * 80.0], 10.0)
			fader.update_from([on + across * (high + 3.0) + Vector3.UP * 3.0], [on], 1.0)
			check(
				fader._meshes.any(_faded), "%s, %s: from behind a house, it is" % [name, street.id]
			)
			fader.update_from([on + Vector3.UP * 90.0], [on + Vector3.UP * 80.0], 10.0)
		fader.free()
		city.free()


func _faded(m: MeshInstance3D) -> bool:
	return m.transparency > 0.8


func test_houses_turn_only_where_they_meet() -> void:
	for name in BENT:
		var lay := _town(name)
		var style := GreyboxBuilder.load_style(lay)
		for b in lay.drawn():
			if b.bend == null or b.kind.id != "building":
				continue
			for row in style.houses.rows(b, style):
				var ends := b.bend.turns(not row.along_x, row.near, row.far)
				check(
					row.inside or ends.size() == 2,
					"%s: %s: the end of a row is straight" % [name, b.id]
				)
				for h in row.houses:
					var turns := b.bend.turns(row.along_x, h.lo, h.hi)
					check_eq(turns.size(), 2, "%s: %s: a straight house" % [name, b.id])
					check(
						h.hi - h.lo > style.houses.plot.x - style.bay_width * 0.51,
						"%s: %s: no sliver" % [name, b.id]
					)


func test_a_layout_without_bends_is_drawn_as_it_is() -> void:
	var lay := _town("sagrada_familia")
	check(lay.bent.is_empty() and lay.drawn() == lay.solids, "nothing in pieces")
