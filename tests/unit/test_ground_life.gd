extends TestCase
## What makes the ground of a barri its own (docs/specs/barri-style.md, Ground):
## what the squares are paved with, the dirt by the walls and the clouds' shadows.

const GRACIA := "res://data/layouts/gracia_loop.json"
const SQUARES: Array[String] = [
	"plaza_vila", "plaza_sol", "plaza_diamant", "plaza_virreina", "plaza_revolucio"
]


## Santtu, 2027-01-01: patterns in the squares and children's chalk "wouldn't be there
## in real life". A square is told by what it is paved with.
func test_no_two_squares_of_gracia_are_paved_alike() -> void:
	var style := BarriStyle.load_id("gracia", DataReader.new())
	var seen: Dictionary[String, String] = {}
	for id in SQUARES:
		var paving := style.paving_of(id)
		var alike := "%s %s" % [paving.kind, paving.color]
		check(not seen.has(alike), "%s is not paved as %s" % [id, seen.get(alike, "")])
		seen[alike] = id


func test_dirt_gathers_along_the_walls() -> void:
	var lay := LayoutFiles.load_layout(GRACIA, DataReader.new())
	var style := GreyboxBuilder.load_style(lay)
	var root := Node3D.new()
	var met: Dictionary[int, int] = {}
	for one in GroundBits.spread(root, lay, style):
		var at: Transform3D = one[0]
		var data: Color = one[1]
		var bit := roundi(data.r)
		met[bit] = met.get(bit, 0) + 1
		if bit != GroundBits.Bit.FOOT:
			continue
		var out := at.basis.z.normalized()
		var near := at.origin + out * 0.1 + Vector3.UP * 0.5
		var free := Collide.push_out(lay.solids, near, 0.05, 0.4)
		check(free.is_equal_approx(near), "out on the street at %s" % at.origin)
		var wall := at.origin - out * (data.a * 0.5 + 0.1) + Vector3.UP * 0.5
		var held := Collide.push_out(lay.solids, wall, 0.05, 0.4)
		check(not held.is_equal_approx(wall), "and against a wall at %s" % at.origin)
	for bit: GroundBits.Bit in [
		GroundBits.Bit.FOOT,
		GroundBits.Bit.WEE,
		GroundBits.Bit.BUTTS,
		GroundBits.Bit.DROPPINGS,
		GroundBits.Bit.PATCH
	]:
		var many: int = met.get(bit, 0)
		check(many >= 10, "%s: %d" % [GroundBits.Bit.keys()[bit], many])
	root.free()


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
