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
		"title": "El Barri",
		"sub": "Petanca boule in Virreina -> Diamant",
		"path": "res://data/missions/el_barri.json",
	},
	{
		"key": "3",
		"title": "La Volta de Gràcia",
		"sub": "Full five-plaza loop with traffic & crowd",
		"path": "res://data/missions/volta_de_gracia.json",
	},
	{
		"key": "4",
		"title": "Festa de Gràcia",
		"sub": "El Gegant & overhead garlands in Vila",
		"path": "res://data/missions/festa_de_gracia.json",
	},
	{
		"key": "5",
		"title": "Passeig de la Barceloneta",
		"sub": "Metro L4: beach promenade, sand & xiringuito",
		"path": "res://data/missions/barceloneta_walk.json",
	},
	{
		"key": "6",
		"title": "Laberint del Gòtic",
		"sub": "Metro L3: Plaça Reial courtyard & medieval alleys",
		"path": "res://data/missions/gotic_walk.json",
	},
	{
		"key": "7",
		"title": "La Superilla de l'Eixample",
		"sub": "Metro L3/FGC: chamfered xamfrà & Consell de Cent",
		"path": "res://data/missions/eixample_walk.json",
	},
	{
		"key": "8",
		"title": "Volta a la Sagrada Família",
		"sub": "Metro L5: central monument, twin ponds & crowds",
		"path": "res://data/missions/sagrada_walk.json",
	},
	{
		"key": "9",
		"title": "Terrasses del Park Güell",
		"sub": "Metro L3: Plaça de la Natura mosaic terrace & palms",
		"path": "res://data/missions/park_guell_walk.json",
	},
	{
		"key": "0",
		"title": "Jardins de Montjuïc",
		"sub": "Metro L3: Castle ridge, Font Màgica & botanical gardens",
		"path": "res://data/missions/montjuic_walk.json",
	},
	{
		"key": "",
		"title": "La Volta del Tibidabo",
		"sub": "FGC: the mountaintop funfair, the funicular, the whole city",
		"path": "res://data/missions/tibidabo_walk.json",
	},
	{
		"key": "",
		"title": "De la Vila al Pont",
		"sub": "Metro L2: Carrer del Mar, the beach, the pier, firecrackers",
		"path": "res://data/missions/badalona_walk.json",
	},
	{
		"key": "",
		"title": "Costa Amunt",
		"sub": "Metro L1: the river, the Fondo market, dominoes, stairs",
		"path": "res://data/missions/santa_coloma_walk.json",
	},
	{
		"key": "",
		"title": "Sota les Xemeneies",
		"sub": "Rodagossos R1: the power station, its murals, the beach",
		"path": "res://data/missions/sant_adria_walk.json",
	},
	{
		"key": "",
		"title": "Fins a l'Església",
		"sub": "Rodagossos R2: palms, the big wave, the church on its rock",
		"path": "res://data/missions/sitges_walk.json",
	},
	{
		"key": "",
		"title": "De la Rambla a l'Arena",
		"sub": "Rodagossos R16: the Balcó, the castell, the cathedral, the arena",
		"path": "res://data/missions/tarragona_walk.json",
	},
	{
		"key": "",
		"title": "El Camí del Pantà",
		"sub": "FGC: Collserola's woods, the boars, the reservoir",
		"path": "res://data/missions/collserola_walk.json",
	},
	{
		"key": "",
		"title": "Dels Àngels a Sant Pau",
		"sub": "Metro L3: skaters, orange trees, palms, a very big cat",
		"path": "res://data/missions/raval_walk.json",
	},
	{
		"key": "",
		"title": "Dels Encants a la Platja",
		"sub": "Metro L4: the flea market, the Rambla, the sea",
		"path": "res://data/missions/poblenou_walk.json",
	},
	{
		"key": "",
		"title": "La Tornada pel Gòtic",
		"sub": "The Gòtic backwards: Ferran, La Rambla, Plaça Reial",
		"path": "res://data/missions/gotic_back.json",
	},
	{
		"key": "",
		"title": "Xamfrans de l'Eixample",
		"sub": "The Eixample backwards: chamfer to chamfer",
		"path": "res://data/missions/eixample_back.json",
	},
	{
		"key": "",
		"title": "Matinada a la Sagrada Família",
		"sub": "Round the basilica the other way, before the tour groups",
		"path": "res://data/missions/sagrada_back.json",
	},
	{
		"key": "",
		"title": "Baixada del Park Güell",
		"sub": "Down past the gate pavilions and home",
		"path": "res://data/missions/park_guell_back.json",
	},
	{
		"key": "",
		"title": "Baixada de Montjuïc",
		"sub": "Down the gardens by the Font Màgica",
		"path": "res://data/missions/montjuic_back.json",
	},
	{
		"key": "",
		"title": "Vespre a la Barceloneta",
		"sub": "The promenade at dusk, the beach side first",
		"path": "res://data/missions/barceloneta_back.json",
	},
	{
		"key": "",
		"title": "Baixada del Tibidabo",
		"sub": "The mountain backwards: track, terrace, gate, mirador",
		"path": "res://data/missions/tibidabo_back.json",
	},
	{
		"key": "",
		"title": "Del Pont a la Vila",
		"sub": "Badalona backwards: pier, promenade, Rambla, square",
		"path": "res://data/missions/badalona_back.json",
	},
	{
		"key": "",
		"title": "Costa Avall",
		"sub": "Santa Coloma downhill: lookout, square, market, river",
		"path": "res://data/missions/santa_coloma_back.json",
	},
	{
		"key": "",
		"title": "Del Mar a l'Avinguda",
		"sub": "Sant Adrià from the sea: the boards, the muralist, the avenue",
		"path": "res://data/missions/sant_adria_back.json",
	},
	{
		"key": "",
		"title": "De Baixada al Mar",
		"sub": "Sitges from the little beach: over the rock and down to the sea",
		"path": "res://data/missions/sitges_back.json",
	},
	{
		"key": "",
		"title": "Toca Ferro",
		"sub": "Tarragona from the arena: up to the cathedral and home for luck",
		"path": "res://data/missions/tarragona_back.json",
	},
	{
		"key": "",
		"title": "Baixada del Pantà",
		"sub": "Collserola backwards: the farm, the dam, the woods",
		"path": "res://data/missions/collserola_back.json",
	},
	{
		"key": "",
		"title": "Amunt pel Raval",
		"sub": "The Raval uphill: the old church, the palms, the skaters",
		"path": "res://data/missions/raval_back.json",
	},
	{
		"key": "",
		"title": "Rambla Amunt",
		"sub": "Poblenou uphill: the sand, the planes, the market",
		"path": "res://data/missions/poblenou_back.json",
	},
	{
		"key": "",
		"title": "Carrers Amagats del Gòtic",
		"sub": "The east alley, Ferran's far end and Vidre",
		"path": "res://data/missions/gotic_far.json",
	},
	{
		"key": "",
		"title": "El Passeig de Gràcia",
		"sub": "Aragó to the famous houses, back and up Granados",
		"path": "res://data/missions/eixample_far.json",
	},
	{
		"key": "",
		"title": "Carrer de Mallorca",
		"sub": "The length of Mallorca, back between the ponds",
		"path": "res://data/missions/sagrada_far.json",
	},
	{
		"key": "",
		"title": "Volta pels Viaductes",
		"sub": "Dragon stairs, the garden's edge, the gate pavilions",
		"path": "res://data/missions/park_guell_far.json",
	},
	{
		"key": "",
		"title": "Mirador i Canons",
		"sub": "The mirador, the outer gardens, the castle side",
		"path": "res://data/missions/montjuic_far.json",
	},
	{
		"key": "",
		"title": "De Punta a Punta",
		"sub": "The plaza street end to end, then the whole beach",
		"path": "res://data/missions/barceloneta_far.json",
	},
	{
		"key": "",
		"title": "La Carretera de Dalt",
		"sub": "The pine garden, the cyclists' road, the far side",
		"path": "res://data/missions/tibidabo_far.json",
	},
	{
		"key": "",
		"title": "Per Sota la Via",
		"sub": "The lanes, the far underpass, the sand",
		"path": "res://data/missions/badalona_far.json",
	},
	{
		"key": "",
		"title": "Escales de Veïns",
		"sub": "The side stairs, up one and down the other",
		"path": "res://data/missions/santa_coloma_far.json",
	},
	{
		"key": "",
		"title": "On Acaba el Besòs",
		"sub": "The avenue, the sand and back up the river",
		"path": "res://data/missions/sant_adria_far.json",
	},
	{
		"key": "",
		"title": "El Carrer Blanc",
		"sub": "The white lane, the sand and up to the cannons",
		"path": "res://data/missions/sitges_far.json",
	},
	{
		"key": "",
		"title": "La Porta dels Gladiadors",
		"sub": "The beach under the cliff, the arena's west gate, the rim",
		"path": "res://data/missions/tarragona_far.json",
	},
	{
		"key": "",
		"title": "La Volta Llarga",
		"sub": "The clearing, the east steps, right round the water",
		"path": "res://data/missions/collserola_far.json",
	},
	{
		"key": "",
		"title": "Pels Carrers Llargs",
		"sub": "The long streets, the barber, the spice stall",
		"path": "res://data/missions/raval_far.json",
	},
	{
		"key": "",
		"title": "Les Xemeneies",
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
		"sub": "The giant of the Festa, out of the parade",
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
		"title": "La Neteja",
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
				sub_text = "Not awake yet: stamp its barri first"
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
