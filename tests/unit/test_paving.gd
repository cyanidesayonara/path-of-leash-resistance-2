extends TestCase
## What each street and square is paved with (docs/specs/barri-style.md,
## Ground): every place in a style is a place in its layout, one panot to a
## pavement and none across a square, and a street is cut away where a square
## lies over it, so two pavings never flicker through each other.

const BARRIS: Array[String] = [
	"gracia_loop",
	"placa_del_sol",
	"gotic",
	"barceloneta",
	"eixample",
	"montjuic",
	"tibidabo",
	"collserola",
	"raval",
	"poblenou",
	"badalona",
	"santa_coloma",
	"sant_adria",
	"sitges",
	"tarragona",
	"park_guell",
	"sagrada_familia",
]
## Squares, which the city paves in stone or sand and not in panot.
const SQUARES: Array[String] = ["placa", "plaza", "superilla", "sf_plaza"]
const STEP := 0.7  # m between the spots looked at


func test_every_place_is_on_the_map() -> void:
	var known: Dictionary[String, bool] = {}
	var styles: Dictionary[String, BarriStyle] = {}
	for f in DirAccess.get_files_at("res://data/layouts"):
		var lay := _layout(f.get_basename())
		styles[lay.style] = GreyboxBuilder.load_style(lay)
		for s in lay.drawn():
			if GroundMesh.is_paved(s):
				known["%s %s" % [lay.style, s.id]] = true
				var flight := s.id.rstrip("0123456789").trim_suffix("_")
				known["%s %s" % [lay.style, flight]] = true
	for id: String in styles:
		for place: String in styles[id].places:
			check(known.has("%s %s" % [id, place]), "%s paves %s, which exists" % [id, place])


func test_mistakes_in_a_place_are_reported() -> void:
	var r := DataReader.new()
	var doc := {"ground": "granite", "strips": [{"at": "edge", "width": 0, "ground": "lava"}]}
	Paving.from_dict(doc, "place", Paving.new(), r)
	var all := "\n".join(r.errors)
	for wrong: String in ["a strip's at", "width must be positive", "ground must be one of"]:
		check(all.contains(wrong), wrong)


func test_a_square_is_not_paved_in_panot() -> void:
	for barri in BARRIS:
		var lay := _layout(barri)
		var style := GreyboxBuilder.load_style(lay)
		for s in lay.solids:
			if not GroundMesh.is_paved(s) or not _is_square(s.id):
				continue
			var rect := GroundMesh.rect_of(s)
			var panot := 0.0
			for z in style.paving_of(s.id).zones(rect):
				if z.paving.kind in Paving.PANOTS:
					panot += z.rect.get_area()
			var share := panot / rect.get_area()
			check(share < 0.35, "%s %s: %d%% panot" % [barri, s.id, roundi(share * 100.0)])


## One design to a barri: the city's panots do not mix.
func test_a_barri_has_one_panot() -> void:
	for barri in BARRIS:
		var lay := _layout(barri)
		var style := GreyboxBuilder.load_style(lay)
		var seen: Dictionary[String, bool] = {}
		if style.ground in Paving.PANOTS:
			seen[style.ground] = true
		for place: String in style.places:
			for z in style.places[place].zones(Rect2(0.0, 0.0, 40.0, 30.0)):
				if z.paving.kind in Paving.PANOTS:
					seen[z.paving.kind] = true
		check(seen.size() <= 1, "%s: %s" % [barri, seen.keys()])


## Every spot of paved ground is drawn once: no hole, and no two tops at one
## height.
func test_the_ground_is_drawn_once_everywhere() -> void:
	for barri in BARRIS:
		var lay := _layout(barri)
		var style := GreyboxBuilder.load_style(lay)
		var cache: Dictionary[String, Material] = {}
		var tops: Array[Rect2] = []
		var meshes: Dictionary[String, Mesh] = {}
		var paved: Array[Rect2] = []
		for s in lay.drawn():
			if not GroundMesh.is_paved(s) or s.kind.id == "deck":
				continue  # a deck is a floor over another, seen from below too
			var rect := GroundMesh.rect_of(s)
			tops.append_array(
				_tops(GroundMesh.mesh_for(s, lay, style, cache, meshes), rect.get_center(), s)
			)
			if PontPetroli.is_ramp(s.id):  # a slab of the funnel: as wide as its upper end is
				var less := rect.size.x * (PontPetroli.narrows(s) - 1.0) * 0.5
				rect = rect.grow_individual(less, 0.0, less, 0.0)
			paved.append(rect)
		check(tops.size() >= paved.size(), "%s has ground" % barri)
		var wrong := 0
		for rect in paved:
			var at := rect.position + Vector2(0.313, 0.271)
			while at.y < rect.end.y:
				at.x = rect.position.x + 0.313
				while at.x < rect.end.x:
					wrong += int(_times(tops, at) != 1)
					at.x += STEP
				at.y += STEP
		check_eq(wrong, 0, "%s: spots drawn twice or not at all" % barri)


## The faces the shaders draw, from the mesh: each is six corners of one
## rectangle, wound to be seen from above; on a bend, as if it were straight.
func _tops(mesh: Mesh, center: Vector2, s: Solid) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for i in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(i)
		var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var up: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for q in range(0, at.size(), 6):
			if up[q].y < 0.9:
				continue
			var wound := (at[q + 2] - at[q]).cross(at[q + 1] - at[q])
			check(wound.y > 0.0, "a top is seen from above")
			var a := Vector2(at[q].x, at[q].z)
			var c := Vector2(at[q + 2].x, at[q + 2].z)
			if s.bend != null:
				var mid := (a + c) * 0.5
				a = _straight(s, a, mid)
				c = _straight(s, c, mid)
			out.append(Rect2(center + a, c - a))
	return out


## Where a spot of `s` would lie if its street were straight.
func _straight(s: Solid, at: Vector2, mid: Vector2) -> Vector2:
	var was := at
	for _k in 12:
		was = at - GroundMesh.off(s, was.lerp(mid, GroundMesh.INSIDE))
	return was


func _times(tops: Array[Rect2], at: Vector2) -> int:
	var n := 0
	for r in tops:
		n += int(r.has_point(at))
	return n


func _is_square(id: String) -> bool:
	for word in SQUARES:
		if id.begins_with(word):
			return true
	return false


func _layout(file: String) -> Layout:
	return LayoutFiles.load_layout("res://data/layouts/%s.json" % file, DataReader.new())
