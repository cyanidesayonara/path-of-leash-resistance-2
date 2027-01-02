extends TestCase
## Barri dressing (terrace umbrellas, garland pennants) and golden-scene ambient
## life (circling swifts, floating dust motes) (backlogs 37-38).


func test_ambient_life_animates_swifts_and_motes() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/placa_del_sol.json", DataReader.new())
	var amb := AmbientLife.new()
	amb.bind(lay)
	check_eq(amb._swifts.instance_count, AmbientLife.SWIFT_COUNT, "12 Mediterranean swifts")
	check_eq(amb._motes.instance_count, AmbientLife.MOTE_COUNT, "48 sunlit dust motes")
	var p0 := amb.swift_position(0)
	amb.update(1.0)
	var p1 := amb.swift_position(0)
	check(p0.distance_to(p1) > 1.0, "swifts soar across the plaza")
	for i in AmbientLife.SWIFT_COUNT:
		var from := amb.swift_position(i)
		amb.update(0.05)
		var flies := (amb.swift_position(i) - from) * Vector3(1, 0, 1)
		var faces := -amb.swift_pose(i).basis.z * Vector3(1, 0, 1)
		check(flies.normalized().dot(faces.normalized()) > 0.95, "swift %d flies beak first" % i)
	amb.free()


func test_terrace_umbrellas_and_garland_pennants_pass_layout_audit() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/gracia_loop.json", DataReader.new())
	var built := GreyboxBuilder.build(lay)
	check_eq(
		LayoutAudit.audit(lay, built), [] as Array[String], "gracia audit passes with dressing"
	)
	built.free()


func test_tofu_sits_on_a_bench_and_watches_the_dog() -> void:
	for id: String in ["placa_del_sol", "barceloneta", "gracia_loop"]:
		var lay := LayoutFiles.load_layout("res://data/layouts/%s.json" % id, DataReader.new())
		var tofu := Tofu.new()
		tofu.bind(lay)
		check(tofu.perched, "%s: Tofu has a bench" % id)
		var on := false
		for s in lay.solids:
			var to := s.center - tofu.position
			if s.kind.id == "bench" and Vector2(to.x, to.z).length() < s.half.length():
				on = true
				var foot := s.center.y - s.half.y
				check_near(tofu.position.y - foot, Tofu.SEAT, 0.02, "%s: on its seat" % id)
		check(on, "%s: on a bench, not beside one" % id)
		tofu.update(1.0 / 30.0, PackedVector3Array([tofu.transform * Vector3(0, 0, -8.0)]))
		check_near(tofu.body.asleep, 1.0, 0.01, "%s: a dog 8 m off lets her sleep" % id)
		var dog := tofu.transform * Vector3(-3.0, -0.4, -3.0)
		for _i in 60:
			tofu.update(1.0 / 30.0, PackedVector3Array([dog]))
		check(tofu.body.gaze.x > 0.6, "%s: she looks at the dog" % id)
		check_near(tofu.body.wary, 0.0, 0.01, "%s: calm at 4 m" % id)
		for _i in 60:
			tofu.update(1.0 / 30.0, PackedVector3Array([tofu.transform * Vector3(0, -0.4, -1.0)]))
		check_near(tofu.body.wary, 1.0, 0.01, "%s: ears back at 1 m" % id)
		tofu.free()


func test_tofu_turns_her_head_first_and_sleeps_once_alone() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/placa_del_sol.json", DataReader.new())
	var tofu := Tofu.new()
	tofu.bind(lay)
	var dt := 1.0 / 30.0
	var ahead := PackedVector3Array([tofu.transform * Vector3(-1.5, -0.4, -4.0)])
	for _i in 60:
		tofu.update(dt, ahead)
	check_near(tofu.body.asleep, 0.0, 0.01, "a dog near wakes her")
	check_near(tofu.body.rotation.y, 0.0, 0.01, "a glance is her head's work")
	var beside := PackedVector3Array([tofu.transform * Vector3(-4.0, -0.4, -0.5)])
	for _i in 60:
		tofu.update(dt, beside)
	check(tofu.body.rotation.y > 0.3, "the rest of her follows when her neck will not do")
	check(tofu.body.rotation.y <= Tofu.SWIVEL, "but never her tail into the backrest")
	var washed := 0.0
	for _i in roundi((Tofu.SLEEP_AFTER + 3.0) / dt):
		tofu.update(dt, PackedVector3Array())
		washed = maxf(washed, tofu.body.wash)
	check_near(washed, 1.0, 0.01, "she washes once it has gone")
	check_near(tofu.body.asleep, 1.0, 0.01, "and goes back to sleep")
	tofu.free()
