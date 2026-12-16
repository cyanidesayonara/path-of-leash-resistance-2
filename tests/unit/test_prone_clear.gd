extends TestCase
## A fallen human's drawn body lies clear of every solid that blocks bodies
## (docs/specs/human-autopilot.md, rule 3). Santtu's PR 115 playtest: flung
## into a wall, the human fell and lay half inside it, because the body was
## always laid out behind its facing, whatever stood there.

const CLEAR := ProneLay.CLEAR
const SAMPLES := 24


func test_a_human_who_falls_against_a_wall_lies_clear_of_it_facing_any_way() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/test_street.json", DataReader.new())
	# north_a's face is at z = -6: stand a body's radius off it.
	for i in 8:
		var w := SimWorld.new(1, 1, lay)
		var v := CapsuleView.new()
		v.bind(w)
		var h := w.humans[0]
		h.position = Vector3(10.0, h.position.y, -6.0 + HumanSim.RADIUS + 0.05)
		var yaw := TAU * float(i) / 8.0
		h.facing = Vector3(sin(yaw), 0.0, cos(yaw))
		w.autopilots[0].trigger_fall(h)
		v.before_step()
		v.draw(1.0)
		var worst := _worst_gap(w, v)
		check(
			worst >= CLEAR, "facing %d of 8: the body clears the wall (closest %.2f m)" % [i, worst]
		)
		v.free()


func test_a_human_who_falls_by_a_pole_lies_clear_of_it() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/test_street.json", DataReader.new())
	var w := SimWorld.new(1, 1, lay)
	var v := CapsuleView.new()
	v.bind(w)
	var h := w.humans[0]
	# Just east of lamp_n1 at (10, -3.6), facing east: backward is the pole.
	h.position = Vector3(10.45, h.position.y, -3.6)
	h.facing = Vector3(1.0, 0.0, 0.0)
	w.autopilots[0].trigger_fall(h)
	v.before_step()
	v.draw(1.0)
	check(_worst_gap(w, v) >= CLEAR, "the body finds the open side")
	v.free()


func test_a_body_dragged_toward_a_wall_turns_clear_of_it() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/test_street.json", DataReader.new())
	var w := SimWorld.new(1, 1, lay)
	var v := CapsuleView.new()
	v.bind(w)
	var h := w.humans[0]
	h.position = Vector3(10.0, h.position.y, -1.0)
	h.facing = Vector3(0.0, 0.0, 1.0)
	w.autopilots[0].trigger_fall(h)
	v.before_step()
	v.draw(1.0)
	# Dragged up against the wall, still fallen: lying backward would cross it.
	h.position = Vector3(10.0, h.position.y, -6.0 + HumanSim.RADIUS + 0.05)
	v.before_step()
	v.draw(1.0)
	check(_worst_gap(w, v) >= CLEAR, "the body turns as it is dragged")
	v.free()


## The smallest gap between the drawn human's center line and any solid
## that blocks bodies.
func _worst_gap(w: SimWorld, v: CapsuleView) -> float:
	var body: Node3D = v._humans[0]
	var floor_y := w.humans[0].position.y
	var worst := INF
	for k in SAMPLES:
		var p := body.transform * Vector3(0.0, ProneLay.along(k, SAMPLES), 0.0)
		for s in w.solids:
			if s.kind.shape == KindRecord.Shape.GROUND or not s.kind.is_solid():
				continue
			if not ProneLay.blocks_lying(s.top(), s.bottom(), floor_y):
				continue
			worst = minf(worst, Collide.gap(s, p))
	return worst


func test_a_fall_in_the_open_lies_backward_as_before() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/test_street.json", DataReader.new())
	var w := SimWorld.new(1, 1, lay)
	var at := Vector3(30.0, 0.0, 0.0)
	var dir := ProneLay.direction(w.solid_grid, at, Vector3.BACK)
	check_vec_near(dir, Vector3.BACK, 1e-5, "nothing in the way: the natural way")
	var b := ProneLay.basis(Vector3.RIGHT)
	check_vec_near(b.y, Vector3.RIGHT, 1e-5, "the body's length along the way")
	check_vec_near(b.z, Vector3.DOWN, 1e-5, "face up")
	check_near(b.determinant(), 1.0, 1e-5, "a rotation, not a mirror")
