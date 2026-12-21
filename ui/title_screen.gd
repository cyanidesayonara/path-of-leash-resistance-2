class_name TitleScreen
extends CanvasLayer
## Live-diorama title screen for default launches (no --mission/--layout/--drive)
## and --title=1: the logo, the rope flourish and the menu over a navy scrim
## on the left, so Vila de Gracia stays visible behind it.
## Pure ui/: emits intents and never imports app/.

signal start_walk(mission_path: String, players: int)
signal open_walks
## Play or Continue: the metro map, where the loop goes on (docs/specs/loop.md).
signal open_map
signal quit_requested
signal open_settings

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
## The left scrim's width, as a share of the screen.
const SCRIM_SHARE := 0.62

var showing := false
var _buttons: Array[Button] = []
var _stars_label: Label
var _star_row: UiShapes.StarRow
var _earned := 0
var _possible := 12
var _continue := false
var _play_btn: Button
var _root: Control
var _menu: VBoxContainer


func _init() -> void:
	visible = false


func _ready() -> void:
	layer = 25
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiFit.wrap(self, _root)
	_root.add_child(_scrim())
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	margin.add_theme_constant_override("margin_left", 88)
	margin.add_theme_constant_override("margin_top", 56)
	margin.add_theme_constant_override("margin_bottom", 56)
	_root.add_child(margin)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(470, 0)
	col.add_theme_constant_override("separation", 0)
	margin.add_child(col)
	col.add_child(_label("VILA DE GRÀCIA  ·  BARCELONA", "Kicker"))
	col.add_child(_gap(10))
	var logo := _label("Path of\nLeash\nResistance", "Title")
	logo.add_theme_font_size_override("font_size", 66)
	col.add_child(logo)
	var two_row := HBoxContainer.new()
	two_row.add_theme_constant_override("separation", 14)
	col.add_child(two_row)
	var rope := UiShapes.RopeFlourish.new()
	rope.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	two_row.add_child(rope)
	var two := _label("2", "Title")
	two.add_theme_font_size_override("font_size", 66)
	two.add_theme_color_override("font_color", UiTheme.SAFFRON)
	two_row.add_child(two)
	col.add_child(_gap(8))
	var sub := _label(
		"You are the dog. Your human is on their phone.\nThe leash is a real rope.", "Muted"
	)
	sub.add_theme_font_size_override("font_size", 18)
	col.add_child(sub)
	col.add_child(_gap(20))
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 4)
	_menu.custom_minimum_size = Vector2(360, 0)
	_menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(_menu)
	_add_btn(_menu, "Play", _on_play)
	_play_btn = _buttons[-1]
	_refresh_play()
	_add_btn(_menu, "Free walk in Gràcia", func() -> void: _launch("", 1))
	_add_btn(_menu, "Couch co-op, two dogs", func() -> void: _launch("", 2))
	_add_btn(_menu, "Choose a walk", _on_choose)
	_add_btn(_menu, "Settings", _on_settings)
	if not OS.has_feature("web"):  # a browser tab has no desktop to quit to
		_add_btn(_menu, "Quit", func() -> void: quit_requested.emit())
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	col.add_child(foot)
	var card := PanelContainer.new()
	card.theme_type_variation = "Card"
	foot.add_child(card)
	var card_row := HBoxContainer.new()
	card_row.add_theme_constant_override("separation", 8)
	card.add_child(card_row)
	_star_row = UiShapes.StarRow.new(9.0)
	_star_row.set_lit(1, 1)
	card_row.add_child(_star_row)
	_stars_label = _label("", "Body")
	_stars_label.add_theme_font_override("font", UiTheme.body(650))
	card_row.add_child(_stars_label)
	_refresh_stars()
	var hint := _label("Enter to choose  ·  arrows or a pad to move", "Small")
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(hint)
	var version := _label(
		"v%s" % str(ProjectSettings.get_setting("application/config/version")), "Small"
	)
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	version.offset_left = -120
	version.offset_top = -44
	version.offset_right = -28
	version.offset_bottom = -20
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(version)
	UiMotion.lean_buttons(_root)
	if visible and not _buttons.is_empty():
		_buttons[0].grab_focus()


## Navy from the left edge fading into the diorama, so the logo and menu
## read over any frame of the flythrough.
func _scrim() -> TextureRect:
	var grad := Gradient.new()
	grad.set_color(0, Color(UiTheme.NAVY_DEEP, 0.92))
	grad.set_color(1, Color(UiTheme.NAVY_DEEP, 0.0))
	grad.add_point(0.55, Color(UiTheme.NAVY_DEEP, 0.72))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 256
	tex.height = 4
	var rect := TextureRect.new()
	rect.texture = tex
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.anchor_right = SCRIM_SHARE
	rect.anchor_bottom = 1.0
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


func open() -> void:
	showing = true
	visible = true
	if not _buttons.is_empty():
		_buttons[0].grab_focus()
	if _menu != null:
		UiMotion.enter(_root)
		UiMotion.cascade(_menu)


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
		_stars_label.text = "T-Passeig  %d of %d stars" % [_earned, _possible]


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


func _on_settings() -> void:
	close()
	open_settings.emit()


static func _label(text: String, role: String) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.theme_type_variation = role
	return lbl


static func _gap(px: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, px)
	return c


func _add_btn(parent: VBoxContainer, text: String, cb: Callable) -> void:
	var btn := Button.new()
	btn.text = text
	btn.theme_type_variation = "MenuRow"
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(0, 46)
	btn.pressed.connect(cb)
	parent.add_child(btn)
	_buttons.append(btn)
