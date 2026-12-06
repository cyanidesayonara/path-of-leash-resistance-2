class_name LayoutFiles
extends RefCounted
## Reads the registry and a layout from data/ into sim data. TownMapV2
## districtRefs are resolved relative to the layout file, so a map split
## into one file per district loads the same as an inline one.

const REGISTRY_PATH := "res://data/registry.json"


static func read_json(path: String, r: DataReader) -> Dictionary:
	if not FileAccess.file_exists(path):
		r.fail(path, "file not found")
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		r.fail(path, "is not a JSON object")
		return {}
	return parsed


static func load_registry(r: DataReader, path := REGISTRY_PATH) -> Registry:
	return Registry.from_dict(read_json(path, r), r)


## Loads a layout and the registry. Check `r.errors` before using it.
static func load_layout(path: String, r: DataReader) -> Layout:
	var reg := load_registry(r)
	var doc := read_json(path, r)
	var districts: Array = doc.get("districts", [])
	var refs := r.dicts(r.obj(doc, "manifest", path), "districtRefs", path)
	for ref in refs:
		var sub := path.get_base_dir().path_join(r.text(ref, "path", path))
		districts.append(read_json(sub, r))
	doc["districts"] = districts
	return Layout.from_dict(doc, reg, r)
