class_name Coast
extends RefCounted
## A barri on the open coast (docs/specs/badalona.md; "coast" in its style):
## the tabletop ends where the beach does, the sand shelves down into a sea
## that lies lower than the streets and runs to the horizon, and the pier
## stands in it on its piles. Drawing only: a rope and the pier's rails keep
## everybody off what is drawn here.

const SHELF := 9.0  # m, from the last flat sand to the waterline
const SHELF_END := 16.0  # m, and on under the water
const SHELF_ROWS := 9
const SHELF_STEP := 4.0  # m
const RIVER := "sea_water_besos"  # runs down the west side into the sea
const COVE := "sea_water_cove"  # the sea behind a seawall, further up than the sand
const PIER := "bad_pont"
const PILE_STEP := 9.0  # m
const PILE := 0.34  # m
const PILE_DEEP := 5.0  # m under the deck
const CONCRETE := Color("#a6a49c")
const BEAM := Color("#8a8780")
const WORKS := "bad_works"
const WORKS_NAME := "ANÍS DEL GOS"  # nobody's brand: gos is dog
const STATION := "bad_station"
const STATION_NAME := "BADALONA"
const BRICK := Color("#a8593f")
const BRICK_BAND := Color("#d9b48a")
const CHIMNEY_FOOT := Vector3(3.0, 2.2, 3.0)
const CHIMNEY := 19.0  # m over the roof
const MOUTH := Vector2(7.2, 5.0)  # m, the arch a train goes in by
const SIGN_ABOVE := 0.9  # m under the eaves


## The waterline: SHELF past where the flat sand ends.
static func waterline(line: Vector4) -> Vector4:
	return Vector4(line.x, line.y, line.z + SHELF, line.w)


static func add(root: Node3D, layout: Layout) -> void:
	var cache: Dictionary[String, Material] = {}
	for s in layout.solids:
		if s.id.begins_with(PIER) and s.kind.id == "ground":
			root.add_child(_piles(s, cache))
	var works := layout.solid(WORKS)
	if works != null:
		root.add_child(_chimney(works, cache))
		_name(root, works, WORKS_NAME, -1.0, 190)
		_name(root, works, WORKS_NAME, 1.0, 190)
		root.add_child(_mouth(works, -1.0, layout, cache))
	var station := layout.solid(STATION)
	if station != null:
		_name(root, station, STATION_NAME, -1.0, 130)
		_name(root, station, STATION_NAME, 1.0, 130)
		root.add_child(_mouth(station, 1.0, layout, cache))


## How far the tabletop reaches: to the sea's near edge.
static func land(layout: Layout) -> Rect2:
	var b := layout.world_bounds
	var near := -INF  # a river beside the land starts further up
	for s in layout.solids:
		if s.id.begins_with(BeachDressing.SEA):
			near = maxf(near, s.center.z - s.half.z)
			var bank := s.center.x + s.half.x
			if s.id == RIVER and bank < b.end.x:
				b = Rect2(bank, b.position.y, b.end.x - bank, b.size.y)
	var cove := layout.solid(COVE)
	if cove != null:
		near = cove.center.z - cove.half.z
	if near > -INF:
		b.size.y = near - b.position.y
	return b


## The sand from `sand`'s edge down under the water, in the beach's own
## material; `line` is the flat sand's edge, facing south.
static func shelf(sand: Solid, sea: Solid, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x0 := sand.center.x - sand.half.x
	var cols := maxi(1, roundi(sand.half.x * 2.0 / SHELF_STEP))
	var edge := sand.center.z + sand.half.z
	var drop := sand.top() - sea.top()
	var row := func(j: int) -> Vector2:
		var out := SHELF_END * j / SHELF_ROWS
		var f := out / SHELF
		return Vector2(out, sand.top() - drop * (f * f * (1.6 - 0.6 * f) if f < 1.0 else f))
	for j in SHELF_ROWS:
		var a: Vector2 = row.call(j)
		var b: Vector2 = row.call(j + 1)
		var n := Vector3(0.0, b.x - a.x, a.y - b.y).normalized()
		for i in cols:
			var xa := x0 + sand.half.x * 2.0 * i / cols
			var xb := x0 + sand.half.x * 2.0 * (i + 1) / cols
			var p := [
				Vector3(xa, a.y, edge + a.x),
				Vector3(xb, a.y, edge + a.x),
				Vector3(xb, b.y, edge + b.x),
				Vector3(xa, b.y, edge + b.x)
			]
			for k: int in [0, 1, 2, 0, 2, 3]:
				var v: Vector3 = p[k]
				st.set_normal(n)
				st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.name = "Shelf_%s" % sand.id
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi


## The pier's concrete piles in pairs, a beam across each pair.
static func _piles(deck: Solid, cache: Dictionary[String, Material]) -> MeshInstance3D:
	var t := ToyMesh.new()
	var pile := ToyMesh.paint(cache, "pile", CONCRETE, 0.9)
	var beam := ToyMesh.paint(cache, "beam", BEAM, 0.9)
	var under := deck.center.y - deck.half.y
	var n := maxi(2, roundi(deck.half.z * 2.0 / PILE_STEP) + 1)
	for k in n:
		var z := deck.center.z + (float(k) / (n - 1) * 2.0 - 1.0) * (deck.half.z - 1.0)
		var across := Vector3(deck.half.x * 2.0, 0.5, 0.6)
		t.box(beam, across, Vector3(deck.center.x, under - 0.25, z))
		for side: float in [-0.75, 0.75]:
			var at := Vector3(deck.center.x + side * deck.half.x, under - PILE_DEEP * 0.5, z)
			t.cylinder(pile, PILE, PILE, PILE_DEEP, at, 10)
	for side: float in [-1.0, 1.0]:
		var x := deck.center.x + side * (deck.half.x - 0.12)
		t.box(beam, Vector3(0.24, 0.42, deck.half.z * 2.0), Vector3(x, under - 0.12, deck.center.z))
	var mi := MeshInstance3D.new()
	mi.name = "Piles_%s" % deck.id
	mi.mesh = t.mesh()
	return mi


## The works' round brick chimney, banded, on the roof's seaward end.
static func _chimney(works: Solid, cache: Dictionary[String, Material]) -> MeshInstance3D:
	var t := ToyMesh.new()
	var brick := ToyMesh.paint(cache, "brick", BRICK, 0.9)
	var band := ToyMesh.paint(cache, "band", BRICK_BAND, 0.85)
	var foot := Vector3(works.center.x + works.half.x * 0.45, works.top(), works.center.z)
	t.box(brick, CHIMNEY_FOOT, foot + Vector3.UP * 1.1)
	t.cylinder(brick, 1.15, 0.72, CHIMNEY, foot + Vector3.UP * (2.2 + CHIMNEY * 0.5), 16)
	for f: float in [0.3, 0.86, 0.93, 1.0]:
		var r := lerpf(1.15, 0.72, f) + 0.09
		t.cylinder(band, r, r, 0.35, foot + Vector3.UP * (2.2 + CHIMNEY * f), 16)
	var mi := MeshInstance3D.new()
	mi.name = "WorksChimney"
	mi.mesh = t.mesh()
	return mi


## A dark arch in a building's side, over the bank: where the line runs in.
static func _mouth(
	b: Solid, side: float, layout: Layout, cache: Dictionary[String, Material]
) -> MeshInstance3D:
	var t := ToyMesh.new()
	var dark := ToyMesh.paint(cache, "mouth", Color("#15161a"), 1.0)
	var stone := ToyMesh.paint(cache, "band", BRICK_BAND, 0.85)
	var rail := layout.anchor(CoastTrain.WEST)
	var x := b.center.x + side * (b.half.x + 0.04)
	var arch := func(grow: float) -> PackedVector3Array:
		var out := PackedVector3Array()
		var half := MOUTH.x * 0.5 + grow
		for k in 13:
			var a := PI * k / 12.0
			var y := MOUTH.y - half * 0.45 + sin(a) * (half * 0.45 + grow)
			out.append(Vector3(x, rail.y + y, rail.z - cos(a) * half))
		return out
	var inner: PackedVector3Array = arch.call(0.0)
	for k in inner.size() - 1:
		var a := inner[k]
		var c := inner[k + 1]
		var low_a := Vector3(a.x, rail.y, a.z)
		var low_c := Vector3(c.x, rail.y, c.z)
		t.sheet(dark, [low_a, a, c, low_c], Vector3.RIGHT * side)
	var rim: PackedVector3Array = arch.call(0.22)
	var foot := Vector3(x, rail.y, 0.0)
	rim.insert(0, Vector3(foot.x, foot.y, rim[0].z))
	rim.append(Vector3(foot.x, foot.y, rim[-1].z))
	t.tube(stone, rim, 0.2, 6)
	var mi := MeshInstance3D.new()
	mi.name = "Mouth_%s" % b.id
	mi.mesh = t.mesh()
	return mi


static func _name(root: Node3D, b: Solid, text: String, side: float, size: int) -> void:
	var face := FontVariation.new()
	face.base_font = ThemeDB.fallback_font
	face.variation_embolden = 1.0
	var l := Label3D.new()
	l.name = "Name_%s_%d" % [b.id, int(side)]
	l.font = face
	l.text = text
	l.font_size = size
	l.outline_size = 0
	l.pixel_size = 0.0075
	l.modulate = Color("#f3e8d0")
	l.shaded = true
	l.double_sided = false
	l.position = Vector3(b.center.x, b.top() - SIGN_ABOVE, b.center.z + side * (b.half.z + 0.24))
	l.rotation.y = 0.0 if side > 0.0 else PI
	root.add_child(l)
