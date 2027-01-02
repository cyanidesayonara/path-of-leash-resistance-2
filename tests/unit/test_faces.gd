extends TestCase
## What the dogs', Tofu's and the human's faces do (docs/specs/dog-body.md, The face;
## docs/specs/human-body.md, Character).


func test_every_dog_has_teeth_a_tongue_and_lips_that_move() -> void:
	for breed: String in DogBreeds.BREEDS:
		var s := DogSculpt.of(breed)
		for what: String in ["TeethTop", "TeethLow", "Tongue"]:
			check(s.pieces.has(what), "%s has %s" % [breed, what])
		var head: ArrayMesh = s.pieces["Head"]
		var names: Array[String] = []
		for k in head.get_blend_shape_count():
			names.append(String(head.get_blend_shape_name(k)))
		check_eq(names, DogFace.SHAPES, "%s's face" % breed)


func test_every_face_is_one_of_its_own() -> void:
	var faces := {"dog": DogFace.EXPRESSIONS, "human": HumanFace.EXPRESSIONS}
	for who: String in faces:
		var seen: Dictionary = {}
		var all: Dictionary = faces[who]
		for n: String in all:
			var key := str(all[n])
			check(not seen.has(key), "%s's %s is %s again" % [who, n, seen.get(key, "")])
			seen[key] = n
	for n: String in DogFace.EXPRESSIONS:
		for c: String in DogFace.EXPRESSIONS[n]:
			check(DogFace.REST.has(c), "%s moves %s" % [n, c])


func test_every_breed_has_a_character() -> void:
	var rests: Dictionary = {}
	for breed: String in DogBreeds.BREEDS:
		var who: Dictionary = DogFace.TEMPERS.get(breed, {})
		check(DogFace.EXPRESSIONS.has(who.get("rest", "")), "%s at rest" % breed)
		for idle: String in who.get("idles", []):
			check(DogFace.EXPRESSIONS.has(idle), "%s: %s" % [breed, idle])
		rests[who.get("rest", "")] = true
	check(rests.size() >= 5, "not all alike: %s" % [rests.keys()])
	for f: String in FilmActing.FEELINGS:
		var felt: String = DogFace.FELT.get(f, f)
		check(DogFace.EXPRESSIONS.has(felt), "a film's %s has a face" % f)


func test_what_she_does_shows_in_her_face() -> void:
	var d := DogBody.new()
	d.build("mutt")
	_live(d, 1.0)
	check(d.face.now("jaw") < 0.05, "her mouth is shut at rest")
	d.woof = 1.0
	_live(d, 0.3)
	check(d.face.now("jaw") > 0.7, "open to bark")
	d.woof = 0.0
	d.speed = 7.0
	_live(d, 6.0)
	check_eq(d.face.expression(d), "grin", "running is the best there is")
	d.speed = 0.0
	_live(d, 0.5)
	check_eq(d.face.expression(d), "pant", "out of breath after it")
	check(d.face.now("out") > 0.5, "tongue and all")
	_live(d, 14.0)
	check(d.face.expression(d) != "pant", "not for ever")
	d.stirred = "snarl"
	_live(d, 0.5)
	check(d.face.now("snarl") > 0.8, "teeth for a thief")
	d.free()


func test_an_open_mouth_never_stays_open_by_itself() -> void:
	for n: String in ["content", "deadpan", "hope", "focus", "sniff", "asleep"]:
		var e: Dictionary = DogFace.EXPRESSIONS[n]
		check(not e.has("jaw") and not e.has("out"), "%s keeps her mouth shut" % n)


func test_a_walk_stays_with_them() -> void:
	var t := HumanTemper.new()
	for which in HumanTemper.WAYS.size():
		t.be(which)
		check(HumanFace.EXPRESSIONS.has(t.face), "%s at rest" % t.way["id"])
		var seen: Dictionary = {}
		for _k in 60 * 60:
			t.tick(1.0 / 60.0)
			seen[t.face] = true
			check(HumanFace.EXPRESSIONS.has(t.face), t.face)
		check(seen.size() >= 5, "%s: %s in a minute" % [t.way["id"], seen.keys()])
	t.be(1)
	t.moved("sorry", -1.0)
	check_eq(t.face, "sorry", "what just happened is what they wear")
	for _k in 60 * 4:
		t.tick(1.0 / 60.0)
	check(t.face in ["sulk", "sigh"], "and then they sulk: %s" % t.face)
	for _k in 60 * 30:
		t.tick(1.0 / 60.0)
	check(t.spirits > HumanTemper.LOW, "but not all day")


func test_a_scold_a_catch_and_a_good_dog_all_show() -> void:
	var ap := HumanAutopilot.new()
	var t := HumanTemper.new()
	t.witness(ap)
	var was := t.spirits
	ap.mood.good_dogs += 1
	t.witness(ap)
	check_eq(t.face, "smitten", "a good dog")
	check(t.spirits > was, "makes the day")
	ap.mood.scolds += 1
	t.witness(ap)
	check_eq(t.face, "cross", "a scold")
	ap.mood.hero_saves += 1
	t.witness(ap)
	check_eq(t.face, "relief", "a catch")


func test_tofu_hisses_at_whoever_stays_too_near() -> void:
	var c := CatBody.new()
	c.tick(0.1)
	check(not c._gape.visible, "her mouth is shut")
	c.hiss = 1.0
	c.tick(0.1)
	check(c._gape.visible, "and open")
	c.hiss = 0.0
	c.asleep = 1.0
	c.tick(0.1)
	c.asleep = 0.0
	c.tick(0.5)
	check(c._gape.visible, "she yawns when she wakes")
	c.tick(2.0)
	c.tick(0.1)
	check(not c._gape.visible, "once")
	c.free()


func _live(d: DogBody, seconds: float) -> void:
	for _k in roundi(seconds * 60.0):
		d.tick(1.0 / 60.0)
