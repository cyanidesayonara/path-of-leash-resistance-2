class_name SaveProgress
extends RefCounted
## Versioned player progress save (docs/PROCESS.md, Saves are a promise).
## Stores best stars per walk and preferred dog breed in user://save.json.

const VERSION := 1
const DEFAULT_PATH := "user://save.json"
const MAX_STARS := 3

var version := VERSION
var walks: Dictionary[String, int] = {}
var dog_breed := "mutt"


static func load_save(path := DEFAULT_PATH) -> SaveProgress:
	if not FileAccess.file_exists(path):
		return SaveProgress.new()
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return SaveProgress.new()
	var raw: Dictionary = parsed
	return from_dict(raw)


static func from_dict(raw: Dictionary) -> SaveProgress:
	var out := SaveProgress.new()
	var ver := _as_int(raw.get("version", 0))
	var migrated := _migrate(raw, ver)
	var breed_v: Variant = migrated.get("dog_breed", "mutt")
	if typeof(breed_v) == TYPE_STRING:
		var breed: String = breed_v
		if breed != "":
			out.dog_breed = breed
	var walks_v: Variant = migrated.get("walks", {})
	if typeof(walks_v) == TYPE_DICTIONARY:
		var wdict: Dictionary = walks_v
		for key_v: Variant in wdict.keys():
			if typeof(key_v) != TYPE_STRING:
				continue
			var key: String = key_v
			var val_v: Variant = wdict[key]
			var stars := _as_int(val_v)
			if typeof(val_v) == TYPE_DICTIONARY:
				var entry: Dictionary = val_v
				stars = _as_int(entry.get("stars", 0))
			out.walks[key] = clampi(stars, 0, MAX_STARS)
	return out


static func _as_int(v: Variant) -> int:
	if typeof(v) == TYPE_INT:
		var i: int = v
		return i
	if typeof(v) == TYPE_FLOAT:
		var f: float = v
		return int(f)
	return 0


## Upgrades any older save shape to VERSION without wiping earned progress.
static func _migrate(raw: Dictionary, ver: int) -> Dictionary:
	var out := raw.duplicate(true)
	if ver < 1:
		out["version"] = 1
	return out


func to_dict() -> Dictionary:
	var wout: Dictionary = {}
	for k: String in walks.keys():
		wout[k] = {"stars": walks[k], "completed": walks[k] > 0}
	return {"version": VERSION, "dog_breed": dog_breed, "walks": wout}


func save_to(path := DEFAULT_PATH) -> Error:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(to_dict(), "\t") + "\n")
	f.close()
	return OK


func save_breed(breed: String, path := DEFAULT_PATH) -> void:
	dog_breed = breed
	save_to(path)


func record_walk(mission_path: String, stars: int) -> bool:
	if mission_path == "":
		return false
	var clamped := clampi(stars, 0, MAX_STARS)
	var prev: int = walks.get(mission_path, 0)
	if clamped > prev:
		walks[mission_path] = clamped
		return true
	if not walks.has(mission_path):
		walks[mission_path] = clamped
		return true
	return false


func stars_for(mission_path: String) -> int:
	return walks.get(mission_path, 0)


func total_stars() -> int:
	var total := 0
	for s: int in walks.values():
		total += s
	return total
