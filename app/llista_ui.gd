class_name LlistaUi
extends RefCounted
## The Llista in a session (docs/specs/llista.md): starts the barri's list
## in the world, keeps each item met in the save the moment it is met,
## says so on screen, and gives the metro map each barri's list.

## The Llista file a session started, kept on the session.
const META := &"llista_path"


## Starts the Llista of the barri whose list is met on `layout_path`, if
## any. It never moves the world, so drives and replays play the same.
static func start(sess: Session, layout_path: String) -> void:
	var path := _path_for_layout(layout_path)
	if path == "":
		return
	sess.set_meta(META, path)
	var r := DataReader.new()
	var m := LlistaFiles.load_llista(path, sess.layout, r)
	for e in r.errors:
		printerr("llista: ", e)
	if m != null and r.errors.is_empty():
		sess.world.start_llista(m)


## Items met for the first time this step, saved at once, shown, and put
## on the map; live play only (a save), never behind the title, where the
## human walks the layout on their own.
static func check(sess: Session) -> void:
	var l := sess.world.llista
	if l == null or sess.progress == null or sess.title_screen != null:
		return
	var entry := LlistaFiles.entry(str(sess.get_meta(META, "")))
	if entry.is_empty():
		return
	var station: String = entry["station"]
	var items: Array = entry["items"]
	for g in mini(l.done.size(), items.size()):
		if l.done[g] == 0:
			continue
		var item: Dictionary = items[g]
		if sess.progress.record_llista(station, str(item["id"])):
			sess.progress.save_to(sess.save_path)
			var hidden: bool = item["hidden"]
			_toast(sess).met_item(str(item["label"]), hidden)
			if sess.transit_map != null:
				sess.transit_map.set_llista(map_lines(SessionUi.network(), sess.progress))


## The labels met in this walk, for the results card.
static func met_this_walk(sess: Session) -> Array[String]:
	var toast := sess.get_node_or_null(LlistaToast.NODE) as LlistaToast
	return toast.met if toast != null else ([] as Array[String])


## Per station with a Llista: its items as {label, met, hidden}.
static func map_lines(net: Progression, progress: SaveProgress) -> Dictionary[String, Array]:
	var out: Dictionary[String, Array] = {}
	for at: String in net.barris:
		var path := net.llista_at(at)
		if path == "":
			continue
		var entry := LlistaFiles.entry(path)
		if entry.is_empty():
			continue
		var met := progress.llista_met(at)
		var lines: Array = []
		for v: Variant in entry["items"]:
			var item: Dictionary = v
			(
				lines
				. append(
					{
						"label": item["label"],
						"met": met.has(str(item["id"])),
						"hidden": item["hidden"],
					}
				)
			)
		out[at] = lines
	return out


static func _toast(sess: Session) -> LlistaToast:
	var toast := sess.get_node_or_null(LlistaToast.NODE) as LlistaToast
	if toast == null:
		toast = LlistaToast.new()
		toast.name = LlistaToast.NODE
		sess.add_child(toast)
	return toast


static func _path_for_layout(layout_path: String) -> String:
	var net := SessionUi.network()
	for at: String in net.barris:
		var path := net.llista_at(at)
		if path != "" and str(LlistaFiles.entry(path).get("layout", "")) == layout_path:
			return path
	return ""
