extends TestCase
## TiltShiftLens (docs/specs/tilt-shift.md, backlog 20): the band framed
## round what must stay sharp, the strength by setting and view, and the
## rule that gameplay is never blurred, from real camera spots.

const PLAZA := "res://data/layouts/placa_del_sol.json"
const ASPECT := 16.0 / 9.0


func test_settings_parse_cycle_and_scale() -> void:
	check_eq(TiltShiftLens.parse("full"), TiltShiftLens.Setting.FULL, "full")
	check_eq(TiltShiftLens.parse("subtle"), TiltShiftLens.Setting.SUBTLE, "subtle")
	check_eq(TiltShiftLens.parse("nonsense"), TiltShiftLens.Setting.OFF, "anything else is off")
	var s := TiltShiftLens.Setting.OFF
	for want: String in ["subtle", "full", "off"]:
		s = TiltShiftLens.next_setting(s)
		check_eq(TiltShiftLens.setting_name(s), want, "L cycles to %s" % want)
	check_eq(TiltShiftLens.setting_share(TiltShiftLens.Setting.OFF), 0.0, "off is nothing")
	check_eq(TiltShiftLens.setting_share(TiltShiftLens.Setting.FULL), 1.0, "full is all")


func test_the_strength_is_the_setting_times_the_view() -> void:
	var lens := TiltShiftLens.new()
	var one := PackedVector2Array([Vector2(0.0, 20.0)])
	lens.frame(one, TiltShiftLens.Setting.FULL, 0.0)
	check_eq(lens.strength, 0.0, "in play: none, whatever the setting (DECISIONS.md 23)")
	lens.frame(one, TiltShiftLens.Setting.FULL, 1.0)
	check_eq(lens.strength, 1.0, "zoomed out: all of it")
	lens.frame(one, TiltShiftLens.Setting.SUBTLE, 1.0)
	check_eq(lens.strength, TiltShiftLens.SUBTLE, "subtle zoomed out")
	lens.frame(one, TiltShiftLens.Setting.FULL, 0.5)
	check_eq(lens.strength, 0.5, "halfway through the zoom: half")
	lens.frame(one, TiltShiftLens.Setting.FULL, 3.0)
	check_eq(lens.strength, 1.0, "never more than all")


func test_a_sharp_point_never_blurs() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20
	var lens := TiltShiftLens.new()
	for _round in 200:
		var sharp := PackedVector2Array()
		for _i in rng.randi_range(1, 30):
			sharp.append(Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(2.0, 60.0)))
		lens.frame(sharp, TiltShiftLens.Setting.FULL, 1.0)
		for p in sharp:
			check_eq(lens.weight(p.x, p.y), 0.0, "sharp point at %s" % p)


func test_outside_the_band_and_off_the_depth_it_blurs() -> void:
	var lens := TiltShiftLens.new()
	lens.frame(PackedVector2Array([Vector2(0.0, 20.0)]), TiltShiftLens.Setting.FULL, 1.0)
	check_eq(lens.band_half, TiltShiftLens.BAND_HALF, "a lone point gets the least band")
	var edge := TiltShiftLens.BAND_HALF + TiltShiftLens.FALLOFF
	check_near(lens.weight(edge, 20.0), 1.0, 1e-6, "full blur a falloff past the band")
	check_near(lens.weight(-edge, 20.0), 1.0, 1e-6, "below too")
	check(lens.weight(0.0, 80.0) > 0.0, "far behind, inside the band: softened")
	check(lens.weight(0.0, 80.0) <= TiltShiftLens.IN_BAND_DEPTH, "but only a little")
	check(lens.weight(0.0, 5.0) > 0.0, "near in front: softened")
	lens.frame(PackedVector2Array([Vector2(0.0, 20.0)]), TiltShiftLens.Setting.OFF, 1.0)
	check_eq(lens.weight(edge, 80.0), 0.0, "off blurs nothing")


func test_a_wide_pair_widens_the_band() -> void:
	var lens := TiltShiftLens.new()
	var sharp := PackedVector2Array([Vector2(-0.6, 10.0), Vector2(0.5, 14.0)])
	lens.frame(sharp, TiltShiftLens.Setting.FULL, 1.0)
	check_near(lens.focus_y, -0.05, 1e-6, "centered between them")
	check_near(lens.band_half, 0.55 + TiltShiftLens.BAND_PAD, 1e-6, "spans both, padded")


## The rule from camera spots, at full strength as if zoomed out: every
## mode's rig framing the pair on the plaza, a leash between them, projected
## as the lens frames it.
func test_from_every_camera_the_pair_and_leash_stay_sharp() -> void:
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	var world := SimWorld.new(1, 1, lay)
	world.dogs[0].position = Vector3(40.5, 0.15, 24.5)  # coord-ok
	world.humans[0].position = Vector3(37.5, 0.15, 23.5)  # coord-ok
	world.reset_leash(0)
	var sharp_world: Array[Vector3] = []
	sharp_world.append_array([world.dogs[0].position, world.dogs[0].position + Vector3.UP * 0.6])
	sharp_world.append_array(
		[world.humans[0].position, world.humans[0].position + Vector3.UP * HumanSim.HEIGHT]
	)
	sharp_world.append_array(Array(world.ropes[0].points))
	var far_point := world.dogs[0].position + Vector3(0.0, 0.0, -30.0)
	for m: int in [
		CameraRig.Mode.FOLLOW, CameraRig.Mode.STREET, CameraRig.Mode.SHOULDER, CameraRig.Mode.SIDE
	]:
		var rig := CameraRig.new()
		rig.set_mode(m as CameraRig.Mode)
		rig.snap_world(world)
		var sharp := PackedVector2Array()
		for p in sharp_world:
			var ndc := rig.project_ndc(p, ASPECT)
			sharp.append(Vector2(ndc.y, ndc.z))
		var lens := TiltShiftLens.new()
		lens.frame(sharp, TiltShiftLens.Setting.FULL, 1.0)
		var name_m := CameraRig.mode_name(m as CameraRig.Mode)
		for p in sharp:
			check_eq(lens.weight(p.x, p.y), 0.0, "%s: sharp at %s" % [name_m, p])
		if m == CameraRig.Mode.STREET:
			var far_ndc := rig.project_ndc(far_point, ASPECT)
			check(lens.weight(far_ndc.y, far_ndc.z) > 0.3, "street: the plaza's far side blurs")
