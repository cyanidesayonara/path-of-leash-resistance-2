extends TestCase
## The grid RopeObstacles looks things up in gives what looking at every
## obstacle would, in the same order: a leash pushes off them one by one, so
## one left out or two swapped would move a replay.

const RAVAL := "res://data/layouts/raval.json"


func test_every_box_finds_what_a_full_search_does() -> void:
	var o := _raval()
	check(o.size() > 100, "a barri full of things to catch on")
	var found := 0
	for x in range(-4, 166, 3):
		for z in range(-4, 238, 3):
			var lo := Vector2(x + 0.37, z + 0.61)
			# from a slack leash to a long one, across several cells
			var hi := lo + Vector2(0.4 + absi(x) % 7, 0.3 + absi(z) % 9)
			var got := o.near(lo, hi, 0.5)
			found += got.size()
			if got != _all(o, lo, hi, 0.5):
				check(false, "the same at %s to %s" % [lo, hi])
				return
	check(found > 500, "and the boxes were not all empty")


func test_on_the_edge_of_a_cell_and_of_the_pad() -> void:
	var o := _raval()
	for i in o.size():
		var edge := o.center[i] + o.extent[i] + Vector2(0.5, 0.5)
		for lo: Vector2 in [edge, edge.floor(), (edge / RopeObstacles.CELL).round() * 4.0]:
			var hi := lo + Vector2(1.0, 1.0)
			check_eq(o.near(lo, hi, 0.5), _all(o, lo, hi, 0.5), "obstacle %d" % i)


func test_a_box_over_everything_finds_everything() -> void:
	var o := _raval()
	var got := o.near(Vector2(-1000.0, -1000.0), Vector2(1000.0, 1000.0), 0.5)
	check_eq(got.size(), o.size(), "all of them")


## A boss's leg is added after the grid is made, and taken away again.
func test_a_post_added_later_is_found_until_it_is_cleared() -> void:
	var o := _raval()
	var lo := Vector2(77.0, 160.0)
	var before := o.near(lo, lo + Vector2(2.0, 2.0), 0.5)
	var leg := o.add_post(Vector3(78.0, 0.0, 161.0), 0.2, 1.2)
	var after := before.duplicate()
	after.append(leg)
	check_eq(o.near(lo, lo + Vector2(2.0, 2.0), 0.5), after, "the leg last, as it was added")
	o.clear_post(leg)
	check_eq(o.near(lo, lo + Vector2(2.0, 2.0), 0.5), before, "and gone")


static func _raval() -> RopeObstacles:
	return RopeObstacles.from_solids(LayoutFiles.load_layout(RAVAL, DataReader.new()).solids)


static func _all(o: RopeObstacles, lo: Vector2, hi: Vector2, pad: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in o.size():
		var c := o.center[i]
		var e := o.extent[i]
		if (
			c.x + e.x + pad >= lo.x
			and c.x - e.x - pad <= hi.x
			and c.y + e.y + pad >= lo.y
			and c.y - e.y - pad <= hi.y
		):
			out.append(i)
	return out
