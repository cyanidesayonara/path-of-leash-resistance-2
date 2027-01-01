extends TestCase
## What the small map draws, and where (docs/specs/hud-wayfinding.md).


func _marks() -> MiniMap.Marks:
	var m := MiniMap.Marks.new()
	m.size = Vector2(180, 180)
	m.span = 60.0
	m.center = Vector2(100, 50)
	return m


func test_up_is_where_the_camera_looks() -> void:
	var m := _marks()
	check_eq(m.on(Vector2(100, 40)), Vector2(0, -30), "north is up, 3 pixels to a m")
	check_eq(m.on(Vector2(110, 50)), Vector2(30, 0), "and east to the right")
	m.ahead = Vector2(1, 0)
	check_eq(m.on(Vector2(110, 50)), Vector2(0, -30), "looking east, east is up")
	check_eq(m.on(Vector2(100, 60)), Vector2(30, 0), "and south to the right")
	m.free()


func test_the_way_ends_at_the_rim() -> void:
	var m := _marks()
	m.way = PackedVector2Array([Vector2(100, 50), Vector2(100, 40), Vector2(200, 40)])
	var line := m.line()
	check_eq(line.size(), 3, "as far as it goes")
	check_near(line[2].length(), m.edge(), 0.01, "and there it stops")
	m.way = PackedVector2Array([Vector2(100, 50), Vector2(100, 40)])
	check_eq(m.line().size(), 2, "all of a short one")
	m.free()


func test_far_is_said_roundly() -> void:
	var map := MiniMap.new()
	map.set_far(7.4)
	check_eq(map.far.text, "7 m", "near, to the m")
	map.set_far(103.0)
	check_eq(map.far.text, "105 m", "far, to 5 m")
	map.set_far(-1.0)
	check_eq(map.far.text, "", "nowhere to go")
	map.free()
