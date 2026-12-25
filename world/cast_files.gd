class_name CastFiles
extends RefCounted
## Reads where each dog is met (docs/specs/meeting-dogs.md) from
## data/cast.json: {id, station, layout, at (Vector2, x and z), hint, hello}.

const PATH := "res://data/cast.json"
const SKY := 100.0  # m, over everything a barri has


## Every dog who is met somewhere, in the file's order; the reasons for any
## missing are in `r`.
static func all(r: DataReader) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d in r.dicts(LayoutFiles.read_json(PATH, r), "dogs", PATH, true):
		var id := r.text(d, "id", PATH)
		var at := DataReader.pair(d.get("at"))
		if not at.is_finite():
			r.fail(id, "at must be [x, z]")
			continue
		var row := {"id": id, "at": at}
		for key: String in ["station", "layout", "hint", "hello"]:
			row[key] = r.text(d, key, id)
		out.append(row)
	return out


static func on_layout(path: String, r: DataReader) -> Array[Dictionary]:
	return all(r).filter(func(d: Dictionary) -> bool: return d["layout"] == path)


## Where she stands: on the highest ground there, the top of a hill and not
## the street it was built on.
static func foot(at: Vector2, lay: Layout) -> Vector3:
	var over := Vector3(at.x, SKY, at.y)
	return Vector3(at.x, Collide.floor_y(lay.solids, over, lay.ground_y), at.y)
