class_name SaveProgress
extends RefCounted
## Versioned player progress save (docs/PROCESS.md, Saves are a promise).
## Stores best stars per walk, preferred dog breed and the station the
## metro map opens on (docs/specs/loop.md) and each barri's Llista items met
## (docs/specs/llista.md) in user://save.json.

const VERSION := 6
## Where the map opens for a save that never chose (data/network.json's start).
const START_STATION := "gracia"
const DEFAULT_PATH := "user://save.json"
const MAX_STARS := 3
## Who each player starts with: theirs without a meeting.
const FIRST_DOGS: Dictionary[String, String] = {"dog_breed": "mutt", "dog_breed_2": "bichon"}

var version := VERSION
var walks: Dictionary[String, int] = {}
var dog_breed := "mutt"
## The second player's dog, in co-op.
var dog_breed_2 := "bichon"
var muted := false
var light := ""
var camera_mode := ""
var last_station := START_STATION
## The intro (docs/specs/cutscenes.md) played once, skipped or not. A save
## without it has not seen it: older saves need no migration.
var intro_seen := false
## Per Llista id, the ids of its items met, in the order they were met.
var llista: Dictionary[String, PackedStringArray] = {}
## The stations whose arrival film has played (docs/specs/cutscenes.md).
var arrived := PackedStringArray()
## The films at home that have played (SessionHome), by id.
var films := PackedStringArray()
## The stamps the player has been shown (decision 36): a stamp is worked
## out from walks and Llista items, and lands once, on the results card or
## when the map opens. A save from before version 5 has not said which it
## showed (`stamps_known` false): the session takes them as shown.
var stamps := PackedStringArray()
var stamps_known := true
## What each player's human looks like (HumanLook), or nothing for as usual.
## A save without them needs no migration.
var human_looks: Array[Dictionary] = [{}, {}]
## The dogs met (docs/specs/meeting-dogs.md), by breed id, in that order.
var dogs_met := PackedStringArray()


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
	var second_v: Variant = migrated.get("dog_breed_2", out.dog_breed_2)
	if typeof(second_v) == TYPE_STRING and str(second_v) != "":
		out.dog_breed_2 = str(second_v)
	var muted_v: Variant = migrated.get("muted", false)
	if typeof(muted_v) == TYPE_BOOL:
		var m: bool = muted_v
		out.muted = m
	var light_v: Variant = migrated.get("light", "")
	if typeof(light_v) == TYPE_STRING:
		var l: String = light_v
		out.light = l
	var cam_v: Variant = migrated.get("camera_mode", "")
	if typeof(cam_v) == TYPE_STRING:
		var c: String = cam_v
		out.camera_mode = c
	var station_v: Variant = migrated.get("last_station", START_STATION)
	if typeof(station_v) == TYPE_STRING and str(station_v) != "":
		out.last_station = str(station_v)
	var seen_v: Variant = migrated.get("intro_seen", false)
	out.intro_seen = typeof(seen_v) == TYPE_BOOL and seen_v == true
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
	out.arrived = _texts(migrated.get("arrived", []))
	out.films = _texts(migrated.get("films", []))
	var stamps_v: Variant = migrated.get("stamps", null)
	out.stamps_known = typeof(stamps_v) == TYPE_ARRAY
	out.stamps = _texts(stamps_v)
	out.dogs_met = _texts(migrated.get("dogs_met", []))
	var looks_v: Variant = migrated.get("human_looks", [])
	if typeof(looks_v) == TYPE_ARRAY:
		var looks: Array = looks_v
		for i in mini(looks.size(), out.human_looks.size()):
			if typeof(looks[i]) == TYPE_DICTIONARY:
				out.human_looks[i] = looks[i]
	var llista_v: Variant = migrated.get("llista", {})
	if typeof(llista_v) == TYPE_DICTIONARY:
		var ldict: Dictionary = llista_v
		for key_v: Variant in ldict.keys():
			var ids_v: Variant = ldict[key_v]
			if typeof(key_v) != TYPE_STRING or typeof(ids_v) != TYPE_ARRAY:
				continue
			var ids: Array = ids_v
			var kept := PackedStringArray()
			for id_v: Variant in ids:
				if typeof(id_v) == TYPE_STRING and not kept.has(str(id_v)):
					kept.append(str(id_v))
			out.llista[str(key_v)] = kept
	return out


## The strings in a list, each once.
static func _texts(v: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	if typeof(v) == TYPE_ARRAY:
		var list: Array = v
		for item: Variant in list:
			if typeof(item) == TYPE_STRING and not out.has(str(item)):
				out.append(str(item))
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
	if ver < 2:
		if not out.has("muted"):
			out["muted"] = false
		if not out.has("light"):
			out["light"] = ""
		if not out.has("camera_mode"):
			out["camera_mode"] = ""
		out["version"] = 2
	if ver < 3:
		if not out.has("last_station"):
			out["last_station"] = START_STATION
		out["version"] = 3
	if ver < 4:
		if not out.has("llista"):
			out["llista"] = {}
		out["version"] = 4
	if ver < 6:
		# the dogs could all be picked until now: whoever was, stays
		if not out.has("dogs_met"):
			var kept: Array[String] = []
			for key: String in FIRST_DOGS:
				var breed: Variant = out.get(key, FIRST_DOGS[key])
				if typeof(breed) == TYPE_STRING and breed != "" and breed != FIRST_DOGS[key]:
					kept.append(str(breed))
			out["dogs_met"] = kept
		out["version"] = 6
	return out


func to_dict() -> Dictionary:
	var wout: Dictionary = {}
	for k: String in walks.keys():
		wout[k] = {"stars": walks[k], "completed": walks[k] > 0}
	var lout: Dictionary = {}
	for k: String in llista.keys():
		lout[k] = Array(llista[k])
	return {
		"version": VERSION,
		"dog_breed": dog_breed,
		"dog_breed_2": dog_breed_2,
		"muted": muted,
		"light": light,
		"camera_mode": camera_mode,
		"last_station": last_station,
		"intro_seen": intro_seen,
		"walks": wout,
		"llista": lout,
		"arrived": Array(arrived),
		"films": Array(films),
		"stamps": Array(stamps),
		"dogs_met": Array(dogs_met),
		"human_looks": human_looks.duplicate(true),
	}


func save_to(path := DEFAULT_PATH) -> Error:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(to_dict(), "\t") + "\n")
	f.close()
	return OK


func save_muted(m: bool, path := DEFAULT_PATH) -> void:
	muted = m
	save_to(path)


func save_camera(mode: String, path := DEFAULT_PATH) -> void:
	camera_mode = mode
	save_to(path)


func save_intro_seen(path := DEFAULT_PATH) -> void:
	intro_seen = true
	save_to(path)


func save_station(station: String, path := DEFAULT_PATH) -> void:
	last_station = station
	save_to(path)


## The walks finished at least once (any stars), in no set order.
func finished_walks() -> Array[String]:
	var out: Array[String] = []
	for k: String in walks.keys():
		out.append(k)
	return out


## Whether anything has been played: the title then offers Continue.
func has_progress() -> bool:
	return not walks.is_empty() or last_station != START_STATION or not llista.is_empty()


func save_light(preset: String, path := DEFAULT_PATH) -> void:
	light = preset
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


## Records the arrival film at `station` as played; true the first time.
func record_arrival(station: String, path := DEFAULT_PATH) -> bool:
	if arrived.has(station):
		return false
	arrived.append(station)
	if path != "":
		save_to(path)
	return true


## Records a film at home as played; true the first time.
func record_film(id: String, path := DEFAULT_PATH) -> bool:
	if films.has(id):
		return false
	films.append(id)
	if path != "":
		save_to(path)
	return true


## Records a stamp as shown; true the first time. Saves when `path` is set.
func record_stamp(station: String, path := DEFAULT_PATH) -> bool:
	stamps_known = true
	if stamps.has(station):
		return false
	stamps.append(station)
	if path != "":
		save_to(path)
	return true


func has_met(breed: String) -> bool:
	return breed == FIRST_DOGS["dog_breed"] or dogs_met.has(breed)


## Whether player `who` may walk `breed`: one either has met, or their first.
func may_walk(breed: String, who := 0) -> bool:
	return has_met(breed) or (who == 1 and breed == FIRST_DOGS["dog_breed_2"])


## Records a dog met; true the first time. Saves when `path` is set.
func record_met(breed: String, path := DEFAULT_PATH) -> bool:
	if has_met(breed):
		return false
	dogs_met.append(breed)
	if path != "":
		save_to(path)
	return true


## The items of list `list_id` met so far.
func llista_met(list_id: String) -> Array[String]:
	var out: Array[String] = []
	if llista.has(list_id):
		for id in llista[list_id]:
			out.append(id)
	return out


## Records items met; true when any was new.
func record_llista(list_id: String, ids: Array[String]) -> bool:
	var kept: PackedStringArray = llista.get(list_id, PackedStringArray())
	var grew := false
	for id in ids:
		if not kept.has(id):
			kept.append(id)
			grew = true
	llista[list_id] = kept
	return grew
