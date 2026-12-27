extends TestCase
## What makes the ground of a barri its own (docs/specs/barri-style.md, Ground):
## what is laid in the squares, children's chalk and the clouds' shadows.

const GRACIA := "res://data/layouts/gracia_loop.json"
const SQUARES: Array[String] = [
	"plaza_vila", "plaza_sol", "plaza_diamant", "plaza_virreina", "plaza_revolucio"
]


func test_no_two_squares_of_gracia_are_laid_alike() -> void:
	var lay := LayoutFiles.load_layout(GRACIA, DataReader.new())
	var style := GreyboxBuilder.load_style(lay)
	var seen: Dictionary[String, String] = {}
	for id in SQUARES:
		var paving := style.paving_of(id)
		check(paving.design in Paving.DESIGNS, "%s has a design" % id)
		var alike := "%s %s" % [paving.design, paving.kind]
		check(not seen.has(alike), "%s is not laid as %s" % [id, seen.get(alike, "")])
		seen[alike] = id
		var ground: Solid = null
		for s in lay.solids:
			if s.id == id:
				ground = s
		var around := GroundMesh.rect_of(ground).grow(1.0)
		check(around.has_point(paving.design_at), "%s: it starts in its own square" % id)


func test_a_design_is_read_strictly() -> void:
	for bad: Dictionary in [
		{"kind": "swirls", "x": 0, "z": 0, "every": 4}, {"kind": "rays", "x": 0, "z": 0, "every": 0}
	]:
		var r := DataReader.new()
		Paving.from_dict({"ground": "stone", "design": bad}, "x", Paving.new(), r)
		check(not r.errors.is_empty(), "refused: %s" % bad)


func test_children_draw_where_there_is_room() -> void:
	var lay := LayoutFiles.load_layout(GRACIA, DataReader.new())
	var style := GreyboxBuilder.load_style(lay)
	var spots := _chalk(lay, style)
	check(spots.size() >= 8, "Gràcia has drawings (%d)" % spots.size())
	check(spots.size() <= 60, "and is not covered in them (%d)" % spots.size())
	for at in spots:
		var body := at + Vector3.UP * 0.05
		var free := Collide.push_out(lay.solids, body, 1.0, 0.4)
		check(free.is_equal_approx(body), "nothing stands on the one at %s" % at)
	style.chalk = 0.0
	check_eq(_chalk(lay, style).size(), 0, "none where nobody draws")


func _chalk(lay: Layout, style: BarriStyle) -> Array[Vector3]:
	var root := Node3D.new()
	var out: Array[Vector3] = []
	for one in GroundBits.spread(root, lay, style):
		var at: Transform3D = one[0]
		var data: Color = one[1]
		if roundi(data.r) == GroundBits.Bit.CHALK:
			out.append(at.origin)
	root.free()
	return out


func test_clouds_throw_shadows_only_under_a_sun() -> void:
	var look := Look.new()
	var weather := WeatherView.new()
	weather.bind(0.0, false, false)
	check_near(weather.cloud_shade(), 0.0, 0.001, "none before there is a sky")
	weather.under(look, null)
	check(weather.cloud_shade() > 0.3, "on a fine day")
	look.light = LightPreset.Setting.NIGHT
	check_near(weather.cloud_shade(), 0.0, 0.001, "none at night")
	look.light = LightPreset.Setting.DAY
	weather.clouds = 1.0
	check_near(weather.cloud_shade(), 0.0, 0.001, "none when it is all cloud")
	weather.free()
	look.free()
