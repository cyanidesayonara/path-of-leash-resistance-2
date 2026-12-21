class_name Progression
extends RefCounted
## The metro network and what the player has opened on it (backlog 52,
## docs/specs/loop.md): which stations are open, which barris are stamped,
## and what one more finished walk stamps and opens. Read from
## data/network.json; stamps are worked out from the finished walks a save
## holds, never stored.

const DEFAULT_PATH := "res://data/network.json"

var start := ""
## {id, name, pt (Vector2, a share of the diagram), line}, in map order.
var stations: Array[Dictionary] = []
## {line, stops (Array[String])}.
var routes: Array[Dictionary] = []
## station id -> {walks, core}, each an Array[String] of mission paths.
var barris: Dictionary[String, Dictionary] = {}
var errors: Array[String] = []


static func load_network(path := DEFAULT_PATH) -> Progression:
	var out := Progression.new()
	var r := DataReader.new()
	var parsed: Variant = null
	if FileAccess.file_exists(path):
		parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		out.errors.append("%s: not a JSON object" % path)
		return out
	var doc: Dictionary = parsed
	out.start = r.text(doc, "start", path)
	for st in r.dicts(doc, "stations", path, true):
		var id := r.text(st, "id", "station")
		var pt := DataReader.pair(st.get("pt"))
		if not pt.is_finite():
			r.fail("station %s" % id, "pt must be [x, y]")
		out.stations.append(
			{"id": id, "name": r.text(st, "name", id), "pt": pt, "line": r.text(st, "line", id)}
		)
	for ro in r.dicts(doc, "routes", path, true):
		var line := r.text(ro, "line", "route")
		out.routes.append({"line": line, "stops": _strings(ro, "stops", line, r)})
	for b in r.dicts(doc, "barris", path, true):
		var at := r.text(b, "station", "barri")
		out.barris[at] = {"walks": _strings(b, "walks", at, r), "core": _strings(b, "core", at, r)}
	out.errors.append_array(r.errors)
	return out


static func _strings(d: Dictionary, key: String, ctx: String, r: DataReader) -> Array[String]:
	var out: Array[String] = []
	var v: Variant = d.get(key)
	if typeof(v) != TYPE_ARRAY:
		r.fail(ctx, "%s must be a list of strings" % key)
		return out
	var items: Array = v
	for item: Variant in items:
		if typeof(item) == TYPE_STRING:
			out.append(str(item))
		else:
			r.fail(ctx, "%s holds something that is not a string" % key)
	return out


func station_name(id: String) -> String:
	for st in stations:
		if st["id"] == id:
			return st["name"]
	return id


func has_barri(station: String) -> bool:
	return barris.has(station)


func walks_at(station: String) -> Array[String]:
	if not barris.has(station):
		return [] as Array[String]
	var walks: Array[String] = barris[station]["walks"]
	return walks


## The station whose barri holds `mission_path`, or "".
func station_of(mission_path: String) -> String:
	for at: String in barris:
		var walks: Array[String] = barris[at]["walks"]
		if walks.has(mission_path):
			return at
	return ""


## Barris whose every core walk is in `finished`, in map order.
func stamped(finished: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for st in stations:
		var id: String = st["id"]
		if not barris.has(id):
			continue
		var core: Array[String] = barris[id]["core"]
		var all_done := not core.is_empty()
		for walk in core:
			if not finished.has(walk):
				all_done = false
		if all_done:
			out.append(id)
	return out


## Every barri stamped: the line's end, and the finale.
func all_stamped(finished: Array[String]) -> bool:
	var with_core := 0
	for id: String in barris:
		var core: Array[String] = barris[id]["core"]
		with_core += 0 if core.is_empty() else 1
	return with_core > 0 and stamped(finished).size() == with_core


## Open stations, in map order: the start, and the nearest barri each way
## along every line through a stamped barri. `unlock_all` opens every barri.
func open(finished: Array[String], unlock_all := false) -> Array[String]:
	var reach: Dictionary[String, bool] = {start: true}
	for id in stamped(finished):
		reach[id] = true
		for n in neighbors(id):
			reach[n] = true
	var out: Array[String] = []
	for st in stations:
		var id: String = st["id"]
		if barris.has(id) and (unlock_all or reach.has(id)):
			out.append(id)
	return out


## The nearest station with a barri in each direction along every line
## through `station`; stations with no barri are passed through.
func neighbors(station: String) -> Array[String]:
	var out: Array[String] = []
	for ro in routes:
		var stops: Array[String] = ro["stops"]
		var at := stops.find(station)
		if at < 0:
			continue
		for step: int in [-1, 1]:
			var i := at + step
			while i >= 0 and i < stops.size():
				if barris.has(stops[i]):
					if not out.has(stops[i]):
						out.append(stops[i])
					break
				i += step
	return out


## What finishing `mission_path` stamps and opens, given the walks finished
## before it: {stamp: station or "", opened: Array[String]}.
func gained(finished_before: Array[String], mission_path: String) -> Dictionary:
	var after: Array[String] = finished_before.duplicate()
	if not after.has(mission_path):
		after.append(mission_path)
	var stamp := ""
	var was := stamped(finished_before)
	for id in stamped(after):
		if not was.has(id):
			stamp = id
	var opened: Array[String] = []
	var open_before := open(finished_before)
	for id in open(after):
		if not open_before.has(id):
			opened.append(id)
	return {"stamp": stamp, "opened": opened}
