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
		var then: Array = taken.get(id, [])
		check_eq(
			then,
			[now["x0"], now["x1"], now["z0"], now["z1"]],
			"%s grew since: python tools/postcards.py %s" % [id, id]
		)


func _read(path: String) -> Dictionary:
	var got: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	return got


func test_a_card_keeps_its_picture_whole() -> void:
	for large: bool in [false, true]:
		var size := Postcard.size_for(400.0, large)
		var edge := 400.0 * Postcard.EDGE
		var tall := (400.0 - edge * 2.0) * Postcard.SHAPE
		check(size.y >= tall + edge * 2.0 - 0.01, "an edge over the picture and one under it")
