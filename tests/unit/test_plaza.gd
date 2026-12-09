extends TestCase
## The grey-box Placa del Sol (backlog 19) and its loose props: the plaza
## loads clean and passes the audit, loose kinds stay out of the sim, the
## pushers stand where the sim's bodies are, and a drive names its layout.

const PLAZA := "res://data/layouts/placa_del_sol.json"


func test_the_plaza_loads_builds_and_passes_the_audit() -> void:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(PLAZA, r)
	check_eq(r.errors, [] as Array[String], "no load errors")
	check(lay.loose.size() >= 20, "loose props placed (%d)" % lay.loose.size())
	check(lay.route("route").size() >= 8, "the human has a walk round the plaza")
	var root := GreyboxBuilder.build(lay)
	check_eq(LayoutAudit.audit(lay, root), [] as Array[String], "audit clean, routes clear")
	root.free()


func test_the_plaza_has_what_the_roadmap_asks_for() -> void:
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	var kinds: Dictionary[String, int] = {}
	for s in lay.solids + lay.loose:
		kinds[s.kind.id] = kinds.get(s.kind.id, 0) + 1
	for k: String in [
		"lamppost", "tree", "bollard", "bench", "cafe_table", "cafe_chair", "handrail"
	]:
		check(kinds.has(k), "a %s in the plaza" % k)
	var plaza := lay.solid("plaza")
	var road := lay.solid("carrer_maspons/0")
	check_near(plaza.top() - road.top(), 0.15, 1e-6, "a kerb down to the road")


func test_loose_props_stay_out_of_the_sim() -> void:
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	for s in lay.loose:
		check(s.kind.loose, "%s is a loose kind" % s.id)
		check(lay.solid(s.id) == null, "%s is not a sim solid" % s.id)
	for s in lay.solids:
		check(not s.kind.loose, "%s: no loose kind among the solids" % s.id)
	var cup := _loose(lay, "cup_1")
	check_near(cup.bottom(), 0.9, 1e-6, "a cup stands on its table's top")


func test_loose_props_are_rigid_bodies_on_their_layer() -> void:
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	var root := GreyboxBuilder.build(lay)
	var pot := root.get_node("pot_1") as RigidBody3D
	check(pot != null, "a flower pot is a rigid body")
	check_near(pot.mass, 4.0, 1e-6, "with its registry mass")
	check_eq(pot.collision_layer, GreyboxBuilder.LAYER_LOOSE, "on the loose layer")
	check(pot.collision_mask & GreyboxBuilder.LAYER_PUSHER != 0, "pushers move it")
	check(pot.collision_mask & GreyboxBuilder.LAYER_STATIC != 0, "it rests on the ground")
	root.free()


func test_audit_catches_a_loose_prop_without_its_body() -> void:
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	var root := GreyboxBuilder.build(lay)
	root.get_node("cup_1").free()
	var pot := root.get_node("pot_1") as RigidBody3D
	pot.collision_layer = GreyboxBuilder.LAYER_STATIC
	for c in pot.get_children():
		if c is CollisionShape3D:
			c.free()
	var problems := LayoutAudit.audit(lay, root)
	check(_any(problems, "cup_1 (cup): 0 rigid bodies and 0 meshes"), "missing body found")
	check(_any(problems, "pot_1: 0 colliders on its rigid body"), "missing collider found")
	check(_any(problems, "pot_1: rigid body not on the loose physics layer"), "wrong layer found")
	root.free()


func test_a_loose_kind_that_could_touch_the_sim_is_refused() -> void:
	var r := DataReader.new()
	var doc := {
		"version": 1,
		"kinds":
		[
			{
				"id": "ground",
				"shape": "ground",
				"rope": "none",
				"body": "walk_through",
				"threat": "stops"
			},
			{
				"id": "road",
				"shape": "ground",
				"rope": "none",
				"body": "walk_through",
				"threat": "stops"
			},
			{
				"id": "sidewalk",
				"shape": "ground",
				"rope": "none",
				"body": "walk_through",
				"threat": "stops"
			},
			{"id": "building", "shape": "box", "rope": "slip", "body": "solid", "threat": "stops"},
			{
				"id": "heavy_pot",
				"shape": "pole",
				"rope": "wrap",
				"body": "solid",
				"threat": "stops",
				"radius": 0.2,
				"height": 0.4,
				"loose": true,
			},
		]
	}
	Registry.from_dict(doc, r)
	check(_any(r.errors, "walk_through and rope none"), "a loose kind may not block")
	check(_any(r.errors, "a loose kind needs a positive mass"), "a loose kind needs mass")


func test_pushers_stand_where_the_bodies_and_the_leash_are() -> void:
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	var world := SimWorld.new(1, 2, lay)
	var pushers := PropPushers.new()
	pushers.bind(world, lay)
	var n := world.ropes[0].points.size()
	check_eq(pushers.positions().size(), 4 + n * 2, "two dogs, two humans, every leash point")
	world.dogs[1].position = Vector3(30.0, 0.15, 30.0)  # coord-ok: anywhere on the plaza
	world.ropes[0].points[3] = Vector3(31.0, 0.6, 30.0)  # coord-ok
	pushers.update()
	var at := pushers.positions()
	check_vec_near(at[1], world.dogs[1].position + Vector3.UP * DogSim.HEIGHT * 0.5, 1e-6, "dog 2")
	check_vec_near(at[4 + 3], world.ropes[0].points[3], 1e-6, "leash point 3")
	pushers.free()


func test_a_drive_names_its_layout() -> void:
	check_eq(
		Drive.layout_of("res://tools/drives/placa_del_sol.json", "x"), PLAZA, "the plaza drive"
	)
	check_eq(Drive.layout_of("res://tools/drives/test_street.json", "x"), "x", "no layout: default")
	check_eq(Drive.layout_of("res://no/such/drive.json", "x"), "x", "no file: default")


func test_no_loose_props_no_stand_ins() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/test_street.json", DataReader.new())
	var pushers := PropPushers.new()
	pushers.bind(SimWorld.new(1, 2, lay), lay)
	pushers.update()
	check_eq(pushers.get_child_count(), 0, "the test street has nothing loose to push")
	pushers.free()


func test_a_snap_keeps_the_stand_ins_out_of_contact() -> void:
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	var pushers := PropPushers.new()
	pushers.bind(SimWorld.new(1, 1, lay), lay)
	check(pushers.is_snapping(), "the start is a snap")
	var body := pushers.get_child(0) as AnimatableBody3D
	check_eq(body.collision_layer, 0, "touching nothing while it jumps")
	for _i in PropPushers.SNAP_FRAMES:
		pushers._physics_process(0.0)
	check(not pushers.is_snapping(), "the snap ends")
	check_eq(body.collision_layer, GreyboxBuilder.LAYER_PUSHER, "and it pushes again")
	pushers.free()


func test_physics_paces_to_the_drive_frame() -> void:
	check_near(Drive.paced_fps("1000"), 1000.0, 1e-6, "read")
	check_near(Drive.paced_fps(""), Drive.PACED_FPS, 1e-6, "default")
	check_near(Drive.paced_fps("fast"), Drive.PACED_FPS, 1e-6, "not a rate")
	var was := [
		Engine.time_scale, Engine.physics_ticks_per_second, Engine.max_physics_steps_per_frame
	]
	for fps: float in [60.0, 1000.0]:
		for proof: bool in [false, true]:
			var d := Drive.new()
			d.proof = proof
			d.pace_physics(fps)
			var ticks := Drive.PROOF_TICKS_PER_FRAME if proof else Drive.TICKS_PER_FRAME
			var steps := Engine.physics_ticks_per_second / fps
			var step_dt := Engine.time_scale / Engine.physics_ticks_per_second
			var what := "%d fps, proof %s" % [fps, proof]
			check_near(step_dt, Drive.PHYSICS_DT, 1e-6, what + ": steps of PHYSICS_DT")
			check_near(steps * step_dt, ticks * SimClock.DT, 1e-6, what + ": a frame's sim time")
			check(Engine.max_physics_steps_per_frame >= ceili(steps), what + ": no steps dropped")
	Engine.time_scale = was[0]
	Engine.physics_ticks_per_second = was[1]
	Engine.max_physics_steps_per_frame = was[2]


func _loose(lay: Layout, id: String) -> Solid:
	for s in lay.loose:
		if s.id == id:
			return s
	return null


func _any(lines: Array[String], needle: String) -> bool:
	for line in lines:
		if line.contains(needle):
			return true
	return false
