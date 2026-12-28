class_name MissionMenu
extends CanvasLayer
## Minimal Gràcia walk switcher (backlog 34): pick any of the slice's
## missions or Free Walk (no goals, full five-plaza loop). Pure ui/ layer: emits
## selected(mission_path) with "" for Free Walk, never imports app/.

signal selected(mission_path: String)

const WALKS: Array[Dictionary] = [
	{
		"key": "1",
		"title": "The First Walk",
		"sub": "Seven lessons across Vila and Sol",
		"path": "res://data/missions/first_walk.json",
	},
	{
		"key": "2",
		"title": "Around the Neighborhood",
		"sub": "A petanque ball in Virreina -> Diamant",
		"path": "res://data/missions/el_barri.json",
	},
	{
		"key": "3",
		"title": "The Gràcia Loop",
		"sub": "Full five-plaza loop with traffic & crowd",
		"path": "res://data/missions/volta_de_gracia.json",
	},
	{
		"key": "4",
		"title": "The Gràcia Street Party",
		"sub": "A dancing giant & garlands overhead in Vila",
		"path": "res://data/missions/festa_de_gracia.json",
	},
	{
		"key": "5",
		"title": "A Day at the Beach",
		"sub": "Metro L4: beach promenade, sand & beach bar",
		"path": "res://data/missions/barceloneta_walk.json",
	},
	{
		"key": "6",
		"title": "The Gothic Maze",
		"sub": "Metro L3: Plaça Reial courtyard & medieval alleys",
		"path": "res://data/missions/gotic_walk.json",
	},
	{
		"key": "7",
		"title": "The Superblock",
		"sub": "Metro L3/FGC: cut-off corners and a street with no cars",
		"path": "res://data/missions/eixample_walk.json",
	},
	{
		"key": "8",
		"title": "Round the Sagrada Família",
		"sub": "Metro L5: central monument, twin ponds & crowds",
		"path": "res://data/missions/sagrada_walk.json",
	},
	{
		"key": "9",
		"title": "The Mosaic Terrace",
		"sub": "Metro L3: Plaça de la Natura mosaic terrace & palms",
		"path": "res://data/missions/park_guell_walk.json",
	},
	{
		"key": "0",
		"title": "The Gardens of Montjuïc",
		"sub": "Metro L3: Castle ridge, Magic Fountain & botanical gardens",
		"path": "res://data/missions/montjuic_walk.json",
	},
	{
		"key": "",
		"title": "The Funfair on the Mountain",
		"sub": "FGC: the mountaintop funfair, the funicular, the whole city",
		"path": "res://data/missions/tibidabo_walk.json",
	},
	{
		"key": "",
		"title": "Down to the Pier",
		"sub": "Metro L2: Carrer del Mar, the beach, the pier, firecrackers",
		"path": "res://data/missions/badalona_walk.json",
	},
	{
		"key": "",
		"title": "Uphill All the Way",
		"sub": "Metro L1: the river, the Fondo market, dominoes, stairs",
		"path": "res://data/missions/santa_coloma_walk.json",
	},
	{
		"key": "",
		"title": "Under the Three Chimneys",
		"sub": "Train R1: the power station, its murals, the beach",
		"path": "res://data/missions/sant_adria_walk.json",
	},
	{
		"key": "",
		"title": "The Church on the Rock",
		"sub": "Train R2: palms, the big wave, the church on its rock",
		"path": "res://data/missions/sitges_walk.json",
	},
	{
		"key": "",
		"title": "The Way to the Arena",
		"sub": "Train R16: the balcony over the sea, the human tower, the cathedral, the arena",
		"path": "res://data/missions/tarragona_walk.json",
	},
	{
		"key": "",
		"title": "The Way to the Reservoir",
		"sub": "FGC: Collserola's woods, the boars, the reservoir",
		"path": "res://data/missions/collserola_walk.json",
	},
	{
		"key": "",
		"title": "Skaters and Orange Trees",
		"sub": "Metro L3: skaters, orange trees, palms, a very big cat",
		"path": "res://data/missions/raval_walk.json",
	},
	{
		"key": "",
		"title": "From the Flea Market to the Beach",
		"sub": "Metro L4: the flea market, the Rambla, the sea",
		"path": "res://data/missions/poblenou_walk.json",
	},
	{
		"key": "",
		"title": "Back through the Old Town",
		"sub": "The Gòtic backwards: Ferran, La Rambla, Plaça Reial",
		"path": "res://data/missions/gotic_back.json",
	},
	{
		"key": "",
		"title": "Corner to Corner",
		"sub": "The Eixample backwards: corner to corner",
		"path": "res://data/missions/eixample_back.json",
	},
	{
		"key": "",
		"title": "Before the Tour Groups",
		"sub": "Round the basilica the other way, before the tour groups",
		"path": "res://data/missions/sagrada_back.json",
	},
	{
		"key": "",
		"title": "Down through the Park",
		"sub": "Down past the gate pavilions and home",
		"path": "res://data/missions/park_guell_back.json",
	},
	{
		"key": "",
		"title": "Downhill from the Castle",
		"sub": "Down the gardens by the Magic Fountain",
		"path": "res://data/missions/montjuic_back.json",
	},
	{
		"key": "",
		"title": "The Beach at Sunset",
		"sub": "The promenade at dusk, the beach side first",
		"path": "res://data/missions/barceloneta_back.json",
	},
	{
		"key": "",
		"title": "Down the Mountain",
		"sub": "The mountain backwards: track, terrace, gate, lookout",
		"path": "res://data/missions/tibidabo_back.json",
	},
	{
		"key": "",
		"title": "Back from the Pier",
		"sub": "Badalona backwards: pier, promenade, Rambla, square",
		"path": "res://data/missions/badalona_back.json",
	},
	{
		"key": "",
		"title": "Downhill All the Way",
		"sub": "Santa Coloma downhill: lookout, square, market, river",
		"path": "res://data/missions/santa_coloma_back.json",
	},
	{
		"key": "",
		"title": "Up from the Sea",
		"sub": "Sant Adrià from the sea: the boards, the muralist, the avenue",
		"path": "res://data/missions/sant_adria_back.json",
	},
	{
		"key": "",
		"title": "Down to the Sea",
		"sub": "Sitges from the little beach: over the rock and down to the sea",
		"path": "res://data/missions/sitges_back.json",
	},
	{
		"key": "",
		"title": "Touch Iron for Luck",
		"sub": "Tarragona from the arena: up to the cathedral and home for luck",
		"path": "res://data/missions/tarragona_back.json",
	},
	{
		"key": "",
		"title": "Back from the Reservoir",
		"sub": "Collserola backwards: the farm, the dam, the woods",
		"path": "res://data/missions/collserola_back.json",
	},
	{
		"key": "",
		"title": "Up through the Raval",
		"sub": "The Raval uphill: the old church, the palms, the skaters",
		"path": "res://data/missions/raval_back.json",
	},
	{
		"key": "",
		"title": "Up the Rambla",
		"sub": "Poblenou uphill: the sand, the planes, the market",
		"path": "res://data/missions/poblenou_back.json",
	},
	{
		"key": "",
		"title": "Hidden Alleys",
		"sub": "The east alley, Ferran's far end and Vidre",
		"path": "res://data/missions/gotic_far.json",
	},
	{
		"key": "",
		"title": "The Famous Houses",
		"sub": "Aragó to the famous houses, back and up Granados",
		"path": "res://data/missions/eixample_far.json",
	},
	{
		"key": "",
		"title": "Between the Ponds",
		"sub": "The length of Mallorca, back between the ponds",
		"path": "res://data/missions/sagrada_far.json",
	},
	{
		"key": "",
		"title": "Over the Viaducts",
		"sub": "Dragon stairs, the garden's edge, the gate pavilions",
		"path": "res://data/missions/park_guell_far.json",
	},
	{
		"key": "",
		"title": "Lookouts and Cannons",
		"sub": "The lookout, the outer gardens, the castle side",
		"path": "res://data/missions/montjuic_far.json",
	},
	{
		"key": "",
		"title": "From End to End",
		"sub": "The plaza street end to end, then the whole beach",
		"path": "res://data/missions/barceloneta_far.json",
	},
	{
		"key": "",
		"title": "The Mountain Road",
		"sub": "The pine garden, the cyclists' road, the far side",
		"path": "res://data/missions/tibidabo_far.json",
	},
	{
		"key": "",
		"title": "Under the Railway",
		"sub": "The lanes, the far underpass, the sand",
		"path": "res://data/missions/badalona_far.json",
	},
	{
		"key": "",
		"title": "The Neighbors' Stairs",
		"sub": "The side stairs, up one and down the other",
		"path": "res://data/missions/santa_coloma_far.json",
	},
	{
		"key": "",
		"title": "Where the River Ends",
		"sub": "The avenue, the sand and back up the river",
		"path": "res://data/missions/sant_adria_far.json",
	},
	{
		"key": "",
		"title": "The White Lane",
		"sub": "The white lane, the sand and up to the cannons",
		"path": "res://data/missions/sitges_far.json",
	},
	{
		"key": "",
		"title": "The Gladiators' Gate",
		"sub": "The beach under the cliff, the arena's west gate, the rim",
		"path": "res://data/missions/tarragona_far.json",
	},
	{
		"key": "",
		"title": "The Long Way Round",
		"sub": "The clearing, the east steps, right round the water",
		"path": "res://data/missions/collserola_far.json",
	},
	{
		"key": "",
		"title": "The Long Streets",
		"sub": "The long streets, the barber, the spice stall",
		"path": "res://data/missions/raval_far.json",
	},
	{
		"key": "",
		"title": "The Old Mill Chimney",
		"sub": "The long streets, the mill, the chimney",
		"path": "res://data/missions/poblenou_far.json",
	},
	{
		"key": "",
		"title": "La Gavina",
		"sub": "The gull of Barceloneta. She has had the sandwich",
		"path": "res://data/bosses/la_gavina.json",
		"boss": true,
	},
	{
		"key": "",
		"title": "El Gegant",
		"sub": "The giant of the street party, out of the parade",
		"path": "res://data/bosses/el_gegant.json",
		"boss": true,
	},
	{
		"key": "",
		"title": "El Gat",
		"sub": "The bronze cat of the Raval, off his plinth",
		"path": "res://data/bosses/el_gat.json",
		"boss": true,
	},
	{
		"key": "",
		"title": "El Drac",
		"sub": "The mosaic salamander of Park Güell, off its stairs",
		"path": "res://data/bosses/el_drac.json",
		"boss": true,
	},
	{
		"key": "",
		"title": "The Street Sweeper",
		"sub": "Six in the morning. The street sweeper is not stopping",
		"path": "res://data/chases/la_neteja.json",
		"boss": true,
	},
	{
		"key": "F",
		"title": "Free Walk (Gràcia)",
		"sub": "Roam all five plazas with no goals",
		"path": "",
	},
]

## The rows' window, about eight rows tall.
const ROWS_TALL := 448.0

var _panel: PanelContainer
var _head: Label
var _buttons: Array[Button] = []
var _stars: Dictionary[String, int] = {}
## Walks in barris not yet open on the metro map (docs/specs/loop.md).
var _locked: Array[String] = []


func _init() -> void:
	visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_refresh_labels()


func _ready() -> void:
	layer = 20
	visible = false
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiFit.wrap(self, root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(UiTheme.NAVY_DEEP, 0.45)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(640, 0)
	center.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	_panel.add_child(box)
	var kick := Label.new()
	kick.text = "CHOOSE A WALK"
	kick.theme_type_variation = "Kicker"
	box.add_child(kick)
	var title := Label.new()
	title.text = "Barcelona walks"
	title.theme_type_variation = "Heading"
	box.add_child(title)
	_head = Label.new()
	_head.theme_type_variation = "Muted"
	box.add_child(_head)
	box.add_child(HSeparator.new())
	# twenty-five rows do not fit a 720p screen: they scroll, following focus
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, ROWS_TALL)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	box.add_child(scroll)
	# room for the scroll bar, so it never covers a row's stars
	var gutter := MarginContainer.new()
	gutter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gutter.add_theme_constant_override("margin_right", 18)
	gutter.add_theme_constant_override("margin_left", 4)
	gutter.add_theme_constant_override("margin_top", 4)
	gutter.add_theme_constant_override("margin_bottom", 4)
	scroll.add_child(gutter)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 2)
	gutter.add_child(rows)
	for w in walks():
		var btn := _row(str(w["key"]))
		var target: String = w["path"]
		btn.pressed.connect(func() -> void: _pick(target))
		rows.add_child(btn)
		_buttons.append(btn)
	UiMotion.lean_buttons(root)
	visibility_changed.connect(
		func() -> void:
			if visible:
				UiMotion.enter(_panel)
				for btn in _buttons:
					if not btn.disabled:
						btn.grab_focus()
						break
	)
	_refresh_labels()


## A walk's row: its key, its title over its line, its stars at the right.
## The row's parts are named so _refresh_labels can fill them.
static func _row(key: String) -> Button:
	var btn := Button.new()
	btn.theme_type_variation = "MenuRow"
	btn.custom_minimum_size = Vector2(0, 54)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 14
	row.offset_right = -14
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(row)
	var chip := PanelContainer.new()
	chip.theme_type_variation = "Card"
	chip.custom_minimum_size = Vector2(34, 30)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# a walk past 0 has no key: the chip keeps its room so titles line up
	chip.modulate.a = 1.0 if key != "" else 0.0
	row.add_child(chip)
	var k := Label.new()
	k.text = key
	k.theme_type_variation = "Accent"
	k.add_theme_font_size_override("font_size", 15)
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chip.add_child(k)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	var t := Label.new()
	t.name = "Title"
	t.theme_type_variation = "Subhead"
	t.add_theme_font_size_override("font_size", 18)
	col.add_child(t)
	var sub := Label.new()
	sub.name = "Sub"
	sub.theme_type_variation = "Muted"
	sub.add_theme_font_size_override("font_size", 13)
	col.add_child(sub)
	var stars := UiShapes.StarRow.new(8.0)
	stars.name = "Stars"
	stars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(stars)
	return btn


func set_progress(stars_by_walk: Dictionary[String, int]) -> void:
	_stars = stars_by_walk.duplicate()
	_refresh_labels()


func set_locked(paths: Array[String]) -> void:
	_locked = paths.duplicate()
	_refresh_labels()


func is_locked(mission_path: String) -> bool:
	return _locked.has(mission_path)


## The walks this build has: a demo leaves files out (docs/specs/demo.md).
static func walks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for w: Dictionary in WALKS:
		var path: String = w["path"]
		if path == "" or FileAccess.file_exists(path):
			out.append(w)
	return out


static func possible_stars() -> int:
	var total := 0
	for w in walks():
		var target: String = w["path"]
		if target != "":
			total += 3
	return total


static func star_badge(stars: int) -> String:
	var n := clampi(stars, 0, 3)
	return "[%s%s]" % ["*".repeat(n), "-".repeat(3 - n)]


func _refresh_labels() -> void:
	if _head == null:
		return
	var earned := 0
	var max_total := 0
	var here := walks()
	for i in here.size():
		var w := here[i]
		var target: String = w["path"]
		var got := 0
		if target != "":
			got = _stars.get(target, 0)
			earned += got
			max_total += 3
		if i >= _buttons.size():
			continue
		var btn := _buttons[i]
		var locked := _locked.has(target)
		var sub_text: String = w["sub"]
		if locked:
			sub_text = "Locked: open its line on the metro map"
			if w.has("boss"):
				sub_text = "Not awake yet: stamp its neighborhood first"
		var t := btn.find_child("Title", true, false) as Label
		var sub := btn.find_child("Sub", true, false) as Label
		var stars := btn.find_child("Stars", true, false) as UiShapes.StarRow
		if t != null:
			t.text = str(w["title"])
		if sub != null:
			sub.text = sub_text
		if stars != null:
			stars.visible = target != ""
			stars.set_lit(got, 3)
		btn.tooltip_text = (
			"%s%s" % [Words.t(str(w["title"])), "" if target == "" else "  " + star_badge(got)]
		)
		btn.disabled = locked
		btn.modulate.a = 0.45 if locked else 1.0
	_head.text = (
		Words.t("%d of %d stars  ·  number keys, F or click  ·  Esc to close") % [earned, max_total]
	)


func toggle() -> void:
	visible = not visible


## Handles 1-9, 0, F and Esc while the menu is visible. Returns true if consumed.
func handle_key(keycode: Key) -> bool:
	if not visible:
		return false
	if keycode == KEY_ESCAPE:
		visible = false
		return true
	if keycode == KEY_F:
		_pick("")
		return true
	var idx := 9 if keycode == KEY_0 else int(keycode) - int(KEY_1)
	var here := walks()
	if idx >= 0 and idx < here.size():
		var target: String = here[idx]["path"]
		_pick(target)
		return true
	return false


func _pick(mission_path: String) -> void:
	if _locked.has(mission_path):
		return
	visible = false
	selected.emit(mission_path)
