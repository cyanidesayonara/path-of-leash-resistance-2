extends TestCase
## The panots (world/shaders/panot_paving.gdshader): every pattern fits its
## tile, the flower keeps the shape measured off a real one, and what it
## fades to far off is its own average, so a street does not change shade as
## the camera pulls away.

const SHADER := "res://world/shaders/panot_paving.gdshader"
const GRID := 300

var _read: Dictionary[String, float] = {}


func test_every_pattern_fits_its_tile() -> void:
	var room := 0.5 - _number("JOINT")
	check(_number("PETAL_AT") + _petal_out() < room, "the flower stays off the joints")
	var rings := _number("RINGS_FIRST") + 2.0 * _number("RINGS_EACH") + _number("RINGS_HALF")
	check(rings < room, "so do the three rings")
	check(_number("RINGS_EACH") > 2.0 * _number("RINGS_HALF"), "with stone between them")
	var small := _number("SMALL_R") + _number("SMALL_HALF")
	check(_number("SMALL_AT") + small < room, "so do the four small rings")
	check(_number("SMALL_AT") - small > _number("CROSS_HALF"), "each in a square of its own")


## Off the photo: the petals meet in a point between them, the button's ring
## lies over their inner ends, and the button is a third of the flower.
func test_the_flower_is_the_real_one() -> void:
	var at := _number("PETAL_AT")
	check(_petal_out() > at, "two petals meet")
	check(_number("PETAL_R") - _number("PETAL_HALF") < at, "and their faces do not")
	var button := _number("CORE_R") - _number("CORE_HALF")
	check(sqrt(2.0) * at - _petal_out() < _number("CORE_R"), "the ring lies over the petals")
	check_near(button / (at + _petal_out()), 0.36, 0.03, "the button's share of the flower")


func test_far_off_each_is_its_own_average() -> void:
	check_near(_number("FLOWER_ALL"), _share(_in_flower), 0.004, "the flower's grooves")
	check_near(_number("RINGS_ALL"), _share(_in_rings), 0.004, "the rings'")
	check_near(_number("SMALL_ALL"), _share(_in_small_rings), 0.004, "the small rings'")
	var clear := 1.0 - 2.0 * _number("CROSS_HALF")
	check_near(_number("SQUARES_ALL"), 1.0 - clear * clear, 0.002, "the squares'")
	var face := 1.0 - 2.0 * _number("JOINT")
	check_near(_number("JOINTS_ALL"), 1.0 - face * face, 0.002, "the joints' share")


func _share(in_groove: Callable) -> float:
	var grooves := 0
	for a in GRID:
		for b in GRID:
			var p := (Vector2(a, b) + Vector2.ONE * 0.5) / GRID - Vector2.ONE * 0.5
			var hit: bool = in_groove.call(p)
			grooves += int(hit)
	return grooves / float(GRID * GRID)


func _in_flower(p: Vector2) -> bool:
	var core := _number("CORE_R")
	var petal_at := Vector2.ONE * _number("PETAL_AT")
	var in_petal := _on(p.abs() - petal_at, _number("PETAL_R"), _number("PETAL_HALF"))
	return _on(p, core, _number("CORE_HALF")) or (in_petal and p.length() > core)


func _in_rings(p: Vector2) -> bool:
	for i in 3:
		if _on(p, _number("RINGS_FIRST") + i * _number("RINGS_EACH"), _number("RINGS_HALF")):
			return true
	return false


func _in_small_rings(p: Vector2) -> bool:
	var at := p.abs() - Vector2.ONE * _number("SMALL_AT")
	return _in_cross(p) or _on(at, _number("SMALL_R"), _number("SMALL_HALF"))


func _in_cross(p: Vector2) -> bool:
	return minf(absf(p.x), absf(p.y)) < _number("CROSS_HALF")


func _on(p: Vector2, radius: float, half_wide: float) -> bool:
	return absf(p.length() - radius) < half_wide


## How far a petal's groove reaches from the petal's middle.
func _petal_out() -> float:
	return _number("PETAL_R") + _number("PETAL_HALF")


func _number(id: String) -> float:
	if _read.is_empty():
		var found := RegEx.create_from_string("const float (\\w+) = ([\\d.]+);")
		for m in found.search_all(FileAccess.get_file_as_string(SHADER)):
			_read[m.get_string(1)] = m.get_string(2).to_float()
	check(_read.has(id), "the shader has %s" % id)
	return _read.get(id, 0.0)
