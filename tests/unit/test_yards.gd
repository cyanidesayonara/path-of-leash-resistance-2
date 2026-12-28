extends TestCase
## What is inside the blocks (world/yards.gd), and the murals on their ends
## (world/wall_art.gd).

const GRACIA := "res://data/layouts/gracia_loop.json"
const PART := 16


func test_a_yard_stays_inside_its_block_and_under_its_roofs() -> void:
	var lay := LayoutFiles.load_layout(GRACIA, DataReader.new())
	var style := GreyboxBuilder.load_style(lay)
	var yards := 0
	for b in lay.drawn():
		if b.kind.id != "building" or not Houses.ring(b) or style.houses.landmarks.has(b.id):
			continue
		yards += 1
		var arrays := HouseMesh.build(b, style).surface_get_arrays(0)
		var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var of: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		var room := Vector2(b.half.x, b.half.z) - Vector2.ONE * Houses.DEEP
		var low := style.houses.lowest(b, style) - b.center.y
		var green := 0
		for i in at.size():
			if int(of[i].y + 0.5) % PART != HouseMesh.Part.GREEN:
				continue
			green += 1
			var aside := Vector2.ZERO if b.bend == null else _aside(b, at[i])
			var over := maxf(absf(at[i].x - aside.x) - room.x, absf(at[i].z - aside.y) - room.y)
			if over > style.bay_width * 0.5 + 0.6 or at[i].y > low:
				check(false, "%s: a tree at %s, past the houses" % [b.id, at[i]])
				break
		check(green > 0, "%s has something green in it" % b.id)
		check(at.size() < 64000, "%s: %d corners drawn" % [b.id, at.size()])
	check(yards >= 5, "%d yards" % yards)


func test_no_mural_comes_twice_before_all_have_been() -> void:
	var lay := LayoutFiles.load_layout(GRACIA, DataReader.new())
	var style := GreyboxBuilder.load_style(lay)
	var cache: Dictionary[String, Material] = {}
	var murals := 0
	for b in lay.drawn():
		if b.kind.id != "building":
			continue
		var node := Node3D.new()
		WallArt.add(node, b, style, cache)
		var at: Array[Transform3D] = []
		var what: Array[Color] = []
		WallArt.pictures(b, style, at, what)
		for w in what:
			murals += int(w.g > 0.5)
		node.free()
	check(murals > 3, "%d murals" % murals)
	var next: int = cache["wall_art"].get_meta(WallArt.NEXT)
	check_eq(next, murals, "each takes the next one")


## m off that a point from the middle of `b` was carried.
func _aside(b: Solid, at: Vector3) -> Vector2:
	var was := Vector2(at.x, at.z)
	for _k in 12:
		was = Vector2(at.x, at.z) - b.bend.off(was.x + b.center.x, was.y + b.center.z)
	return Vector2(at.x, at.z) - was
