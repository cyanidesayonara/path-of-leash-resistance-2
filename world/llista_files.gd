class_name LlistaFiles
extends RefCounted
## Reads the barris' Llistes (docs/specs/llista.md) from data/llista/.

const DIR := "res://data/llista"


## Every list's path, sorted.
static func paths() -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with(".json"):
			out.append(DIR.path_join(f))
	out.sort()
	return out


## The list at `path` and its layout, [llista, layout]; check `r.errors`.
static func load_llista(path: String, r: DataReader) -> Array:
	var doc := LayoutFiles.read_json(path, r)
	if not r.errors.is_empty():
		return [null, null]
	var layout := LayoutFiles.load_layout(r.text(doc, "layout", path), r)
	if not r.errors.is_empty():
		return [null, layout]
	return [Llista.from_dict(doc, layout, path, r), layout]


## The list on a layout already loaded, or null when the layout has none
## or it does not load (the reason in `r`).
static func for_layout(layout_path: String, layout: Layout, r: DataReader) -> Llista:
	for path in paths():
		var doc := LayoutFiles.read_json(path, r)
		if not r.errors.is_empty():
			return null
		if r.text(doc, "layout", path) == layout_path:
			return Llista.from_dict(doc, layout, path, r)
	return null


## The list whose barri sits at `station`, or "" for none.
static func path_at(station: String) -> String:
	var r := DataReader.new()
	for path in paths():
		var doc := LayoutFiles.read_json(path, r)
		if r.errors.is_empty() and r.text(doc, "station", path, "", false) == station:
			return path
	return ""


## Each station's list without loading its layout: station -> {id, total,
## core (Array[String] of core item ids)}, for the map and the stamp rule.
static func by_station() -> Dictionary[String, Dictionary]:
	var out: Dictionary[String, Dictionary] = {}
	for path in paths():
		var r := DataReader.new()
		var doc := LayoutFiles.read_json(path, r)
		if not r.errors.is_empty():
			continue
		var station := r.text(doc, "station", path, "", false)
		if station != "":
			var goals := r.dicts(doc, "goals", path)
			var core: Array[String] = []
			for g in goals:
				if g.get("core", false) == true:
					core.append(r.text(g, "id", path))
			out[station] = {"id": r.text(doc, "id", path), "total": goals.size(), "core": core}
	return out
