extends TestCase
## Streets that bend (sim/layout/bend.gd, docs/specs/gracia.md): what a body meets
## is where the houses are drawn, and the street stays as wide as it was.

const GRACIA := "res://data/layouts/gracia_loop.json"
const DOG := 0.3  # m


func _gracia() -> Layout:
	return LayoutFiles.load_layout(GRACIA, DataReader.new())


func test_a_bend_is_straight_between_its_turns() -> void:
	var bend := Bend.new()
	bend.points = PackedVector2Array([Vector2(10, 0), Vector2(20, 2), Vector2(30, 0)])
	check_near(bend.at(5.0), 0.0, 0.0001, "in line before it")
	check_near(bend.at(15.0), 1.0, 0.0001, "half way to the turn")
	check_near(bend.at(20.0), 2.0, 0.0001, "at the turn")
	check_near(bend.at(40.0), 0.0, 0.0001, "in line after it")
	check_near(bend.slope(25.0), -0.2, 0.0001, "and which way it runs")
	check_eq(bend.breaks(0.0, 40.0).size(), 5, "cut at each turn")


func test_walls_are_solid_where_they_are_drawn() -> void:
	var lay := _gracia()
	check(lay.bend != null, "Gràcia's streets bend")
	var town: Array[Solid] = []
	for s in lay.solids:  # not what stands by the walls
		if s.piece_of != "":
			town.append(s)
	for street: Array in [
		["carrer_verdi"], ["carrer_asturies"], ["carrer_lor"], ["carrer_torrijos_s"]
	]:
		var id: String = street[0]
		var paving: Solid = null
		for s in lay.drawn():
			if s.id == id:
				paving = s
		var z := lay.bend.points[0].x if paving.center.z < 180.0 else lay.bend.points[5].x
		var most := 0.0
		for i in 25:
			var here := z + i
			var mid := paving.center.x + lay.bend.at(here)
			most = maxf(most, absf(mid - paving.center.x))
			for side: float in [-1.0, 1.0]:
				var wall := Vector3(mid + side * paving.half.x, 0.15, here)
				var out := Collide.push_out(town, wall, DOG, 1.0)
				var gone := (out.x - wall.x) * -side
				check(absf(gone - DOG) < 0.1, "%s at %d: off the wall by %.2f" % [id, here, gone])
				var clear := wall - Vector3(side * (DOG + 0.05), 0.0, 0.0)
				var held := Collide.push_out(town, clear, DOG, 1.0)
				check(held.distance_to(clear) < 0.02, "%s at %d: free beside it" % [id, here])
				var floor_at := Collide.floor_y(lay.solids, clear, -9.0)
				check_near(floor_at, 0.15, 0.001, "%s at %d: paved to the wall" % [id, here])
		check(most > 2.0, "%s wanders (%.1f m)" % [id, most])


func test_a_house_does_not_vanish_from_across_the_street() -> void:
	var lay := _gracia()
	var city := GreyboxBuilder.build(lay)
	var fader := OcclusionFader.new()
	fader.bind(city, lay)
	for id: String in ["carrer_verdi", "carrer_asturies", "carrer_lor", "carrer_torrijos_s"]:
		var x := lay.solid(id).center.x
		var mid := lay.bend.points[2 if lay.solid(id).center.z < 180.0 else 7].x
		for side: float in [-2.0, 0.0, 2.0]:  # near one wall, in the middle, near the other
			var on := Vector3(x + lay.bend.at(mid) + side, 1.0, mid)
			var back := Vector3(x + lay.bend.at(mid + 9.0) + side, 4.0, mid + 9.0)
			fader.update_from([back], [on], 1.0)
			for m in fader._meshes:
				if m.transparency > 0.01:
					check(false, "%s: %s is not in the way" % [id, m.get_parent().name])
			fader.update_from([on + Vector3(9.0, 3.0, 0.0)], [on], 1.0)
			check(fader._meshes.any(_faded), "%s: from behind a house, it is" % id)
			fader.update_from([on + Vector3.UP * 90.0], [on + Vector3.UP * 80.0], 10.0)
	fader.free()
	city.free()


func _faded(m: MeshInstance3D) -> bool:
	return m.transparency > 0.8


func test_houses_turn_only_where_they_meet() -> void:
	var lay := _gracia()
	var style := GreyboxBuilder.load_style(lay)
	for b in lay.drawn():
		if b.bend == null or b.kind.id != "building":
			continue
		for row in style.houses.rows(b, style):
			if row.along_x:
				check(
					is_zero_approx(b.bend.at(row.near)) and is_zero_approx(b.bend.at(row.far)),
					"%s: a row across the bend stands in line" % b.id
				)
				continue
			for h in row.houses:
				check_eq(b.bend.breaks(h.lo, h.hi).size(), 2, "%s: a straight house" % b.id)


func test_a_layout_without_bends_is_drawn_as_it_is() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/raval.json", DataReader.new())
	check(lay.bend == null and lay.drawn() == lay.solids, "nothing in pieces")
