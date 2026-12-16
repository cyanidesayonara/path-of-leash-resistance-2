class_name TitleScreen
extends CanvasLayer
## Live-diorama title screen for default launches (no --mission/--layout/--drive)
## and --title=1. Sits on the left side so Vila de Gracia stays visible behind it.
## Pure ui/: emits intents and never imports app/.

signal start_walk(mission_path: String, players: int)
signal open_walks
## Play or Continue: the metro map, where the loop goes on (docs/specs/loop.md).
signal open_map
signal quit_requested

const FIRST_WALK := "res://data/missions/first_walk.json"
const BYPASS_KEYS: Array[String] = [
	"mission",
	"layout",
	"drive",
	"replay",
	"shot",
	"card",
	"players",
	"view",
]
const NAVY := Color(0.08, 0.13, 0.24, 0.92)
const SAFFRON := Color("#ffb020")
const CREAM := Color("#fff1d6")
const MUTED := Color(0.84, 0.80, 0.72, 0.9)

var showing := false
var _buttons: Array[Button] = []
var _stars_label: Label
var _earned := 0
var _possible := 12
var _continue := false
var _play_btn: Button


func _init() -> void:
	visible = false


func _ready() -> void:
	layer = 25
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	margin.add_theme_constant_override("margin_left", 44)
	margin.add_theme_constant_override("margin_top", 48)
	margin.add_theme_constant_override("margin_bottom", 48)
	add_child(margin)
	var center := CenterContainer.new()
	margin.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(400, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = NAVY
	sb.border_color = SAFFRON
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	panel.add_child(root)
	root.add_child(_label("VILA DE GRACIA  --  BARCELONA", 13, SAFFRON))
	root.add_child(_label("PATH OF LEASH\nRESISTANCE 2", 28, CREAM))
	var sub := _label(
		"You are the dog. Your human is on their phone.\nThe leash is a real 3D rope.", 14, MUTED
	)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(sub)
	_stars_label = _label("", 13, SAFFRON)
	root.add_child(_stars_label)
	_refresh_stars()
	root.add_child(HSeparator.new())
	_add_btn(root, "Play", _on_play)
	_play_btn = _buttons[-1]
	_refresh_play()
	_add_btn(root, "Free Walk (Gracia)", func() -> void: _launch("", 1))
	_add_btn(root, "2-Player Couch Co-op", func() -> void: _launch("", 2))
	_add_btn(root, "Choose Walk", _on_choose)
	_add_btn(root, "Quit", func() -> void: quit_requested.emit())
	if visible and not _buttons.is_empty():
		_buttons[0].grab_focus()


func open() -> void:
	showing = true
	visible = true
	if not _buttons.is_empty():
		_buttons[0].grab_focus()


func close() -> void:
	showing = false
	visible = false


func set_stars(earned: int, possible := 12) -> void:
	_earned = earned
	_possible = possible
	_refresh_stars()


## Continue instead of Play once the save holds progress.
func set_continue(on: bool) -> void:
	_continue = on
	_refresh_play()


func play_label() -> String:
	return "Continue" if _continue else "Play"


func _refresh_play() -> void:
	if _play_btn != null:
		_play_btn.text = play_label()


func _on_play() -> void:
	close()
	open_map.emit()


## The buttons, top to bottom, for tools that play the title.
func buttons() -> Array[Button]:
	return _buttons


func _refresh_stars() -> void:
	if _stars_label != null:
		_stars_label.text = "T-PASSEIG: %d / %d STARS" % [_earned, _possible]


## True on a bare launch (double-clicking the game) or with --title=1.
static func should_show(opts: Dictionary[String, String], own_options: bool) -> bool:
	if opts.get("title", "") == "1":
		return true
	if own_options or opts.get("title", "") == "0":
		return false
	for k in BYPASS_KEYS:
		if opts.has(k):
			return false
	return true


func _launch(mission_path: String, players: int) -> void:
	close()
	start_walk.emit(mission_path, players)


func _on_choose() -> void:
	close()
	open_walks.emit()


static func _label(text: String, size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _add_btn(parent: VBoxContainer, text: String, cb: Callable) -> void:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 40)
	btn.pressed.connect(cb)
	parent.add_child(btn)
	_buttons.append(btn)
