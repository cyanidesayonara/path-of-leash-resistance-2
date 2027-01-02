extends TestCase
## Choosing your human (docs/specs/your-human.md).


func test_a_look_is_checked_part_by_part() -> void:
	check_eq(HumanLook.valid(null, 0), HumanLook.usual(0), "nothing saved: as usual")
	check_eq(HumanLook.valid("him", 1), HumanLook.usual(1), "nonsense: as usual")
	var raw := {"hair": 3.0, "skin": 99, "shoes": -1, "top_color": "red", "hat": 2}
	var look := HumanLook.valid(raw, 0)
	check_eq(look["hair"], 3, "a part that makes sense is kept")
	for id: String in ["skin", "shoes", "top_color"]:
		check_eq(look[id], 0, "%s falls back" % id)
	check(not look.has("hat"), "a part nobody knows is dropped")


func test_the_usual_two_are_the_series_own() -> void:
	var him := HumanLook.paints(HumanLook.usual(0), 0)
	var her := HumanLook.paints(HumanLook.usual(1), 1)
	check_eq(him["jacket"], Color("#3d73c7"), "PoLR 1's blue")
	check_eq(him["hair_style"], "mop", "his bed hair")
	check_eq(her["hair_style"], "bun", "her bun")
	var hers := HumanBody.color_of(her, "reel")
	check(HumanBody.color_of(him, "reel") != hers, "the reels tell them apart")


func test_every_part_has_something_for_each_option() -> void:
	check_eq(HumanLook.HAIRS.size(), HumanLook.HAIR_NAMES.size(), "every hair has a name")
	check_eq(HumanLook.IRISES.size(), HumanLook.HAIR_COLORS.size(), "and eyes to go with it")
	check_eq(HumanLook.SOLES.size(), HumanLook.SHOES.size(), "every shoe has a sole")
	check_eq(HumanLook.SOCKS.size(), HumanLook.SHOES.size(), "and a sock")
	for part in HumanLook.PARTS:
		check(HumanLook.count(str(part["id"])) > 1, "%s: a choice" % part["id"])


func test_the_dice_never_gives_the_same_one_back() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var look := HumanLook.usual(0)
	for _k in 40:
		var next := HumanLook.rolled(look, rng)
		check(next != look, "somebody else")
		check_eq(HumanLook.valid(next, 0), next, "and somebody possible")
		look = next


func test_every_top_goes_with_every_bottoms() -> void:
	check_eq(HumanLook.TOPS.size(), HumanLook.TOP_NAMES.size(), "every top has a name")
	check_eq(HumanLook.BOTTOMS.size(), HumanLook.BOTTOM_NAMES.size(), "and all bottoms")
	var body := HumanBody.new()
	for top in HumanLook.TOPS.size():
		for bottoms in HumanLook.BOTTOMS.size():
			var look := HumanLook.usual(0)
			look["top"] = top
			look["bottoms"] = bottoms
			body.build(look)
			var wears := HumanWear.pieces(HumanLook.TOPS[top], HumanLook.BOTTOMS[bottoms])
			var worn: Array[String] = []
			for skin: MeshInstance3D in body._bones.find_children(
				"*", "MeshInstance3D", true, false
			):
				worn.append(String(skin.name))
				for i in skin.mesh.get_surface_count():
					var cloth := skin.get_surface_override_material(i)
					check(cloth != null, "%s: every cloth has a color" % skin.name)
			worn.sort()
			wears.sort()
			check_eq(worn, wears, "only what was chosen")
	body.free()


func test_a_save_from_before_the_tops_keeps_its_colors() -> void:
	var look := HumanLook.valid({"hoodie": 3, "trousers": 2}, 0)
	check_eq([look["top_color"], look["pants"]], [3, 2], "the colors stay")
	check_eq([look["top"], look["bottoms"]], [0, 0], "on the hoodie and jeans they were")


func test_every_hair_and_face_builds_and_keeps_the_pose() -> void:
	var body := HumanBody.new()
	body.build(HumanLook.usual(0))
	body.mood = HumanBody.Mood.CALL
	for _k in 60:
		body.tick(1.0 / 60.0)
	var held := body.phone.position
	for hair in HumanLook.HAIRS.size():
		for face in 2:
			var look := HumanLook.usual(0)
			look["hair"] = hair
			look["face"] = face
			look["glasses"] = hair % 3
			body.build(look)
			check_eq(body.legs.size(), 2, "two legs")
			check_eq(body.arms.size(), 2, "two arms")
			check(body.phone.position.distance_to(held) < 0.01, "the pose is kept")
	body.free()


func test_bodies_of_every_size_hold_the_same_leash() -> void:
	var body := HumanBody.new()
	var heads: Array[float] = []
	for height in HumanLook.HEIGHTS.size():
		for build in HumanLook.BUILDS.size():
			var look := HumanLook.usual(0)
			look["height"] = height
			look["build"] = build
			body.build(look)
			check_near(body.scale.y, HumanLook.HEIGHTS[height], 1e-6, "as tall as chosen")
			var held := Vector3(0.35, 0.95, -0.2)
			body.leash_hand = body.transform.affine_inverse() * held
			for _k in 30:
				body.tick(1.0 / 60.0)
			var fist: Node3D = body.arms[1][2]
			var nose := body.transform * (fist.transform * body._nose)
			check(nose.distance_to(held) < 0.01, "the reel is where the leash is")
			var foot: Node3D = body.legs[0][2]
			check((body.transform * foot.position).y > 0.04, "on the ground, not in it")
		heads.append((body.transform * body.point("head")).y)
	for k in range(1, heads.size()):
		check(heads[k] > heads[k - 1] + 0.05, "each taller than the last")
	var old := HumanLook.valid({"hair": 2}, 0)
	check_eq([old["height"], old["build"], old["head"]], [2, 2, 1], "a save from before: as he was")
	body.free()


func test_the_picker_changes_one_part_at_a_time() -> void:
	var picker := HumanPicker.new()
	picker.set_parts(HumanLook.PARTS)
	var got: Array[Dictionary] = []
	picker.changed.connect(func(look: Dictionary, _who: int) -> void: got.append(look.duplicate()))
	picker.open([HumanLook.usual(0), HumanLook.usual(1)])
	picker.row("hair").turn(-1)
	check_eq(got[-1]["hair"], HumanLook.HAIRS.size() - 1, "round the end")
	picker.row("skin").choose(2)
	check_eq(got[-1]["skin"], 2, "the skin asked for")
	check_eq(got[-1]["hair"], HumanLook.HAIRS.size() - 1, "and the hair stays")
	picker.choose_for(1)
	check_eq(got[-1], HumanLook.usual(1), "the second player's own")
	check(picker.handle_key(KEY_T), "it takes every key")
	picker.handle_key(KEY_ESCAPE)
	check(not picker.showing, "Esc closes it")
	picker.free()


func test_a_save_keeps_the_looks() -> void:
	var saved := SaveProgress.new()
	var look := HumanLook.usual(0)
	look["hair"] = 5
	saved.human_looks[0] = look
	var text := JSON.stringify(saved.to_dict())
	var raw: Dictionary = JSON.parse_string(text)
	var back := SaveProgress.from_dict(raw)
	check_eq(HumanLook.valid(back.human_looks[0], 0), look, "as it was chosen")
	check_eq(HumanLook.valid(back.human_looks[1], 1), HumanLook.usual(1), "never chosen")
	var old := SaveProgress.from_dict({"version": 6})
	check_eq(HumanLook.valid(old.human_looks[0], 0), HumanLook.usual(0), "an older save")
