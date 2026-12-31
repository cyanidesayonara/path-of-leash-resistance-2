class_name MissionFiles
extends RefCounted
## Reads a mission (docs/specs/missions.md) and the layout it names from
## data/missions/.


## Resolves a bare mission id (e.g. "dollhouse_gracia") to its data/missions/ path.
static func resolve(path: String) -> String:
	if path != "" and not path.contains("/") and not path.ends_with(".json"):
		return "res://data/missions/%s.json" % path
	return path


## The mission at `path` and its layout, [mission, layout]; check `r.errors`
## before using either.
static func load_mission(path: String, r: DataReader) -> Array:
	var full := resolve(path)
	var doc := LayoutFiles.read_json(full, r)
	if not r.errors.is_empty():
		return [null, null]
	var layout_path := r.text(doc, "layout", full)
	var layout := LayoutFiles.load_layout(layout_path, r)
	if not r.errors.is_empty():
		return [null, layout]
	return [Mission.from_dict(doc, layout, full, r), layout]


## The layout a mission names, or `fallback` when it cannot be read.
static func layout_of(path: String, fallback: String) -> String:
	var full := resolve(path)
	var r := DataReader.new()
	var doc := LayoutFiles.read_json(full, r)
	return r.text(doc, "layout", full, fallback, false) if r.errors.is_empty() else fallback
