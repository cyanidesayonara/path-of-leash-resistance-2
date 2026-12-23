extends TestCase
## The panot de flor (world/shaders/panot_paving.gdshader): its flower fits
## its tile, and what it fades to far off is its own average, so a street
## does not change shade as the camera pulls away.

const SHADER := "res://world/shaders/panot_paving.gdshader"
const GRID := 200

var _read: Dictionary[String, float] = {}


func test_the_flower_fits_its_tile() -> void:
	var at := _number("PETAL_AT")
	var petal := _number("PETAL_R") + _number("GROOVE")
	var core := _number("CORE_R")
	check(at + petal < 0.5 - _number("JOINT"), "the petals stay off the joints")
	check(petal <= at + 1e-3, "two petals touch and do not cross")
	check(sqrt(2.0) * at - petal < core, "the button lies over the petals' inner ends")
	check(_number("GROOVE") * 2.0 < 0.05, "a groove is a line, not a band")


func test_far_off_it_is_its_own_average() -> void:
	var core_r := _number("CORE_R")
	var petal_r := _number("PETAL_R")
	var petal_at := Vector2.ONE * _number("PETAL_AT")
	var groove := _number("GROOVE")
	var grooves := 0
	for a in GRID:
		for b in GRID:
			var p := (Vector2(a, b) + Vector2.ONE * 0.5) / GRID - Vector2.ONE * 0.5
			var core := absf(p.length() - core_r)
			var off := absf((p.abs() - petal_at).length() - petal_r)
			if p.length() < core_r or core < off:
				off = core
			grooves += int(off < groove)
	var share := grooves / float(GRID * GRID)
	check_near(_number("GROOVES_ALL"), share, 0.004, "the grooves' share")
	var face := 1.0 - 2.0 * _number("JOINT")
	check_near(_number("JOINTS_ALL"), 1.0 - face * face, 0.002, "the joints' share")


func _number(id: String) -> float:
	if _read.is_empty():
		var found := RegEx.create_from_string("const float (\\w+) = ([\\d.]+);")
		for m in found.search_all(FileAccess.get_file_as_string(SHADER)):
			_read[m.get_string(1)] = m.get_string(2).to_float()
	check(_read.has(id), "the shader has %s" % id)
	return _read.get(id, 0.0)
