extends TestCase
## What stands beyond a barri (docs/specs/skyline.md): in the city nothing,
## so no sight hangs in the sky at the wrong bearing; past it, only what
## really is next door, outside the bounds and whole.

const NEXT_DOOR: Dictionary[String, int] = {
	"tibidabo": 4, "collserola": 1, "sitges": 1, "tarragona": 1
}


func test_only_what_is_next_door_stands_beyond_a_barri() -> void:
	for file in DirAccess.get_files_at("res://data/layouts"):
		if not file.ends_with(".json"):
			continue
		var name := file.trim_suffix(".json")
		var lay := LayoutFiles.load_layout("res://data/layouts/" + file, DataReader.new())
		var sky := SkylineLandmarks.new()
		sky.bind(lay)
		check_eq(sky.landmark_count, NEXT_DOOR.get(name, 0), "%s: how many sights beyond" % name)
		check_eq(sky.dropped_parts, 0, "%s: every silhouette triangulates" % name)
		for child in sky.get_children():
			var n: Node3D = child
			var p := Vector2(n.position.x, n.position.z)
			if not String(n.name) in ["Hilltop", "Woods", "PaleCity", "Sign"]:
				check(not lay.world_bounds.has_point(p), "%s: %s is outside" % [name, n.name])
		sky.free()


## Every barri has its name on a plate in front of it, on whichever side the
## camera is, in letters that stand out from it in relief and in brightness.
func test_every_barri_has_its_name_in_front_of_it() -> void:
	for file in DirAccess.get_files_at("res://data/styles"):
		var r := DataReader.new()
		var around := BarriAround.of(file.trim_suffix(".json"), r)
		check_eq(r.errors.size(), 0, "%s: %s" % [file, r.errors])
		check(around.text != "", "%s has a name" % file)
		var dark := around.plate.srgb_to_linear().get_luminance()
		check(0.95 / (dark + 0.05) > 4.5, "%s: its letters are easy to read" % file)
		var over := Rect2(-10.0, 5.0, 160.0, 240.0)
		var name_of := BarriSign.new()
		name_of.bind(over, 0.0, around)
		check_eq(name_of.letters.size(), around.text.replace(" ", "").length(), "a letter each")
		for yaw: float in [0.0, 1.1, PI, -PI * 0.5]:
			name_of.update(yaw, 1.0, null)
			check(name_of.visible, "%s: up" % file)
			var at := Vector2(name_of.position.x, name_of.position.z)
			check(not over.has_point(at), "%s: outside the barri" % file)
			var out := Vector2(sin(yaw), cos(yaw))
			check((at - over.get_center()).dot(out) > 0.0, "%s: on the camera's side" % file)
			for letter in name_of.letters:
				check_near(letter.position.z, 0.0, 0.01, "%s: out of the plate" % file)
				var half := name_of.wide * 0.5
				var far := letter.position.x + letter.mesh.get_aabb().end.x
				check(letter.position.x > -half and far < half, "%s: all of it on it" % file)
		name_of.update(0.0, 0.0, null)
		check(not name_of.visible, "%s: none in play" % file)
		name_of.free()


## The plaster city keeps to its side: no house of it stands in a barri, in
## the Besòs or in the sea, and there is one round every barri in town.
func test_the_city_goes_on_round_a_barri_and_not_into_it() -> void:
	for file: String in [
		"poblenou", "gracia_loop", "eixample", "santa_coloma", "sant_adria", "sitges"
	]:
		var lay := LayoutFiles.load_layout("res://data/layouts/%s.json" % file, DataReader.new())
		var city := PaleCity.new()
		city.bind(lay, BarriAround.of(lay.style, DataReader.new()))
		check(city.houses > 200, "%s: a city of %d houses" % [file, city.houses])
		var barri := GreyboxBuilder.built_over(lay)
		var bed := lay.solid(Coast.RIVER)
		var wrong := 0
		for o in city.feet():
			var in_river := false
			if bed != null and bed.half.x > bed.half.z:
				in_river = absf(o.y - bed.center.z) < bed.half.z
			elif bed != null:
				in_river = absf(o.x - bed.center.x) < bed.half.x
			if barri.has_point(o) or in_river or o.y > PaleCity.shore_of(lay):
				wrong += 1
		check_eq(wrong, 0, "%s: none where it should not be" % file)
		city.free()


## Beside a barri the land lies as its relief says, and a harbor's name stands
## down at the water, not in the air over it.
func test_a_cliff_falls_to_the_harbor() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/montjuic.json", DataReader.new())
	var around := BarriAround.of(lay.style, DataReader.new())
	var b := GreyboxBuilder.built_over(lay)
	var edge := around.relief[-1]
	check(edge.x > b.end.y, "the water lies past the barri")
	check_near(around.height(Vector2(0.0, b.end.y), b, 230.0), 0.0, 0.01, "level at the rim")
	check_near(around.height(Vector2(0.0, edge.x), b, 230.0), edge.y, 0.01, "and low at its foot")
	check(edge.y / (b.end.y - edge.x) > 0.8, "steep")
	var sky := SkylineLandmarks.new()
	sky.bind(lay)
	sky.sign_view.update(0.0, 1.0, null)
	check_near(sky.sign_view.position.y, lay.ground_y + edge.y, 0.01, "the name at the water")
	check(sky.sign_view.position.z > edge.x, "and in front of the cliff")
	sky.free()


## Pulling back swings the camera round the shorter way and never over the top.
func test_the_camera_swings_out_without_turning_over() -> void:
	var near := Vector3(0.0, 2.0, 5.0)
	for far: Vector3 in [Vector3(0.0, 200.0, -150.0), Vector3(150.0, 200.0, 1.0)]:
		var last := near
		for k in range(1, 101):
			var arm := Overview.swing(near, far, k / 100.0)
			check(arm.length() > last.length(), "further out all the way")
			check(Vector2(arm.x, arm.z).length() > 1.0, "never straight above")
			last = arm
		check(last.is_equal_approx(far), "and arrives")


## Houses of the pale city are closed at the top and face outward, or a pitched
## roof shows the sky through it.
func test_a_pale_house_is_closed_and_faces_out() -> void:
	var a := PaleCity.roofed_box().surface_get_arrays(0)
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var top := 0.0
	var walls := 0.0
	for t in range(0, index.size(), 3):
		var p := at[index[t]]
		var area := (at[index[t + 2]] - p).cross(at[index[t + 1]] - p) * 0.5
		check(area.dot(n[index[t]]) > 0.0, "triangle %d faces the way it is lit" % t)
		if n[index[t]].y > 0.5:
			top += area.length()
			var middle := (p + at[index[t + 1]] + at[index[t + 2]]) / 3.0
			var says := uv[index[t]]
			check(says.x * middle.x > 0.0 and says.y * middle.z > 0.0, "and knows its quarter")
		else:
			walls += area.length()
	check_near(top, 1.0, 1e-4, "a whole roof")
	check_near(walls, 4.0, 1e-4, "and four whole walls")
