class_name MissionFiles
extends RefCounted
## Reads a mission (docs/specs/missions.md) and the layout it names from
## data/missions/.


## The mission at `path` and its layout, [mission, layout]; check `r.errors`
## before using either.
static func load_mission(path: String, r: DataReader) -> Array:
	var doc := LayoutFiles.read_json(path, r)
	if not r.errors.is_empty():
		return [null, null]
	var layout_path := r.text(doc, "layout", path)
	var layout := LayoutFiles.load_layout(layout_path, r)
	if not r.errors.is_empty():
		return [null, layout]
	return [Mission.from_dict(doc, layout, path, r), layout]


## The layout a mission names, or `fallback` when it cannot be read.
static func layout_of(path: String, fallback: String) -> String:
	var r := DataReader.new()
	var doc := LayoutFiles.read_json(path, r)
	return r.text(doc, "layout", path, fallback, false) if r.errors.is_empty() else fallback
