extends TestCase
## The time of year (world/seasons.gd, docs/specs/weather.md, Seasons): plane
## trees turn and drop their leaves in autumn and are bare in winter, and the
## other trees and other walks stay as they are.

const GRACIA := "res://data/layouts/gracia_loop.json"


func _built(season: String) -> Array:
	var lay := LayoutFiles.load_layout(GRACIA, DataReader.new())
	lay.season = season
	return [lay, GreyboxBuilder.build(lay)]


func _crowns(city: Node3D) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for mi: MeshInstance3D in city.find_children("Crown", "MeshInstance3D", true, false):
		out.append(mi)
	return out


func _bits(city: Node3D) -> int:
	var n := 0
	for mm: MultiMeshInstance3D in city.find_children("Bits_*", "MultiMeshInstance3D", true, false):
		n += mm.multimesh.instance_count
	return n


func test_the_planes_of_gracia_through_the_year() -> void:
	var greens := 0
	var crowns: Dictionary[String, int] = {}
	var lying: Dictionary[String, int] = {}
	var shades: Dictionary[Material, bool] = {}
	for season: String in ["", Seasons.AUTUMN, Seasons.WINTER]:
		var got := _built(season)
		var city: Node3D = got[1]
		var all := _crowns(city)
		crowns[season] = all.size()
		lying[season] = _bits(city)
		if season == Seasons.AUTUMN:
			for mi in all:
				shades[mi.material_override] = true
				var mat: ShaderMaterial = mi.material_override
				var light: Color = mat.get_shader_parameter("leaf_light")
				greens += int(light.g > light.r)
		city.free()
	check(crowns[""] > 10, "Gràcia has plane trees (%d)" % crowns[""])
	check_eq(crowns[Seasons.AUTUMN], crowns[""], "as many crowns in autumn")
	check(shades.size() >= 4, "in several shades (%d)" % shades.size())
	check(greens * 3 < crowns[""], "few of them green still (%d)" % greens)
	check(crowns[Seasons.WINTER] < crowns[""], "bare in winter")
	check(lying[Seasons.AUTUMN] > lying[""] * 1.3, "leaves lie everywhere in autumn")


func test_leaves_come_down_in_autumn_only() -> void:
	var lay := LayoutFiles.load_layout(GRACIA, DataReader.new())
	var style := GreyboxBuilder.load_style(lay)
	check(FallingLeaves.open(lay, style) == null, "none in summer")
	lay.season = Seasons.AUTUMN
	var f := FallingLeaves.open(lay, GreyboxBuilder.load_style(lay))
	var tree := f.trees[0]
	var dog := Vector3(tree.x, tree.y, tree.z)
	var highest := -INF
	var lowest := INF
	for _k in 300:
		f.update(1.0 / 30.0, dog)
		for i in FallingLeaves.COUNT:
			var at := MeshSpots.at(f.multimesh, i).origin
			highest = maxf(highest, at.y)
			if at.y > dog.y - 50.0:  # the ones not let go yet wait far below
				lowest = minf(lowest, at.y)
	check(highest > dog.y + 3.0, "from up in the crowns")
	check(lowest >= dog.y, "down to the street and no further (%.2f)" % lowest)
	f.free()


func test_a_mission_sets_the_season_of_its_layout() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission("res://data/missions/el_barri.json", r)
	var lay: Layout = got[1]
	check_eq(lay.season, Seasons.AUTUMN, "El Barri is walked in autumn")
	check_eq(GreyboxBuilder.load_style(lay).season, Seasons.AUTUMN, "and drawn so")
	check_eq(WalkDay.of("res://data/missions/el_barri.json"), "Autumn", "and the map says so")
	got = MissionFiles.load_mission("res://data/missions/first_walk.json", r)
	lay = got[1]
	check_eq(lay.season, "", "the first walk in summer")
	check(Mission.SEASONS.has(Seasons.WINTER), "winter is one of them")
