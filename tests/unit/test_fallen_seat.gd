extends TestCase
## A fallen human is drawn clear of what stands round them (FallenSeat).
## Santtu's PR 115 playtest: flung into a wall, they lay half inside it.
## Measured on the drawn body's own vertices, wherever its pose puts them.

const WALL_Z := -6.0  # test_street's north_a
const SKIN := 0.03  # m a sleeve may brush the wall


func test_a_fall_against_a_wall_is_clear_of_it_facing_any_way() -> void:
	for i in 8:
		var at := Vector3(10.0, 0.0, WALL_Z + HumanSim.RADIUS + 0.05)
		var deep := _deepest(_fallen(at, TAU * i / 8.0))
		check(deep <= SKIN, "facing %d of 8: %.2f m into the wall" % [i, deep])


func test_a_body_dragged_to_a_wall_turns_clear_of_it() -> void:
	var v := _fallen(Vector3(10.0, 0.0, -2.0), PI)
	v._world.humans[0].position.z = WALL_Z + HumanSim.RADIUS + 0.05
	_draw(v, 60)
	var deep := _deepest(v)
	check(deep <= SKIN, "%.2f m into the wall" % deep)


func test_a_fall_by_a_pole_keeps_the_legs_off_it() -> void:
	var v := _fallen(Vector3(10.6, 0.0, -3.6), -PI * 0.5)  # lamp_n1 is at 10, facing it
	var hit := 0
	var lamp := _solid(v, "lamp_n1")
	for p in _points(v):
		if p.y > lamp.bottom() and Collide.gap(lamp, p) <= 0.0:
			hit += 1
	check_eq(hit, 0, "nothing of them is in the lamp")
	v.free()


func test_a_fall_in_the_open_stays_where_and_how_it_fell() -> void:
	var v := _fallen(Vector3(10.0, 0.0, -1.0), 0.4)
	check_near(v._seats[0].turn, 0.0, 1e-4, "not turned")
	check_near(v._seats[0].shift.length(), 0.0, 1e-4, "not moved")
	v.free()


func test_up_again_they_stand_where_the_sim_has_them() -> void:
	var v := _fallen(Vector3(10.0, 0.0, WALL_Z + HumanSim.RADIUS + 0.05), PI)
	check(v._seats[0].shift.length() > 0.05, "moved off the wall")
	v._world.autopilots[0].state = HumanAutopilot.State.WALK
	_draw(v, 90)
	check_near(v._seats[0].shift.length(), 0.0, 1e-3, "back on their feet and place")
	check_near(v._seats[0].turn, 0.0, 1e-3, "facing as they walk")
	v.free()


func _solid(v: CapsuleView, id: String) -> Solid:
	for s in v._world.solids:
		if s.id == id:
			return s
	return null


func _fallen(at: Vector3, yaw: float) -> CapsuleView:
	var lay := LayoutFiles.load_layout("res://data/layouts/test_street.json", DataReader.new())
	var w := SimWorld.new(1, 1, lay)
	var v := CapsuleView.new()
	v.bind(w)
	var h := w.humans[0]
	h.position = Vector3(at.x, h.position.y, at.z)
	h.facing = Vector3(sin(yaw), 0.0, cos(yaw))
	h.hand_off = Vector3(0.0, 0.0, 0.4)  # the leash runs off into the street
	w.autopilots[0].trigger_fall(h)
	_draw(v, 60)
	return v


func _draw(v: CapsuleView, frames: int) -> void:
	for _i in frames:
		v.before_step()
		v.draw(1.0)


## Every drawn vertex of the human, in the world.
func _points(v: CapsuleView) -> PackedVector3Array:
	var out := PackedVector3Array()
	_gather(v._humans[0], v._humans[0].transform, out)
	return out


func _gather(n: Node3D, xf: Transform3D, out: PackedVector3Array) -> void:
	var mi := n as MeshInstance3D
	if mi != null and mi.mesh != null:
		for s in mi.mesh.get_surface_count():
			var pts: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			out.append_array(xf * pts)
	for c in n.get_children():
		var c3 := c as Node3D
		if c3 != null:
			_gather(c3, xf * c3.transform, out)


func _deepest(v: CapsuleView) -> float:
	var deep := 0.0
	for p in _points(v):
		deep = maxf(deep, WALL_Z - p.z)
	v.free()
	return deep
