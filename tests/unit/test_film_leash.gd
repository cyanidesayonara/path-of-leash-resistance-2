extends TestCase
## Where a film's leash is held, and its reel (FilmLeash).


## They sat on the sofa at home holding a reel with no leash on it.
func test_a_reel_is_only_where_the_leash_is_held() -> void:
	for id: String in ["home", "walkies", "nap", "arrival"]:
		var p := CutscenePlayer.new()
		p.cutscene = Cutscene.load_file("res://data/cutscenes/%s.json" % id, DataReader.new())
		p.manual = true
		p.build()
		while not p.done:
			p.advance(0.25)
			var held := p.cutscene.leash_at(p.t)
			var grip: Node3D = (p.body("human") as HumanBody).arms[1][2]
			var in_hand := (grip.get_node("Reel") as Node3D).visible
			check_eq(in_hand, held.has("human.hand"), "%s at %.1f: in their hand" % [id, p.t])
			check_eq(p._leash.reel.visible, held.size() > 1 and not in_hand, "%s: by itself" % id)
		p.free()
