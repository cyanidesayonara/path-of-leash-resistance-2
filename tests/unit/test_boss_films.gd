extends TestCase
## The bosses' films (docs/specs/bosses.md, Films) and what they needed of
## cutscenes: a stage in the walk's own world, bosses who act, things that
## are carried, and cues that are heard.

const DIR := "res://data/cutscenes/"
const BOSSES: Dictionary[String, String] = {
	"la_gavina": "res://data/layouts/barceloneta.json",
	"el_gegant": "res://data/layouts/gracia_loop.json",
	"el_gat": "res://data/layouts/raval.json",
	"el_drac": "res://data/layouts/park_guell.json",
}


func _film(id: String) -> Cutscene:
	var r := DataReader.new()
	var c := Cutscene.load_file(DIR + id + ".json", r)
	check_eq(r.errors, [] as Array[String], "%s reads whole" % id)
	return c


func test_each_boss_has_two_films_where_it_is_fought() -> void:
	for boss in BOSSES:
		var lay := LayoutFiles.load_layout(BOSSES[boss], DataReader.new())
		for which: String in ["wakes", "settled"]:
			var c := _film("%s_%s" % [boss, which])
			check(lay.anchors.has(c.stage), "%s plays on a spot in its walk" % c.id)
			check(c.length <= 11.0, "%s is short (%.1f s)" % [c.id, c.length])


## A film's camera and cast are out in the open, not in a lamppost.
func test_nobody_stands_in_anything() -> void:
	for boss in BOSSES:
		var lay := LayoutFiles.load_layout(BOSSES[boss], DataReader.new())
		for which: String in ["wakes", "settled"]:
			var c := _film("%s_%s" % [boss, which])
			var at := lay.anchor(c.stage)
			var t := 0.0
			while t <= c.length:
				for who: String in c.actors:
					if c.actors[who]["kind"] in ["dog", "human"]:
						var p: Vector3 = c.actor_at(who, t)["at"]
						_clear(lay, at + p, 0.2, "%s: %s at %.1f s" % [c.id, who, t])
				var eye: Vector3 = c.camera_at(t)["eye"]
				_clear(lay, at + eye, 0.05, "%s: the camera at %.1f s" % [c.id, t])
				t += 0.25


## He is six meters long, and once down all of him is on open ground: the film
## had him stand clear with his back half in the plinth (Santtu, 2026-12-26).
func test_all_of_the_salamander_is_out_of_the_masonry() -> void:
	var lay := LayoutFiles.load_layout(BOSSES["el_drac"], DataReader.new())
	for id: String in ["el_drac_wakes", "el_drac_settled"]:
		var p := _player(id)
		var at := lay.anchor(p.cutscene.stage)
		var drac: DracBody = p._bodies["drac"]
		var looked := 0
		while p.t < p.cutscene.length - 0.1:
			p.advance(CutscenePlayer.STEP)
			if str(p.cutscene.actor_at("drac", p.t)["pose"]) in DracBody.ON_PLINTH:
				continue
			looked += 1
			for k in drac._frames.size():
				var joint := at + drac.transform * drac._frames[k].origin
				joint.y = at.y + drac.position.y
				_clear(lay, joint, 0.3 * drac.size, "%s: joint %d at %.1f s" % [id, k, p.t])
		check(looked > 10, "%s has him down for a while" % id)
		p.free()


func _clear(lay: Layout, p: Vector3, r: float, who: String) -> void:
	for s in lay.solids:
		if not s.kind.is_solid() or s.top() <= p.y + 0.1 or s.bottom() >= p.y + 0.3:
			continue
		check(Collide.gap(s, p) > r, "%s is clear of %s" % [who, s.id])


func test_every_cue_of_every_film_is_a_sound() -> void:
	var make := FilmSounds.makers()
	for f in DirAccess.get_files_at(DIR):
		var c := _film(f.get_basename())
		for cue in c.cues:
			check(make.has(str(cue["name"])), "%s: %s is a sound" % [c.id, cue["name"]])
	for key in make:
		var w: AudioStreamWAV = make[key].call()
		check(w.data.size() > 1000, "%s has something in it" % key)


func test_the_sandwich_goes_from_hand_to_beak_to_dog() -> void:
	var c := _film("la_gavina_wakes")
	var bread := c.boxes[0]
	check_eq(Cutscene.carrier_at(bread, 1.0), "human.hand", "theirs")
	check_eq(Cutscene.carrier_at(bread, 3.1), "gull.beak", "hers")
	var p := _player("la_gavina_wakes")
	while p.t < 2.98:
		p.advance(CutscenePlayer.STEP)
	var hand := p.anchor_point("human.hand")
	var beak := p.anchor_point("gull.beak")
	check(hand.distance_to(beak) < 0.9, "her beak is at their hand (%s, %s)" % [hand, beak])
	p.free()
	p = _player("la_gavina_settled")
	check_eq(Cutscene.carrier_at(p.cutscene.boxes[0], 5.0), "millie.mouth", "and the dog's")
	while p.t < 1.85:
		p.advance(CutscenePlayer.STEP)
	beak = p.anchor_point("gull.beak")
	check(beak.y < 0.25 and beak.y > -0.05, "she puts it down, not drops it (%.2f m)" % beak.y)
	p.free()


## His nose comes down to where the sim says a dog can reach it.
func test_a_bow_puts_his_nose_where_the_fight_has_it() -> void:
	var figure := GegantFigure.new()
	figure.fold(1.0, GegantFigure.BOW_BEND, GegantFigure.BOW_NOD)
	var nose := figure.where(GegantFigure.NOSE)
	var looks := figure.looks()
	check(looks.z < -0.7, "he looks at her, not at his feet (%s)" % looks)
	check_near(-nose.z, GegantBossSim.NOSE, 0.45, "as far ahead (%.2f m)" % -nose.z)
	check(nose.y > 0.3 and nose.y < 0.9, "as low as a dog (%.2f m)" % nose.y)
	figure.free()


## So does his, and the end of his tail is where the leash goes round it.
func test_a_sulk_and_a_nose_are_where_the_fight_has_them() -> void:
	var cat := GatBody.new()
	for _i in 200:
		cat.act("nose", 0.05, 0.0, Vector3(0.0, 0.4, -4.0))
	var nose := cat.where(GatBody.NOSE)
	check_near(-nose.z, GatSim.NOSE, 0.45, "as far ahead (%.2f m)" % -nose.z)
	check(nose.y > 0.3 and nose.y < 1.0, "as low as a dog (%.2f m)" % nose.y)
	for _i in 200:
		cat.act("sulk", 0.05)
	var end := cat.tail_end()
	check_near(end.z, GatSim.POST, 0.15, "his tail as far behind (%s)" % end)
	check(end.y < 0.3, "and down on the ground (%.2f m)" % end.y)
	cat.free()


func test_the_salamanders_nose_is_where_the_fight_has_it() -> void:
	var drac := DracBody.new()
	for _i in 200:
		drac.act("nose", 0.05, Vector3(0.0, 0.4, -4.0))
	var nose := drac.nose()
	check_near(-nose.z, DracSim.NOSE, 0.3, "as far ahead (%.2f m)" % -nose.z)
	check(nose.y > 0.1 and nose.y < 0.8, "as low as a dog (%.2f m)" % nose.y)
	drac.free()


## On his plinth he is the size of the one on the stairs.
func test_he_only_grows_once_he_gets_down() -> void:
	var drac: DracBody = FilmActing.boss("drac", "statue")
	check_near(drac.size, DracBody.STATUE, 0.001, "small")
	for what: String in ["peek", "gulp", "spit"]:
		for _i in 40:
			drac.act(what, 0.05)
		check_near(drac.size, DracBody.STATUE, 0.001, "still small: %s" % what)
	for _i in 40:
		drac.act("walk", 0.05)
	check_near(drac.size, 1.0, 0.001, "and then he is not")
	drac.free()


func test_bad_stagings_say_why() -> void:
	for bad: Array in [
		[{"set": [{"size": [1, 1, 1]}]}, "neither placed"],
		[{"set": [{"size": [1, 1, 1], "carried": [[0, "nobody.hand"]]}]}, "names no actor"],
		[{"actors": {"g": {"kind": "gull", "keys": [[0, [0, 0, 0], 0, "sit"]]}}}, "pose sit"],
	]:
		var doc := {"id": "x", "length": 2.0, "camera": [[0, [0, 1, 4], [0, 1, 0], 40]]}
		var extra: Dictionary = bad[0]
		doc.merge(extra)
		var r := DataReader.new()
		Cutscene.from_dict(doc, "x", r)
		check(" ".join(r.errors).contains(str(bad[1])), "says %s (%s)" % [bad[1], r.errors])


func test_a_film_hushes_the_walk_and_not_itself() -> void:
	AudioBuses.ensure()
	AudioBuses.hush(true)
	check(not _plays(AudioBuses.MUSIC), "no music")
	check(not _plays(AudioBuses.EFFECTS), "no walk")
	check(_plays(AudioBuses.FILM), "the film is heard")
	check(_plays(AudioBuses.MASTER), "and the player's own mute is left alone")
	AudioBuses.hush(false)
	check(_plays(AudioBuses.MUSIC) and _plays(AudioBuses.EFFECTS), "all back after")


func _plays(bus: StringName) -> bool:
	return not AudioServer.is_bus_mute(AudioServer.get_bus_index(bus))


func test_the_cast_is_put_back() -> void:
	var seen := Node3D.new()
	var unseen := Node3D.new()
	unseen.visible = false
	var stage := FilmStage.of(Vector3.ZERO, "mutt", [seen, unseen, null])
	stage.clear()
	check(not seen.visible, "out of the picture")
	stage.give_back()
	check(seen.visible, "and back in")
	check(not unseen.visible, "who was not there still is not")
	seen.free()
	unseen.free()


func _player(id: String) -> CutscenePlayer:
	var p := CutscenePlayer.of(DIR + id + ".json")
	p.manual = true
	p.stage = FilmStage.of(Vector3.ZERO, "mutt", [])
	p.build()
	return p
