extends TestCase
## The traffic is vehicles, not boxes (docs/specs/hazards.md, How it looks):
## one for each in the sim, wheels turned by the way they go, and riders who
## reach the bars and the pedals they are drawn holding.

const ARM := CrowdBodies.SHOULDER_Y - CrowdBodies.ELBOW_Y + 0.265  # as the shader has it
const LEG := CrowdBodies.HIP_Y - 0.07


func test_every_vehicle_is_drawn_and_rolls() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/placa_del_sol.json", DataReader.new())
	var w := SimWorld.new(1, 1, lay)
	var view := HazardView.new()
	view.bind(w)
	check_eq(view.get_child_count(), w.hazards.kinds.size(), "one drawn per vehicle")
	var none: Array[DogSim] = []
	var nobody: Array[HumanSim] = []
	var far := PackedFloat32Array()
	far.resize(w.hazards.kinds.size())
	for _t in SimClock.HZ * 6:
		view.before_step()
		w.hazards.step(none, nobody, SimClock.DT)
		view.draw(1.0)
	for i in w.hazards.kinds.size():
		var top := HazardSim.speed_of(w.hazards.kinds[i]) * 6.5
		var went := view.turned(i)
		check(went > 0.5, "vehicle %d rolled (%.1f m)" % [i, went])
		check(went < top, "no farther than it drove (%.1f m)" % went)
	view.free()


func test_a_vehicle_fits_what_the_sim_hits() -> void:
	var view := HazardView.new()
	for kind: int in HazardView.NAMES:
		var node: Node3D = view.call("_build", kind, 0)
		var box := AABB()
		for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			var at := mi.transform
			var up: Node3D = mi.get_parent()
			while up != node:  # a part hung on a part
				at = up.transform * at
				up = up.get_parent()
			box = box.merge(at * mi.get_aabb())
		check(box.position.y > -0.03, "%s: wheels on the ground" % HazardView.NAMES[kind])
		check(
			box.size.x * 0.5 < HazardSim.radius_of(kind) + 0.12,
			"%s: no wider than what hits you (%.2f)" % [HazardView.NAMES[kind], box.size.x]
		)
	view.free()


func test_riders_reach() -> void:
	for kind: int in HazardView.SEATS:
		var seat: Dictionary = HazardView.SEATS[kind]
		var at: Vector3 = seat["at"]
		var foot: Vector2 = seat["foot"]
		var grip: Vector2 = seat["grip"]
		var hip := Vector2(at.y + CrowdBodies.HIP_Y, at.z)
		var label: String = HazardView.NAMES[kind]
		var crank := HazardView.CRANK if kind != HazardSim.Kind.SCOOTER else 0.0
		check(foot.distance_to(hip) + crank < LEG + 0.02, "%s: feet on it" % label)
		# up from the hips, leaning forward (y, z)
		var back := CrowdBodies.SHOULDER_Y - CrowdBodies.HIP_Y
		var lean: float = HazardView.LEAN[kind]
		var shoulder := hip + Vector2(cos(lean), -sin(lean)) * back
		check(grip.distance_to(shoulder) < ARM + 0.02, "%s: hands on the bars" % label)
