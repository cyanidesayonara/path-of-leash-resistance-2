extends TestCase
## Cutscenes (docs/specs/cutscenes.md): keys ease and cut as written, the
## leash sags and resolves, cues fire once in order, skipping waits for
## SKIP_AFTER, the film finishes once, and Walkies? reads whole.

const WALKIES := "res://data/cutscenes/walkies.json"


func _film(doc: Dictionary) -> Cutscene:
	var r := DataReader.new()
	var c := Cutscene.from_dict(doc, "test", r)
	check_eq(r.errors, [] as Array[String], "the test film reads")
	return c


func _doc() -> Dictionary:
	return {
		"id": "t",
		"length": 4.0,
		"actors":
		{
			"rex":
			{
				"kind": "dog",
				"keys":
				[
					[0.0, [0, 0, 0], 0, "stand"],
					[2.0, [2, 0, 0], 90, "crouch", "linear"],
					[3.0, [4, 0, 0], 90, "pull", "cut"],
				]
			}
		},
		"leash": [[0.0, [[0, 1, 0], [1, 1, 0]]], [1.0, ["rex.collar", [0, 1, 0]]]],
		"camera": [[0.0, [0, 2, 5], [0, 0, 0], 40], [2.0, [0, 2, 3], [0, 0, 0], 50, "io"]],
		"cues": [[0.5, "a"], [1.5, "b"], [3.5, "c"]],
		"captions": [[1.0, 2.0, "...", "rex"]],
	}


func test_keys_ease_and_cut_as_written() -> void:
	var c := _film(_doc())
	var mid := c.actor_at("rex", 1.0)
	var mid_at: Vector3 = mid["at"]
	var mid_yaw: float = mid["yaw"]
	var mid_speed: float = mid["speed"]
	check_vec_near(mid_at, Vector3(1, 0, 0), 1e-4, "linear: halfway at half time")
	check_near(mid_yaw, 45.0, 1e-3, "yaw follows")
	check_eq(mid["pose"], "stand", "a pose holds until its key")
	check_near(mid_speed, 1.0, 1e-4, "1 m/s along the segment")
	var held := c.actor_at("rex", 2.9)
	var held_at: Vector3 = held["at"]
	check_vec_near(held_at, Vector3(2, 0, 0), 1e-4, "a cut holds until its key")
	check_eq(held["speed"], 0.0, "and does not stride")
	var jumped: Vector3 = c.actor_at("rex", 3.0)["at"]
	check_vec_near(jumped, Vector3(4, 0, 0), 1e-4, "then jumps")
	check_eq(c.actor_at("rex", 9.0)["pose"], "pull", "the last key holds after")
	var fov_mid: float = c.camera_at(1.0)["fov"]
	var fov_early: float = c.camera_at(0.5)["fov"]
	check_near(fov_mid, 45.0, 1e-3, "io: halfway at the middle")
	check(fov_early < 42.0, "io: slower than linear (42.5) out of the first key")
	check_eq(Cutscene.eased(Cutscene.Ease.IO, 0.0), 0.0, "io starts at 0")
	check_eq(Cutscene.eased(Cutscene.Ease.IO, 1.0), 1.0, "and ends at 1")
	check_vec_near(Cutscene.facing(90.0), Vector3(-1, 0, 0), 1e-5, "yaw 90 faces -x")


func test_the_leash_sags_and_never_through_the_floor() -> void:
	var c := _film(_doc())
	check_eq(c.leash_at(0.5).size(), 2, "the first key's anchors")
	check_eq(c.leash_at(1.5)[0], "rex.collar", "the next key's from its time")
	var line := FilmLeash.line(PackedVector3Array([Vector3(0, 1, 0), Vector3(1, 1, 0)]))
	check_eq(line.size(), FilmLeash.LEASH_SAMPLES + 1, "one span sampled")
	var lowest := INF
	for p in line:
		lowest = minf(lowest, p.y)
	check(lowest < 0.8, "a loose leash sags (%.2f)" % lowest)
	var taut := FilmLeash.line(PackedVector3Array([Vector3(0, 1, 0), Vector3(3, 1, 0)]))
	check_near(
		taut[roundi(FilmLeash.LEASH_SAMPLES * 0.5)].y,
		1.0,
		1e-4,
		"a leash past its length is straight"
	)
	var low := FilmLeash.line(PackedVector3Array([Vector3(0, 0.2, 0), Vector3(0.1, 0.2, 0)]))
	for p in low:
		check(p.y >= FilmLeash.FLOOR_CLEAR - 1e-6, "never through the floor")


func test_cues_fire_once_in_order_and_the_film_finishes_once() -> void:
	var p := CutscenePlayer.new()
	p.cutscene = _film(_doc())
	var ends: Array[bool] = []
	p.finished.connect(func(s: bool) -> void: ends.append(s))
	p.advance(1.0)
	check_eq(p.fired, ["a"] as Array[String], "the cue before 1 s")
	p.advance(1.0)
	p.advance(1.0)
	check_eq(p.fired, ["a", "b"] as Array[String], "once each")
	p.advance(5.0)
	check_eq(p.fired, ["a", "b", "c"] as Array[String], "all by the end")
	check(p.done and not p.skipped, "played through")
	check_eq(p.t, 4.0, "stops at its length")
	p.advance(1.0)
	check_eq(ends, [false] as Array[bool], "says finished once")
	check_eq(p.state()["t"], 4.0, "its state")
	p.free()


func test_a_skip_waits_for_skip_after() -> void:
	var p := CutscenePlayer.new()
	p.cutscene = _film(_doc())
	p.advance(CutscenePlayer.SKIP_AFTER * 0.5)
	check(not p.skip(), "the press that started it does not skip it")
	check(not p.done, "still playing")
	p.advance(CutscenePlayer.SKIP_AFTER)
	check(p.skip(), "a press after skips")
	check(p.done and p.skipped, "skipped")
	check(not p.skip(), "once")
	p.free()


func test_what_counts_as_a_skip() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	check(CutscenePlayer.is_skip(key), "a key")
	key.echo = true
	check(not CutscenePlayer.is_skip(key), "not a held key's repeat")
	var vol := InputEventKey.new()
	vol.keycode = KEY_VOLUMEUP
	vol.pressed = true
	check(not CutscenePlayer.is_skip(vol), "not the volume keys")
	var pad := InputEventJoypadButton.new()
	pad.pressed = true
	check(CutscenePlayer.is_skip(pad), "a pad button")
	var up := InputEventKey.new()
	up.keycode = KEY_SPACE
	check(not CutscenePlayer.is_skip(up), "not a release")
	check(not CutscenePlayer.is_skip(InputEventMouseMotion.new()), "not the mouse moving")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	check(CutscenePlayer.is_skip(click), "a click")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	check(not CutscenePlayer.is_skip(wheel), "not a wheel tick")


func test_a_drives_film_hears_only_the_drives_press() -> void:
	var p := CutscenePlayer.new()
	p.cutscene = _film(_doc())
	p.manual = true
	p.advance(1.0)
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	check(p.hear(key), "the film takes the key, so nothing under it does")
	check(not p.done, "a stray key does not skip a drive's film")
	p.listen = true
	p.hear(key)
	check(p.skipped, "the drive's press does")
	check(not p.hear(key), "a finished film takes nothing")
	p.free()


## The film built and drawn without a scene tree: bodies where their keys
## say, the leash on its anchors, the end faded to black.
func test_the_player_builds_and_draws_walkies() -> void:
	var p := CutscenePlayer.of(WALKIES)
	p.manual = true
	p.build()
	for i in roundi(3.5 / CutscenePlayer.STEP):
		p.advance(CutscenePlayer.STEP)
	for actor_name: String in p.cutscene.actors:
		var want: Vector3 = p.cutscene.actor_at(actor_name, p.t)["at"]
		var got := p.body(actor_name).position
		check_near(got.x, want.x, 1e-4, "%s stands where its keys say (x)" % actor_name)
		check_near(got.z, want.z, 1e-4, "%s stands where its keys say (z)" % actor_name)
	var dog: DogBody = p.body("millie")
	var collar := dog.collar_at()
	check_vec_near(p.anchor_point("millie.collar"), collar, 1e-5, "an anchor rides its body")
	check(p.leash_shown(), "the leash shows once she carries it")
	check_eq(p.fade(), 0.0, "no fade mid-film")
	while not p.done:
		p.advance(CutscenePlayer.STEP)
	check_eq(p.fade(), 1.0, "black at the end")
	check_eq(p.fired.size(), p.cutscene.cues.size(), "every cue fired")
	p.free()


func test_bad_films_say_why() -> void:
	var doc := _doc()
	doc["actors"]["rex"]["keys"][1][3] = "dance"
	doc["leash"] = [[0.0, ["cat.collar", "rex.hand"]]]
	doc["cues"] = [[2.0, "a"], [1.0, "b"]]
	var r := DataReader.new()
	Cutscene.from_dict(doc, "bad", r)
	var all := " ".join(r.errors)
	check(all.contains("pose dance"), "an unknown pose")
	check(all.contains("cat.collar names no actor"), "an unknown actor")
	check(all.contains("not a dog's"), "an anchor the body has not")
	check(all.contains("back in time"), "keys out of order")
	var more := _doc()
	more["length"] = 0
	more["actors"]["cat"] = {"kind": "dog", "keys": [], "color": "#zz"}
	more["camera"][1][3] = 0
	more["camera"][0][0] = "soon"
	more["captions"] = [[1.0, 0.5, "...", "rex"], [1.0, 2.0, "hi", "nobody"]]
	more["set"] = [{"box": [0, 0, 0], "size": [1, 1, 1], "color": "red-ish"}]
	var r2 := DataReader.new()
	Cutscene.from_dict(more, "worse", r2)
	var worse := " ".join(r2.errors)
	check(worse.contains("length must be above 0"), "a film with no length")
	check(worse.contains("worse: cat: has no keys"), "an actor with no keys, named with its file")
	check(worse.contains("color #zz"), "a bad tint")
	check(worse.contains("color red-ish"), "a bad set color")
	check(worse.contains("fov 0.0 is not within 1-179"), "a fov of 0")
	check(worse.contains("must be a number, not soon"), "a time that is not a number")
	check(worse.contains("ends before it starts"), "a caption backwards")
	check(worse.contains("names no actor nobody"), "a caption over nobody")
	check(worse.contains("outside 0-0.00"), "keys past the end")


func test_walkies_reads_whole() -> void:
	var r := DataReader.new()
	var c := Cutscene.load_file(WALKIES, r)
	check_eq(r.errors, [] as Array[String], "Walkies? reads")
	check(c != null and c.length > 10.0, "a film over 10 s")
	check(c.actors.has("millie") and c.actors.has("human"), "Millie and her human")
	check_eq(c.actors["millie"]["kind"], "dog", "Millie is the dog")
	var last: Dictionary = c.cues.back()
	check(Cutscene.num(last["t"]) < c.length, "every cue fires before the end")
	check_eq(c.actor_at("human", 0.0)["pose"], "sit", "the human starts on the sofa")
	var out: Vector3 = c.actor_at("millie", c.length)["at"]
	check(out.z < -2.7, "Millie ends out of the door")
	var pl := CutscenePlayer.of(WALKIES)
	check(pl != null, "the player takes it")
	if pl != null:
		pl.free()


func test_the_arrival_reads_whole_and_names_its_barri() -> void:
	var r := DataReader.new()
	var c := Cutscene.load_file("res://data/cutscenes/arrival.json", r)
	check_eq(r.errors, [] as Array[String], "the arrival reads")
	if c == null:
		return
	check(c.length < 8.0, "short: it plays before a walk")
	var up: Vector3 = c.actor_at("millie", 2.0)["at"]
	var below: Vector3 = c.actor_at("human", 2.0)["at"]
	check(up.y > below.y, "Millie comes up first, hauling her human")
	c.fill({"barri": "Gràcia"} as Dictionary[String, String])
	var named := false
	for cap in c.captions:
		named = named or cap["text"] == "Gràcia"
		check(not str(cap["text"]).contains("{"), "no caption is left unfilled")
	check(named, "the caption names the barri")


func test_a_set_box_moves_and_cuts_as_written() -> void:
	var doc := _doc()
	doc["set"] = [
		{
			"box": [0, 0, 0],
			"size": [1, 1, 1],
			"moves": [[0.0, [0, 2, 0]], [1.0, [0, 0, 0], "linear"], [2.0, [3, 0, 0], "cut"]],
		},
		{"box": [5, 0, 0], "size": [1, 1, 1]},
	]
	var c := _film(doc)
	var box: Dictionary = c.boxes[0]
	check(Cutscene.box_at(box, 0.0).is_equal_approx(Vector3(0, 2, 0)), "starts at its first move")
	check(Cutscene.box_at(box, 0.5).is_equal_approx(Vector3(0, 1, 0)), "linear halfway down")
	check(Cutscene.box_at(box, 1.9).is_equal_approx(Vector3.ZERO), "holds before a cut")
	check(Cutscene.box_at(box, 2.0).is_equal_approx(Vector3(3, 0, 0)), "jumps at the cut")
	check(Cutscene.box_at(c.boxes[1], 1.0).is_equal_approx(Vector3(5, 0, 0)), "a still box stays")
	check_eq(c.light, "day", "the light is day unless a film says")


func test_moving_doors_and_unknown_light_say_why() -> void:
	var doc := _doc()
	doc["light"] = "noir"
	doc["set"] = [
		{"box": [0, 0, 0], "size": [1, 1, 1], "open_at": 1.0, "moves": [[0.0, [0, 0, 0]]]}
	]
	var r := DataReader.new()
	Cutscene.from_dict(doc, "bad", r)
	var all := " ".join(r.errors)
	check(all.contains("light noir is not day or golden"), "an unknown light")
	check(all.contains("a door cannot also move"), "a door that moves")


func test_the_stamp_validates_when_millie_rears() -> void:
	var r := DataReader.new()
	var c := Cutscene.load_file("res://data/cutscenes/stamp.json", r)
	check_eq(r.errors, [] as Array[String], "the stamp film reads")
	if c == null:
		return
	check(c.length < 7.0, "short: it plays over the results card")
	var beep := -1.0
	for cue in c.cues:
		if cue["name"] == "beep":
			beep = Cutscene.num(cue["t"])
	check(beep > 0.0, "the validator beeps")
	check_eq(c.actor_at("millie", beep)["pose"], "rear", "Millie is up when it beeps")
	var light: Dictionary = {}
	for box in c.boxes:
		var moves: Array[Dictionary] = box["moves"]
		if box["glow"] and not moves.is_empty():
			light = box
	check(not light.is_empty(), "the reader has a light that comes on")
	if not light.is_empty():
		var off := Cutscene.box_at(light, beep - 0.1)
		var on := Cutscene.box_at(light, beep + 0.1)
		check(not off.is_equal_approx(on), "the green light shows at the beep, not before")
	c.fill({"barri": "Gràcia"} as Dictionary[String, String])
	var named := false
	for cap in c.captions:
		named = named or str(cap["text"]).ends_with("Gràcia")
	check(named, "the caption names the barri")


func test_the_finale_reads_whole_at_golden_hour() -> void:
	var r := DataReader.new()
	var c := Cutscene.load_file("res://data/cutscenes/finale.json", r)
	check_eq(r.errors, [] as Array[String], "the finale reads")
	if c == null:
		return
	check_eq(c.light, "golden", "the finale plays at golden hour")
	var near: Dictionary = c.camera_at(0.5)
	var far: Dictionary = c.camera_at(c.length)
	var e0: Vector3 = near["eye"]
	var t0: Vector3 = near["target"]
	var e1: Vector3 = far["eye"]
	var t1: Vector3 = far["target"]
	check(e1.distance_to(t1) > e0.distance_to(t0), "the camera ends wider than it starts")
	var pl := CutscenePlayer.of("res://data/cutscenes/finale.json")
	check(pl != null, "the player takes it")
	if pl != null:
		pl.free()


## Santtu saw the human walk through the open door in Walkies?.
func test_nobody_walks_through_a_door() -> void:
	const CLEAR: Dictionary[String, float] = {"dog": 0.2, "human": 0.3}
	for path: String in ["walkies", "arrival", "stamp", "finale"]:
		var r := DataReader.new()
		var c := Cutscene.load_file("res://data/cutscenes/%s.json" % path, r)
		check(c != null, "%s loads" % path)
		if c == null:
			continue
		for box in c.boxes:
			var opens: float = box["open_at"]
			if opens < 0.0:
				continue
			var center: Vector3 = box["center"]
			var size: Vector3 = box["size"]
			var x: float = box["hinge"]
			var hinge := Vector2(x, center.z)
			var span := center.x + signf(center.x - x) * size.x * 0.5 - x
			for i in int(c.length * 50.0):
				var t := i / 50.0
				var u := clampf((t - opens) / CutscenePlayer.DOOR_SWING, 0.0, 1.0)
				var a := deg_to_rad(CutscenePlayer.DOOR_ANGLE)
				a *= Cutscene.eased(Cutscene.Ease.IO, u)
				var tip := hinge + Vector2(cos(a), -sin(a)) * span
				for who: String in c.actors:
					var at: Vector3 = c.actor_at(who, t)["at"]
					var here := Vector2(at.x, at.z)
					var gap := here.distance_to(
						Geometry2D.get_closest_point_to_segment(here, hinge, tip)
					)
					var kind: String = c.actors[who]["kind"]
					if gap < CLEAR[kind]:
						check(false, "%s %.2f s: %s is %.2f m from the door" % [path, t, who, gap])
						return
	check(true, "every door is walked through open")


## A room's own door, which swings in: the same rule, for every film at home.
func test_nobody_stands_in_the_door_of_the_piso() -> void:
	var hinge := FilmRoom.HINGES["Door"]
	for id: String in ["walkies"] + SessionHome.AFTER.keys() + [SessionHome.LOST]:
		var r := DataReader.new()
		var c := Cutscene.load_file("res://data/cutscenes/%s.json" % id, r)
		check_eq(r.errors, [] as Array[String], "%s reads" % id)
		if c == null:
			continue
		check_eq(c.room, "piso", "%s is at home" % id)
		if c.door_at < 0.0:
			continue
		for i in int(c.length * 50.0):
			var t := i / 50.0
			var turned := deg_to_rad(FilmRoom.DOOR_ANGLE) * FilmActing.flung(t - c.door_at)
			var edge := hinge + Vector3(-cos(turned), 0.0, sin(turned)) * 0.9
			for who: String in ["millie", "human"]:
				var at: Vector3 = c.actor_at(who, t)["at"]
				var near := Geometry3D.get_closest_point_to_segment(at, hinge, edge)
				near.y = at.y
				if at.distance_to(near) < 0.2:
					check(false, "%s %.2f s: %s is in the door" % [id, t, who])
					return


func test_acting_that_cannot_be_played_says_why() -> void:
	var doc := _doc()
	doc["room"] = "castle"
	doc["actors"]["rex"]["faces"] = [[0.0, "smug"]]
	doc["actors"]["rex"]["looks"] = [[0.0, "nobody.head"]]
	doc["actors"]["rex"]["hops"] = [[2.0, 1.0, 0.3]]
	var r := DataReader.new()
	Cutscene.from_dict(doc, "bad", r)
	var all := " ".join(r.errors)
	check(all.contains("room castle"), "an unknown room")
	check(all.contains("face smug"), "an unknown face")
	check(all.contains("nobody.head names no actor"), "a look at nobody")
	check(all.contains("lands before it starts"), "a hop backwards")


## A hop squashes, stretches, squashes, and leaves everybody their own size.
func test_a_hop_keeps_its_volume_and_settles() -> void:
	var hops: Array[Dictionary] = [{"from": 1.0, "to": 1.5, "high": 0.4}]
	check_near(FilmActing.height(hops, 1.25), 0.4, 1e-6, "highest in the middle")
	check(FilmActing.stretch(hops, 0.98).y < 0.9, "down before")
	check(FilmActing.stretch(hops, 1.06).y > 1.05, "long going up")
	check(FilmActing.stretch(hops, 1.56).y < 0.9, "flat on landing")
	check(FilmActing.stretch(hops, 3.0).is_equal_approx(Vector3.ONE), "then as before")
	for t: float in [0.9, 1.03, 1.1, 1.52, 1.7]:
		var s := FilmActing.stretch(hops, t)
		check_near(s.x * s.y * s.z, 1.0, 1e-4, "the same dog at %.2f" % t)


func test_home_films_come_in_order_and_once() -> void:
	var p := SaveProgress.new()
	check_eq(SessionHome.next(p, false), "", "nothing before a walk")
	check_eq(SessionHome.next(p, true), "cracked", "a lost walk is mourned")
	check(p.record_film("cracked", ""), "the first time")
	check(not p.record_film("cracked", ""), "and only then")
	check_eq(SessionHome.next(p, true), "", "not twice")
	for i in 6:
		p.record_walk("walk%d" % i, 1)
	for id: String in ["home", "mug", "nap"]:
		check_eq(SessionHome.next(p, false), id, "%s in its turn" % id)
		p.record_film(id, "")
	check_eq(SessionHome.next(p, false), "", "then no more")
	check(SaveProgress.from_dict(p.to_dict()).films.has("nap"), "the save remembers")


func test_every_caption_fits_a_small_window() -> void:
	var face := UiTheme.display(800, 100)
	var net := Progression.load_network()
	var table := Words.table()
	for file in DirAccess.get_files_at("res://data/cutscenes"):
		var c := Cutscene.load_file("res://data/cutscenes/" + file, DataReader.new())
		for said in c.captions:
			var en: String = said["text"]
			if said["actor"] != "":
				continue
			var lines := PackedStringArray([en])
			if table.has(en):
				lines.append_array(table[en])
			for line in lines:
				for st in net.stations:
					var text := line.format({"barri": st["name"]})
					for wide: float in [640.0, 836.0, 1280.0, 1920.0]:
						var px := CutscenePlayer.caption_px(wide)
						var took := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
						check(took < wide * 0.95, "%s: %d of %d px" % [text, took, wide])
