extends TestCase
## A house that turns see-through shows a floor (world/house_floors.gd), not the
## pale ground of the city beyond.


func test_every_house_has_a_floor_under_the_street() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/gotic.json", DataReader.new())
	var root := Node3D.new()
	HouseFloors.add(root, lay)
	var made := root.get_child(0) as MeshInstance3D
	var faces := made.mesh.get_faces()
	var houses := 0
	for b in lay.drawn():
		if b.kind.id != "building":
			continue
		houses += 1
		var mid := b.center if b.bend == null else b.bend.carry(b.center)
		var on := false
		for i in range(0, faces.size(), 3):
			var hit: Variant = Geometry3D.segment_intersects_triangle(
				mid + Vector3.UP * 60.0,
				mid + Vector3.DOWN * 60.0,
				faces[i],
				faces[i + 1],
				faces[i + 2]
			)
			if hit != null:
				var at: Vector3 = hit
				on = on or (at.y < Houses.GROUND and at.y > Houses.GROUND - 0.1)
		check(on, "%s has a floor just under the street" % b.id)
	check(houses > 20, "houses to look at")
	root.free()
