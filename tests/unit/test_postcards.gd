extends TestCase
## The metro map's postcards (docs/specs/loop.md): every barri has one, taken
## since it last grew.

const TAKEN := "res://ui/postcards/taken.json"


func test_every_barri_has_a_postcard_of_what_it_is_now() -> void:
	var taken := _read(TAKEN)
	var net := Progression.load_network()
	for id: String in net.barris:
		check(Postcard.picture_of(id) != null, "%s has a postcard (tools/postcards.py)" % id)
		var walks: Array = net.barris[id]["walks"]
		var first: String = walks[0]
		var lay: String = _read(first)["layout"]
		var manifest: Dictionary = _read(lay)["manifest"]
		var now: Dictionary = manifest["worldBounds"]
		var card: Dictionary = taken.get(id, {})
		var then: Array = card.get("bounds", [])
		check_eq(
			then,
			[now["x0"], now["x1"], now["z0"], now["z1"]],
			"%s grew since: python tools/postcards.py %s" % [id, id]
		)


func _read(path: String) -> Dictionary:
	var got: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	return got


func test_a_card_keeps_its_picture_whole() -> void:
	var whole := Rect2(0.0, 0.0, 1.0, 1.0).grow(0.002)
	for id: String in Progression.load_network().barris:
		var near := Postcard.near_of(id)
		check(whole.encloses(near), "%s: a small card shows a part of the large one" % id)
		check(near.size.x < 1.0 or near.size.y == 1.0, "%s: in its shape" % id)
