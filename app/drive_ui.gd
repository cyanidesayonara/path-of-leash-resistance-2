class_name DriveUi
extends RefCounted
## A drive's `ui` step: shows one screen of the menus over the world, so a
## capture sheet and CI's proof show the UI (drives otherwise mount none).
## `{"do": "ui", "screen": "title"}`; screens: title, map, walks, pause,
## results, settings, controls, credits, llista, dogs (with `dog`, the one looked at, and `met`,
## the ids known besides the first), off.
## `results` shows the walk's own card, or with
## `stars` (and `finished`, `done`, `cracks`, `stamp`, the station stamped, and
## `opened`, those it opened, with commas) a staged one. Follow
## `llista` shows the barri's list with the ids in `met` ticked ("*" for all). Follow
## it with a `wait` so the screen's motion settles before a shot. The save
## is an empty one in memory and is never written.

const SCREENS: Array[String] = [
	"title",
	"map",
	"walks",
	"pause",
	"results",
	"settings",
	"controls",
	"credits",
	"llista",
	"dogs",
	"human",
	"off"
]
## The smallest window the menus must fit (UiFit).
const SMALLEST := Vector2i(1280, 720)

static var _letters := RegEx.create_from_string("\\p{L}{3,}")
static var _marked := RegEx.create_from_string(
	"%s[^%s%s]*%s" % [Words.OPEN, Words.OPEN, Words.SHUT, Words.SHUT]
)


static func show(s: Session, st: Dictionary) -> String:
	var screen := str(st.get("screen", "off"))
	if not SCREENS.has(screen):
		return "unknown screen %s" % screen
	if s.pause_menu == null:
		if s.progress == null:
			s.progress = SaveProgress.new()
		s.save_path = ""
		if DisplayServer.get_name() == "headless":
			s.get_window().size = SMALLEST  # else 100 pixels, too few to measure in
		SessionUi.mount(s, true)
		SessionWay.mount(s)
	_close_all(s)
	match screen:
		"title":
			s.title_screen.open()
		"map":
			if st.has("save"):
				# a staged save, never written
				var staged: Dictionary = st["save"]
				s.progress = SaveProgress.from_dict(staged)
				SessionUi.refresh_map(s)
				s.transit_map.set_stars(s.progress.total_stars(), MissionMenu.possible_stars())
				s.transit_map.select_station(str(st.get("station", "gracia")))
			SessionUi.toggle_overlay(s, "map")
		"walks":
			SessionUi.toggle_overlay(s, "walks")
		"pause":
			s.pause_menu.open(true)
		"settings":
			s.settings_menu.open()
		"controls":
			s.settings_menu.open()
			s.settings_menu.controls_picked.emit()
		"credits":
			s.settings_menu.open()
			s.settings_menu.credits_picked.emit()
		"llista":
			return _llista(s, st)
		"dogs":
			SessionDogs.open(s, "")
			if st.has("met"):
				var staged := SaveProgress.from_dict({"version": 6, "dogs_met": st["met"]})
				s.dog_picker.set_dogs(SessionDogs.cast(staged))
				s.dog_picker.open(s.view.breed_names)
			s.dog_picker.look_at_dog(str(st.get("dog", s.view.breed_name)))
		"human":
			SessionHumans.open(s, "")
			var look := HumanLook.usual(0)
			var wears: Dictionary = st.get("look", {})
			look.merge(wears, true)
			s.human_picker.show_look(HumanLook.valid(look, 0))
			s.human_picker.row(str(st.get("row", "hair"))).grab_focus()
		"results":
			if s.world.mission != null and st.has("stars"):
				# a staged card: the walk's own title and goals, the step's result
				var m := s.world.mission
				var total := m.mission.core_goals()
				s.results_card.show_result(
					_flag(st, "finished", true),
					m.mission.title,
					_int(st, "stars", 0),
					mini(_int(st, "done", total), total),
					total,
					_int(st, "cracks", 0),
					m.mission.cracks
				)
				var stamp := str(st.get("stamp", ""))
				var opened: Array[String] = []
				opened.assign(str(st.get("opened", "")).split(",", false))
				s.results_card.show_stamp(
					"" if stamp == "" else SessionUi.stamp_line(stamp, opened)
				)
			elif s.world.mission != null:
				s.results_card.show_mission(s.world.mission)
				var scores := PackedInt32Array()
				for c in s.world.combos:
					scores.append(c.score)
				s.results_card.show_score(scores)
	return ""


static func _llista(s: Session, st: Dictionary) -> String:
	if s.llista_run == null:
		s.llista_run = SessionLlista.start(s, SessionUi.layout_path_of(s))
	if s.llista_run == null:
		return "no Llista on layout %s" % s.layout_id
	var met: Array[String] = []
	var met_v: Variant = st.get("met", [])
	if typeof(met_v) == TYPE_ARRAY:
		var arr: Array = met_v
		for v: Variant in arr:
			met.append(str(v))
	if met.has("*"):
		met = s.llista_run.llista.ids()
	s.llista_run.stage(s.world, met)
	s.llista_run.panel.open()
	return ""


static func _close_all(s: Session) -> void:
	if s.title_screen != null:
		s.title_screen.close()
	for which in SessionUi.open_overlays(s):
		SessionUi.toggle_overlay(s, which)
	if s.pause_menu.showing:
		s.pause_menu.close()
	if s.controls_menu != null:
		s.controls_menu.close()
		s.credits_screen.close()
	if s.settings_menu != null and s.settings_menu.showing:
		s.settings_menu.close()
	if s.dog_picker != null:
		s.dog_picker.close()
	if s.human_picker != null:
		s.human_picker.close()
	if s.results_card.shown:
		s.results_card.hide_card()
	if s.llista_run != null and s.llista_run.panel.showing:
		s.llista_run.panel.close()


static func _flag(st: Dictionary, key: String, fallback: bool) -> bool:
	var v: Variant = st.get(key, fallback)
	if typeof(v) == TYPE_BOOL:
		var b: bool = v
		return b
	return fallback


static func _int(st: Dictionary, key: String, fallback: int) -> int:
	var v: Variant = st.get(key, fallback)
	if typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT:
		var f: float = v
		return roundi(f)
	return fallback


## What the screen says, for checks: `fits` and `off`, and in the tests' own
## language (Words.TEST_LANG) `english`, every line shown that never came from
## the table of translations.
static func reading(s: Session) -> Dictionary:
	var out := fits(s)
	if TranslationServer.get_locale() == Words.TEST_LANG:
		out["english"] = english(s)
	return out


## Whether everything there is to read or press on the open menus is on the
## screen: {fits, off}, `off` naming what is not. A scrolled list may run on.
static func fits(s: Session) -> Dictionary:
	var off: Array[String] = []
	var screen := s.get_viewport().get_visible_rect().grow(1.0)
	for found in s.find_children("*", "UiFit", true, false):
		var fit: UiFit = found
		if fit.is_visible_in_tree():
			_look(fit, screen, off)
	return {"fits": off.is_empty(), "off": off}


static func _look(on: Control, screen: Rect2, off: Array[String]) -> void:
	for child in on.get_children():
		var c := child as Control
		if c == null or not c.is_visible_in_tree() or c is ScrollContainer:
			continue
		var text := ""
		if c is Button:
			text = (c as Button).text
		elif c is Label:
			text = (c as Label).text
		if text != "" and not screen.encloses(c.get_global_rect()):
			off.append(text)
		_look(c, screen, off)


## The lines on show that are still English, but for names.
static func english(s: Session) -> Array[String]:
	var names: Array[String] = ["Esc", "WASD", "Tab"]
	for lang: String in Words.LANGS.values():
		names.append(lang)
	for st in SessionUi.network().stations:
		var n := str(st["name"])
		names.append_array([n, n.to_upper()])
	# what the city says for itself is in Catalan in every language
	names.append_array(Kiosks.SIGNS)
	names.append("XIRINGUITO")
	names.append_array(s.layout.anchor_labels.values())
	# the longest first: a plaza can hold its barri's name
	names.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	var out: Array[String] = []
	for found in s.find_children("*", "Node", true, false):
		var text := ""
		if found is Label:
			text = (found as Label).text if (found as Label).is_visible_in_tree() else ""
		elif found is Button:
			text = (found as Button).text if (found as Button).is_visible_in_tree() else ""
		elif found is Label3D:
			text = (found as Label3D).text if (found as Label3D).is_visible_in_tree() else ""
		elif found is Speech:
			text = (found as Speech).text if (found as Speech).is_visible_in_tree() else ""
		var left := _unmarked(found.atr(text))
		for n in names:
			left = left.replace(n, "")
		if _letters.search(left) != null and not out.has(text):
			out.append(text)
	return out


## `text` without what stands in the table's marks, one inside another too.
static func _unmarked(text: String) -> String:
	var was := ""
	while was != text:
		was = text
		text = _marked.sub(text, "", true)
	return text
