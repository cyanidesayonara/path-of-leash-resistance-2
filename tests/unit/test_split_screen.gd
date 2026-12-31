extends TestCase
## The co-op split screen (SplitScreen, PairSlice; docs/specs/camera.md,
## Co-op): it cuts when the pairs are far apart, the cut faces from one pair
## to the other, neither player's controls turn, and it joins again.

const PLAZA := "res://data/layouts/placa_del_sol.json"
const DT := 1.0 / 60.0


func _world() -> SimWorld:
	return SimWorld.new(1, 2, LayoutFiles.load_layout(PLAZA, DataReader.new()))


func _place(world: SimWorld, i: int, at: Vector3) -> void:
	world.dogs[i].position = at
	world.humans[i].position = at + Vector3(-2.0, 0.0, 0.0)


func _run(world: SimWorld, main: FollowCamera, split: SplitScreen, seconds: float) -> void:
	for _i in int(seconds / DT):
		main.follow_world(world, DT)
		split.update(world, main, DT, true)


func test_slice_is_one_pair_of_the_same_objects() -> void:
	var world := _world()
	var slice := PairSlice.new().fill(world, 1)
	check_eq(slice.dogs.size(), 1, "one dog")
	check(slice.dogs[0] == world.dogs[1], "pair 1's own dog")
	check(slice.ropes[0] == world.ropes[1], "pair 1's own rope")
	check(slice.solids == world.solids, "the same solids")


func test_cuts_far_apart_and_joins_close() -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var world := _world()
	var main := FollowCamera.new()
	tree.root.add_child(main)
	main.set_mode(CameraRig.Mode.STREET)
	var split := SplitScreen.new()
	tree.root.add_child(split)
	split.bind(tree.root)
	main.snap_world(world)
	_run(world, main, split, 0.5)
	check(not split.active, "together: one screen")
	check(split.camera_for(1, main) == main, "together: both steer by the shared camera")
	_place(world, 0, Vector3(12.0, 0.15, 21.0))  # coord-ok: open paving, west
	_place(world, 1, Vector3(42.0, 0.15, 21.0))  # coord-ok: open paving, east
	_run(world, main, split, 0.5)
	check(split.active, "30 m apart: cut")
	check(split.camera_for(1, main) == split.second, "pair 2 steers by their half")
	check(split.normal.x > 0.95, "the cut faces east, to pair 2 (%s)" % split.normal)
	check_near(split.second.rig.yaw, main.rig.yaw, 1e-4, "pair 2's half keeps the shared yaw")
	check_near(
		split.second.control_yaw(), main.control_yaw(), 0.02, "neither player's controls turn"
	)
	_place(world, 1, Vector3(16.0, 0.15, 21.0))  # coord-ok: back beside pair 1
	_run(world, main, split, 2.5)
	check(not split.active, "back together: one screen again")
	split.free()
	main.free()


func test_a_dollhouse_is_cut_seen_from_its_side() -> void:
	# found reading the co-op branch: each half took the street camera, from
	# above and through the floors
	var tree: SceneTree = Engine.get_main_loop()
	for id: String in ["dollhouse_gracia", "dollhouse_sagrada", "dollhouse_metro"]:
		var got := MissionFiles.load_mission(id, DataReader.new())
		var lay: Layout = got[1]
		var world := SimWorld.new(1, 2, lay)
		var m: Mission = got[0]
		world.start_mission(m)
		var main := FollowCamera.new()
		tree.root.add_child(main)
		main.bind_layout(lay)
		var split := SplitScreen.new()
		tree.root.add_child(split)
		split.bind(tree.root)
		# one at the street's west end, one up a floor at the east
		_place(world, 0, Vector3(12.0, 0.15, 14.0))  # coord-ok: the street
		_place(world, 1, Vector3(43.0, 3.35, 10.5))  # coord-ok: the first floor
		for i in 2:
			world.reset_leash(i)
		main.snap_world(world)
		_run(world, main, split, 1.0)
		check(split.active, "%s: 31 m apart, cut" % id)
		var rigs: Array[CameraRig] = [split._rig0, split.second.rig]
		for i in 2:
			var rig := rigs[i]
			check_eq(rig.mode, CameraRig.Mode.SIDE, "%s half %d is side on" % [id, i])
			check_near(rig.yaw, main.rig.yaw, 1e-4, "%s half %d keeps the yaw" % [id, i])
			check_near(rig.pitch_deg, main.rig.side_lock.pitch_deg, 0.5, "%s: and the pitch" % id)
			check(rig.on_screen(world.dogs[i].position, 0.5), "%s half %d has its dog" % [id, i])
		check(split.normal.x > 0.7 and split.normal.y > 0.0, "%s: cut to the right and up" % id)
		split.free()
		main.free()
