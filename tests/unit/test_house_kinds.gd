extends TestCase
## A street is a mix of kinds of houses (world/house_kind.gd): each building of
## Badalona has the kinds its style names for it, and what the modernista
## fronts have over the rest keeps off the street (docs/specs/barri-style.md).

const BARRI := "badalona"
const HEAD := 3.0  # m over the ground, under which nothing stands out
const REACH := 1.0  # m, the most a front may stand out over it


func _layout() -> Layout:
	return LayoutFiles.load_layout("res://data/layouts/%s.json" % BARRI, DataReader.new())


func _style() -> BarriStyle:
	var r := DataReader.new()
	var style := BarriStyle.load_id(BARRI, r)
	check_eq(r.errors, [] as Array[String], "the style loads")
	return style


func test_every_kind_stands_somewhere_and_as_its_style_says() -> void:
	var lay := _layout()
	var style := _style()
	var h := style.houses
	var seen: Dictionary[HouseKind, int] = {}
	var rows: Array[String] = []
	for b in lay.drawn():
		if b.kind.id != "building" or h.landmarks.has(b.id):
			continue
		for row in h.rows(b, style):
			rows.append(b.id)
			rows.append("%s %s" % [b.id, row.side])
			for one in row.houses:
				var k := one.kind
				seen[k] = seen.get(k, 0) + 1
				check_eq(Houses.PATTERNS[one.pattern], k.pattern, "%s: its windows" % b.id)
				if k.floors.y > 0:
					var fits := one.storeys >= k.floors.x and one.storeys <= k.floors.y
					check(fits, "%s: %d storeys of %s" % [b.id, one.storeys, k.floors])
				if not k.walls.is_empty():
					check(one.wall in k.walls, "%s: a color of its kind" % b.id)
	for id in h.kinds:
		check(seen.has(h.kinds[id]), "somebody lives in a %s" % id)
	for street in h.streets:
		check(street == "" or street in rows, "%s is a street" % street)
	for at in h.one_off:
		check_eq(seen.get(h.kinds[h.one_off[at]], 0), 1, "%s is the only one" % at)


func test_a_barri_that_names_no_kinds_builds_one_way() -> void:
	var r := DataReader.new()
	var h := Houses.from_dict({"pattern": "stone"}, "plain", r)
	var kind := h._kind("anywhere", "south", 3, 7)
	check_eq(kind, h.plain, "one kind")
	check_eq(kind.pattern, "stone", "and it is the barri's")


func test_a_kind_nobody_defined_is_an_error() -> void:
	for houses: Dictionary in [
		{"kinds": {"low": {}}, "streets": {"": {"tall": 1.0}}},
		{"kinds": {"low": {"crowns": ["hat"]}}, "streets": {}},
		{"kinds": {"low": {"least": 5, "most": 2}}, "streets": {}},
	]:
		var r := DataReader.new()
		Houses.from_dict(houses, "wrong", r)
		check(not r.errors.is_empty(), "%s is caught" % houses)


func test_crowns_come_down_to_their_ends() -> void:
	for name: String in HouseKind.CROWNS.slice(HouseRelief.Crown.size()):
		var middle := HouseFronts.height(name, 0.0)
		check(middle > 0.7, "%s stands up: %.2f m" % [name, middle])
		for t: float in [-1.0, 1.0]:
			var end := HouseFronts.height(name, t)
			check(end < middle * 0.5, "%s ends low: %.2f m" % [name, end])


## A glazed bay hangs over the street: high enough to walk under, and with no
## balcony put through it.
func test_glazed_bays_hang_over_every_head() -> void:
	var lay := _layout()
	var style := _style()
	var bays := 0
	for b in lay.drawn():
		if b.kind.id != "building" or style.houses.landmarks.has(b.id):
			continue
		var arrays := HouseMesh.build(b, style).surface_get_arrays(0)
		var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var of: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		var bent := Vector2.ZERO if b.bend == null else b.bend.most()
		for i in at.size():
			if int(of[i].y + 0.5) % 16 != HouseMesh.Part.GLAZED:
				continue
			bays += 1
			check(at[i].y + b.half.y > HEAD, "%s: over a head" % b.id)
			var out := maxf(absf(at[i].x) - b.half.x - bent.x, absf(at[i].z) - b.half.z - bent.y)
			check(out < REACH, "%s: %.2f m out" % [b.id, out])
	check(bays > 0, "somebody has a glazed bay")
