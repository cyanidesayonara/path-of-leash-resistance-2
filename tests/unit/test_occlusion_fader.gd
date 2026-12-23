extends TestCase
## The camera fade takes a solid's dressing with it: a building between the
## camera and the dog fades its balconies, laundry and cornice too, so none
## of them is left hanging in the air (the look-first pass, 2026-12-14).


func test_a_building_fades_with_its_dressing() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/gotic.json", DataReader.new())
	var built := GreyboxBuilder.build(lay)
	var fader := OcclusionFader.new()
	fader.bind(built, lay)
	var node: Node3D = built.get_node("reial_west")
	var main: MeshInstance3D = null
	for c in node.get_children():
		if c is MeshInstance3D and c.has_meta(GreyboxBuilder.META):
			main = c
	var names: Array[String] = []
	for g in fader.dressing_of(main):
		names.append(String(g.name))
	check(names.has("Balconies"), "balconies fade with the building (%s)" % [names])
	check(names.size() >= 3, "cornice and chimney too")
	check(not names.has(String(main.name)), "the building is not its own dressing")
	var bench: MeshInstance3D = null
	for c in built.get_node("reial_cafe_t1").get_children():
		if c is MeshInstance3D and c.has_meta(GreyboxBuilder.META):
			bench = c
	check(fader.dressing_of(bench).is_empty(), "a kind that never fades has no dressing list")
	fader.free()
	built.free()


## A tree in the way fades by its crown, not only its trunk: zoomed out with
## the player's wheel, the camera looked through a plane tree's leaves and
## saw nothing else (backlog 59's capture).
func test_a_crown_in_the_way_fades_its_tree() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/test_street.json", DataReader.new())
	var built := GreyboxBuilder.build(lay)
	var fader := OcclusionFader.new()
	fader.bind(built, lay)
	var trunk: MeshInstance3D = null
	var at := -1
	for i in fader._meshes.size():
		if str(fader._meshes[i].get_meta(GreyboxBuilder.META, "")) == "tree_plaza":
			trunk = fader._meshes[i]
			at = i
	check(trunk != null and not fader.dressing_of(trunk).is_empty(), "the tree has a crown")
	var bare := OcclusionFader.placed(trunk) * trunk.get_aabb()
	var whole := bare
	for b: AABB in fader.boxes_of(at):
		whole = whole.merge(b)
	check(whole.size.x > bare.size.x * 3.0, "its box takes the crown in")
	# A line of sight through the crown, wide of the trunk.
	var c := whole.get_center()
	c.y = whole.end.y - whole.size.y * 0.2
	c.x += bare.size.x * 0.5 + (whole.size.x - bare.size.x) * 0.2
	var eye := c + Vector3(0.0, 0.0, -12.0)
	var target := c + Vector3(0.0, 0.0, 12.0)
	var through_trunk: Variant = bare.intersects_segment(eye, target)
	check(through_trunk == null, "the line misses the trunk")
	for _i in 30:
		fader.update_from([eye] as Array[Vector3], [target] as Array[Vector3], 1.0 / 60.0)
	check(trunk.transparency > 0.5, "and the tree fades (%.2f)" % trunk.transparency)
	fader.free()
	built.free()


## A dog along a wall under its balconies does not fade the building: the
## dressing has boxes of its own, up the facade, not one box over the whole
## of it (the camera review's finding). Streets here run along x, so the
## fronts face z. Headless, a MultiMesh's box is empty; the cornice and
## the roof's boxes, which stand out all round, are what this tries.
func test_a_dog_under_the_balconies_does_not_fade_the_facade() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/test_street.json", DataReader.new())
	var built := GreyboxBuilder.build(lay)
	var fader := OcclusionFader.new()
	fader.bind(built, lay)
	var tried := 0
	for i in fader._meshes.size():
		var boxes := fader.boxes_of(i)
		if boxes.size() < 2:
			continue
		var own := boxes[0]
		var m := fader._meshes[i]
		for out: Vector3 in [Vector3.BACK, Vector3.FORWARD]:
			var c := own.get_center()
			var face := c + out * own.size.z * 0.5
			var target := Vector3(c.x, own.position.y + 0.4, face.z) + out * 0.2
			var eye := target + out * 8.0 + Vector3.UP * 6.0
			for other in fader._meshes:
				other.transparency = 0.0
			for _i in 30:
				fader.update_from([eye] as Array[Vector3], [target] as Array[Vector3], 1.0 / 60.0)
			var name_of := str(m.get_meta(GreyboxBuilder.META, ""))
			check(
				m.transparency < 0.05, "%s %s stays solid (%.2f)" % [name_of, out, m.transparency]
			)
			tried += 1
	check(tried > 0, "the street has dressed facades to try")
	fader.free()
	built.free()


## The web's renderer draws nothing half see-through, so there a building in
## the way is left out whole, keeps its shadow and comes back as it was.
func test_the_web_leaves_out_a_building_in_the_way() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/gotic.json", DataReader.new())
	var built := GreyboxBuilder.build(lay)
	var fader := OcclusionFader.new()
	fader.bind(built, lay)
	var main: MeshInstance3D = null
	for c in built.get_node("reial_west").get_children():
		if c is MeshInstance3D and c.has_meta(GreyboxBuilder.META):
			main = c
	var all := fader.dressing_of(main)
	all.append(main)
	var before: Array[Vector2i] = []
	for g in all:
		before.append(Vector2i(int(g.cast_shadow), int(g.visible)))
	var box := OcclusionFader.placed(main) * main.get_aabb()
	var mid := box.get_center()
	var out := Vector3(box.size.x + 5.0, 0.0, 0.0)
	var was := OcclusionFader.compatibility
	for web: bool in [false, true]:
		OcclusionFader.compatibility = web
		for i in 60:
			fader.update_from([mid + out], [mid - out], 1.0 / 60.0)
		const ONLY := GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		check_eq(main.cast_shadow == ONLY, web, "only its shadow is left on the web")
		for g in all:
			check(not web or not g.visible or g.cast_shadow == ONLY, "%s is out too" % g.name)
		for i in 240:
			fader.update_from([mid + out], [mid + out * 2.0], 1.0 / 60.0)
		for i in all.size():
			var now := Vector2i(int(all[i].cast_shadow), int(all[i].visible))
			check_eq(now, before[i], "%s comes back as it was" % all[i].name)
	OcclusionFader.compatibility = was
	fader.free()
	built.free()
