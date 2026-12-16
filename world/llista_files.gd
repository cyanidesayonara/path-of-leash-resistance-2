class_name LlistaFiles
extends RefCounted
## Reads a barri's Llista (docs/specs/llista.md) from data/llista/: a
## mission record in shape, plus the station it belongs to and which items
## are hidden finds. Entries are read once and kept.

static var _entries: Dictionary[String, Dictionary] = {}


## The Llista at `path` as plain data, without its layout: {path, station,
## layout, items: [{id, label, hidden}]}; empty when it cannot be read.
static func entry(path: String) -> Dictionary:
	if _entries.has(path):
		return _entries[path]
	var r := DataReader.new()
	var doc := LayoutFiles.read_json(path, r)
	var items: Array = []
	for g in r.dicts(doc, "goals", path, r.errors.is_empty()):
		var item := {
			"id": r.text(g, "id", path),
			"label": r.text(g, "label", path),
			"hidden": r.flag(g, "hidden", path),
		}
		items.append(item)
	var out := {
		"path": path,
		"station": r.text(doc, "station", path),
		"layout": r.text(doc, "layout", path),
		"items": items,
	}
	for e in r.errors:
		printerr("llista: ", e)
	if not r.errors.is_empty():
		out = {}
	_entries[path] = out
	return out


## The Llista at `path` resolved against `layout`, its layout already
## loaded; null with the reasons in `r`.
static func load_llista(path: String, layout: Layout, r: DataReader) -> Mission:
	var doc := LayoutFiles.read_json(path, r)
	if not r.errors.is_empty():
		return null
	return Mission.from_dict(doc, layout, path, r)
