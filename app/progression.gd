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
## station id -> the Llista core item ids its stamp also needs (decision
## 36); a barri with `"llista_core": false` (Gràcia, the tutorial) needs
## none and is missing here.
var items: Dictionary[String, Array] = {}
## station id -> the mission of the boss that wakes there once its barri is
## stamped (docs/specs/bosses.md); it stamps and opens nothing.
var bosses: Dictionary[String, String] = {}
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
		if r.flag(b, "llista_core", at, true):
			out.items[at] = []
		if b.has("boss"):
			out.bosses[at] = r.text(b, "boss", at)
	var lists := LlistaFiles.by_station()
	for at: String in out.items:
		if not lists.has(at) and Demo.on():
			continue  # its list stayed out of the build
		if not lists.has(at):
			r.fail(at, "needs its Llista's core items but has no list")
			continue
		var core: Array[String] = lists[at]["core"]
		out.items[at] = core
	out.errors.append_array(r.errors)
	return out


static func _strings(d: Dictionary, key: String, ctx: String, r: DataReader) -> Array[String]:
	var out: Array[String] = []
	var v: Variant = d.get(key)
	if typeof(v) != TYPE_ARRAY:
		r.fail(ctx, "%s must be a list of strings" % key)
		return out
	var listed: Array = v
	for item: Variant in listed:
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


## The bosses awake, by station, given the barris stamped.
func awake(stamps: Array[String], unlock_all := false) -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	for at: String in bosses:
		if unlock_all or stamps.has(at):
			out[at] = bosses[at]
	return out


func is_boss(mission_path: String) -> bool:
	return bosses.values().has(mission_path)


## The station whose barri holds `mission_path`, a boss included, or "".
func station_of(mission_path: String) -> String:
	for at: String in barris:
		var walks: Array[String] = barris[at]["walks"]
		if walks.has(mission_path) or bosses.get(at, "") == mission_path:
			return at
	return ""


## Barris whose every core walk is in `finished` and every Llista core item
## in `met` (list id, the station's, -> item ids met), in map order.
func stamped(
	finished: Array[String], met: Dictionary[String, PackedStringArray] = {}
) -> Array[String]:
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
		var ticked: PackedStringArray = met.get(id, PackedStringArray())
		var need: Array = items.get(id, [])
		for item: String in need:
			if not ticked.has(item):
				all_done = false
		if all_done:
			out.append(id)
	return out


## Every barri's Llista core met, for tools and tests that walk the whole
## network.
func all_items_met() -> Dictionary[String, PackedStringArray]:
	var out: Dictionary[String, PackedStringArray] = {}
	for at: String in items:
		out[at] = PackedStringArray(items[at])
	return out


## Every barri stamped: the line's end, and the finale.
func all_stamped(finished: Array[String], met: Dictionary[String, PackedStringArray] = {}) -> bool:
	var with_core := 0
	for id: String in barris:
		var core: Array[String] = barris[id]["core"]
		with_core += 0 if core.is_empty() else 1
	return with_core > 0 and stamped(finished, met).size() == with_core


## Open stations, in map order: the start, and the nearest barri each way
## along every line through a stamped barri. `unlock_all` opens every barri.
func open(
	finished: Array[String], unlock_all := false, met: Dictionary[String, PackedStringArray] = {}
) -> Array[String]:
	return open_from(stamped(finished, met), unlock_all)


## Open stations given the barris stamped.
func open_from(stamps: Array[String], unlock_all := false) -> Array[String]:
	var reach: Dictionary[String, bool] = {start: true}
	for id in stamps:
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
## and the Llista items met before it and the items met after:
## {stamp: station or "", opened: Array[String]}. A walk can stamp another
## barri than its own only by the items it met there, which it cannot.
func gained(
	finished_before: Array[String],
	mission_path: String,
	met_before: Dictionary[String, PackedStringArray] = {},
	met_after: Dictionary[String, PackedStringArray] = {}
) -> Dictionary:
	var after: Array[String] = finished_before.duplicate()
	if not after.has(mission_path):
		after.append(mission_path)
	var stamp := ""
	var was := stamped(finished_before, met_before)
	for id in stamped(after, met_after):
		if not was.has(id):
			stamp = id
	var opened: Array[String] = []
	var open_before := open(finished_before, false, met_before)
	for id in open(after, false, met_after):
		if not open_before.has(id):
			opened.append(id)
	return {"stamp": stamp, "opened": opened}
