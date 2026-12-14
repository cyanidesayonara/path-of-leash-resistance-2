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
