class_name UiTheme
extends RefCounted
## The game's one UI theme (ART_DIRECTION.md, UI): Bricolage Grotesque for
## display text and buttons, Inter for body text, navy panels with a cream
## hairline and a soft drop shadow, saffron for focus and the accent. No
## default widgets: `install()` merges it into the engine's default theme at
## boot, so every Control under any CanvasLayer gets it. Screens pick a role
## with a type variation (`theme_type_variation = "Title"`), never with
## per-widget colours or sizes.

const NAVY := Color("#14203d")
const NAVY_DEEP := Color("#0b1430")
const NAVY_LIFT := Color("#1f2f57")
const SAFFRON := Color("#ffb020")
const SAFFRON_DEEP := Color("#e08e00")
const TURQUOISE := Color("#1fc9b7")
const MAGENTA := Color("#e5487a")
const CREAM := Color("#fff1d6")
const STONE := Color("#f4f1ea")
const MUTED := Color("#b9c2d4")
const FAINT := Color("#7d89a3")
const STAMP_RED := Color("#c8372d")

const DISPLAY_FONT := "res://ui/fonts/BricolageGrotesque.ttf"
const BODY_FONT := "res://ui/fonts/Inter.ttf"

## Font sizes at the 1600x900 base viewport, by role.
const SIZE_TITLE := 64
const SIZE_HEADING := 30
const SIZE_SUBHEAD := 20
const SIZE_BUTTON := 21
const SIZE_BODY := 16
const SIZE_SMALL := 13
const SIZE_STAT := 40

## Panels and buttons share one radius scale (ART_DIRECTION.md, Shapes).
const RADIUS := 14
const RADIUS_SMALL := 9

## The variations screens may name, each a role. A test keeps every name a
## screen uses on this list.
const VARIATIONS: Array[String] = [
	"Title",
	"Heading",
	"Subhead",
	"Kicker",
	"Body",
	"Muted",
	"Small",
	"Stat",
	"Accent",
	"Danger",
	"Card",
	"Sheet",
	"Chip",
	"MenuRow",
	"GhostButton",
]

static var _fonts: Dictionary[String, Font] = {}
static var _theme: Theme
## The engine's own face, kept from before install() replaces it.
static var _engine_face: Font


## The display face at a weight (100-900) and width (75-100).
static func display(weight := 700, width := 100) -> Font:
	return _font(DISPLAY_FONT, weight, width)


## The body face at a weight.
static func body(weight := 400) -> Font:
	return _font(BODY_FONT, weight, 0)


static func _font(path: String, weight: int, width: int) -> Font:
	var key := "%s:%d:%d" % [path, weight, width]
	if _fonts.has(key):
		return _fonts[key]
	var base: Font = ThemeDB.fallback_font
	if ResourceLoader.exists(path):
		var loaded: Resource = load(path)
		if loaded is Font:
			base = loaded
	var v := FontVariation.new()
	v.base_font = base
	var ts := TextServerManager.get_primary_interface()
	var coords := {ts.name_to_tag("wght"): weight}
	if width > 0:
		coords[ts.name_to_tag("wdth")] = width
	v.variation_opentype = coords
	_fonts[key] = v
	return v


## Merges the theme into the engine's default theme and sets its font, so
## every Control made after this call is themed. Idempotent.
static func install() -> void:
	var t := theme()
	var def := ThemeDB.get_default_theme()
	if def != null:
		def.merge_with(t)
		def.default_font = t.default_font
		def.default_font_size = t.default_font_size
	engine_face()
	ThemeDB.fallback_font = t.default_font
	ThemeDB.fallback_font_size = t.default_font_size


## The face the series' logo is set in (Wordmark), and nothing else is.
static func engine_face() -> Font:
	if _engine_face == null:
		_engine_face = ThemeDB.fallback_font
	return _engine_face


static func theme() -> Theme:
	if _theme == null:
		_theme = build()
	return _theme


static func build() -> Theme:
	var t := Theme.new()
	t.default_font = body(400)
	t.default_font_size = SIZE_BODY
	_labels(t)
	_panels(t)
	_buttons(t)
	_inputs(t)
	return t


static func _labels(t: Theme) -> void:
	t.set_color("font_color", "Label", CREAM)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0))
	t.set_constant("line_spacing", "Label", 2)
	_label_role(t, "Title", display(800, 100), SIZE_TITLE, CREAM)
	t.set_constant("line_spacing", "Title", -10)
	t.set_color("font_shadow_color", "Title", Color(NAVY_DEEP, 0.55))
	t.set_constant("shadow_offset_y", "Title", 4)
	t.set_constant("shadow_offset_x", "Title", 0)
	_label_role(t, "Heading", display(750, 100), SIZE_HEADING, CREAM)
	_label_role(t, "Subhead", display(650, 100), SIZE_SUBHEAD, CREAM)
	_label_role(t, "Kicker", body(650), SIZE_SMALL, SAFFRON)
	_label_role(t, "Body", body(400), SIZE_BODY, CREAM)
	_label_role(t, "Muted", body(400), SIZE_BODY - 1, MUTED)
	_label_role(t, "Small", body(500), SIZE_SMALL, FAINT)
	_label_role(t, "Stat", display(800, 100), SIZE_STAT, SAFFRON)
	_label_role(t, "Accent", display(700, 100), SIZE_SUBHEAD, SAFFRON)
	_label_role(t, "Danger", display(700, 100), SIZE_SUBHEAD, MAGENTA)


static func _label_role(t: Theme, role: String, font: Font, size: int, color: Color) -> void:
	t.set_type_variation(role, "Label")
	t.set_font("font", role, font)
	t.set_font_size("font_size", role, size)
	t.set_color("font_color", role, color)


## A panel: navy, a cream hairline, a soft shadow below.
static func panel_box(bg := NAVY, border := Color(CREAM, 0.16), radius := RADIUS) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(bg, 0.95)
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 6
	sb.shadow_color = Color(NAVY_DEEP, 0.45)
	sb.shadow_size = 22
	sb.shadow_offset = Vector2(0, 8)
	sb.set_content_margin_all(28)
	sb.anti_aliasing = true
	return sb


static func _panels(t: Theme) -> void:
	t.set_stylebox("panel", "PanelContainer", panel_box())
	t.set_stylebox("panel", "Panel", panel_box())
	t.set_type_variation("Card", "PanelContainer")
	var card := panel_box(NAVY_LIFT, Color(CREAM, 0.10), RADIUS_SMALL)
	card.shadow_size = 0
	card.set_content_margin_all(14)
	t.set_stylebox("panel", "Card", card)
	# A sheet: the light paper of the metro map and the Llista.
	t.set_type_variation("Sheet", "PanelContainer")
	var sheet := panel_box(STONE, Color(NAVY, 0.25), RADIUS_SMALL)
	sheet.shadow_size = 0
	sheet.set_content_margin_all(0)
	t.set_stylebox("panel", "Sheet", sheet)
	t.set_type_variation("Chip", "PanelContainer")
	var chip := panel_box(SAFFRON, Color(0, 0, 0, 0), 99)
	chip.shadow_size = 0
	chip.content_margin_left = 12
	chip.content_margin_right = 12
	chip.content_margin_top = 3
	chip.content_margin_bottom = 4
	t.set_stylebox("panel", "Chip", chip)
	var line := StyleBoxLine.new()
	line.color = Color(CREAM, 0.14)
	line.thickness = 1
	t.set_stylebox("separator", "HSeparator", line)
	t.set_constant("separation", "HSeparator", 18)
	var vline := StyleBoxLine.new()
	vline.color = Color(CREAM, 0.14)
	vline.thickness = 1
	vline.vertical = true
	t.set_stylebox("separator", "VSeparator", vline)
	t.set_constant("separation", "VBoxContainer", 10)
	t.set_constant("separation", "HBoxContainer", 12)
	var tip := panel_box(NAVY_DEEP, Color(SAFFRON, 0.6), RADIUS_SMALL)
	tip.set_content_margin_all(10)
	tip.shadow_size = 8
	t.set_stylebox("panel", "TooltipPanel", tip)
	t.set_color("font_color", "TooltipLabel", CREAM)
	t.set_font("font", "TooltipLabel", body(500))


static func _button_box(bg: Color, border: Color, radius := RADIUS_SMALL) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 5
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 9
	sb.content_margin_bottom = 11
	sb.anti_aliasing = true
	return sb


static func _button_kind(
	t: Theme, kind: String, normal: Color, hover: Color, text: Color, hover_text: Color
) -> void:
	t.set_stylebox("normal", kind, _button_box(normal, Color(CREAM, 0.10)))
	var hov := _button_box(hover, hover)
	hov.shadow_color = Color(SAFFRON, 0.25)
	hov.shadow_size = 10
	t.set_stylebox("hover", kind, hov)
	t.set_stylebox("focus", kind, _button_box(Color(0, 0, 0, 0), CREAM))
	t.set_stylebox("pressed", kind, _button_box(SAFFRON_DEEP, SAFFRON_DEEP))
	t.set_stylebox("hover_pressed", kind, _button_box(SAFFRON_DEEP, CREAM))
	t.set_stylebox("disabled", kind, _button_box(Color(NAVY_DEEP, 0.5), Color(CREAM, 0.05)))
	t.set_color("font_color", kind, text)
	t.set_color("font_hover_color", kind, hover_text)
	t.set_color("font_focus_color", kind, text)
	t.set_color("font_pressed_color", kind, NAVY_DEEP)
	t.set_color("font_hover_pressed_color", kind, NAVY_DEEP)
	t.set_color("font_disabled_color", kind, Color(FAINT, 0.7))
	t.set_color("icon_normal_color", kind, text)
	t.set_color("icon_hover_color", kind, hover_text)
	t.set_font("font", kind, display(650))
	t.set_font_size("font_size", kind, SIZE_BUTTON - 3)


static func _buttons(t: Theme) -> void:
	_button_kind(t, "Button", NAVY_LIFT, SAFFRON, CREAM, NAVY_DEEP)
	# A menu's big rows: no box until hovered or focused, then saffron.
	# (Not "MenuButton": that is an engine class with its own theme type.)
	t.set_type_variation("MenuRow", "Button")
	_button_kind(t, "MenuRow", Color(NAVY_LIFT, 0.0), SAFFRON, CREAM, NAVY_DEEP)
	t.set_font_size("font_size", "MenuRow", SIZE_BUTTON + 3)
	t.set_font("font", "MenuRow", display(700))
	t.set_stylebox("normal", "MenuRow", _button_box(Color(0, 0, 0, 0), Color(0, 0, 0, 0)))
	var mb_focus := _button_box(Color(SAFFRON, 0.14), SAFFRON)
	t.set_stylebox("focus", "MenuRow", mb_focus)
	t.set_type_variation("GhostButton", "Button")
	_button_kind(t, "GhostButton", Color(0, 0, 0, 0), Color(CREAM, 0.12), MUTED, CREAM)
	t.set_font("font", "GhostButton", body(600))
	t.set_font_size("font_size", "GhostButton", SIZE_SMALL + 1)
	t.set_stylebox("hover", "GhostButton", _button_box(Color(CREAM, 0.10), Color(CREAM, 0.25)))
	t.set_constant("h_separation", "Button", 10)
	for kind: String in ["CheckBox", "CheckButton", "OptionButton"]:
		t.set_font("font", kind, body(600))
		t.set_font_size("font_size", kind, SIZE_BODY)
		t.set_color("font_color", kind, CREAM)
		t.set_color("font_hover_color", kind, SAFFRON)
		t.set_color("font_focus_color", kind, SAFFRON)
		t.set_color("font_pressed_color", kind, CREAM)
		t.set_color("font_hover_pressed_color", kind, SAFFRON)
	var clear := StyleBoxEmpty.new()
	for kind: String in ["CheckBox", "CheckButton"]:
		for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			t.set_stylebox(st, kind, clear)
		var f := _button_box(Color(0, 0, 0, 0), Color(SAFFRON, 0.8))
		f.content_margin_left = 4
		t.set_stylebox("focus", kind, f)
	t.set_stylebox("normal", "OptionButton", _button_box(NAVY_DEEP, Color(CREAM, 0.18)))
	t.set_stylebox("hover", "OptionButton", _button_box(NAVY_LIFT, SAFFRON))
	t.set_stylebox("focus", "OptionButton", _button_box(Color(0, 0, 0, 0), SAFFRON))
	t.set_stylebox("pressed", "OptionButton", _button_box(NAVY_LIFT, SAFFRON))


static func _inputs(t: Theme) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = NAVY_DEEP
	track.set_corner_radius_all(99)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", track)
	var fill := StyleBoxFlat.new()
	fill.bg_color = SAFFRON
	fill.set_corner_radius_all(99)
	fill.content_margin_top = 4
	fill.content_margin_bottom = 4
	t.set_stylebox("grabber_area", "HSlider", fill)
	var fill_hl := fill.duplicate() as StyleBoxFlat
	fill_hl.bg_color = Color("#ffc552")
	t.set_stylebox("grabber_area_highlight", "HSlider", fill_hl)
	t.set_icon("grabber", "HSlider", _dot(18, CREAM, SAFFRON))
	t.set_icon("grabber_highlight", "HSlider", _dot(20, CREAM, SAFFRON_DEEP))
	t.set_icon("checked", "CheckBox", _check(true))
	t.set_icon("unchecked", "CheckBox", _check(false))
	t.set_icon("checked", "CheckButton", _switch(true))
	t.set_icon("unchecked", "CheckButton", _switch(false))
	var sb_bg := StyleBoxFlat.new()
	sb_bg.bg_color = Color(NAVY_DEEP, 0.6)
	sb_bg.set_corner_radius_all(99)
	sb_bg.content_margin_left = 4
	sb_bg.content_margin_right = 4
	t.set_stylebox("scroll", "VScrollBar", sb_bg)
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(CREAM, 0.35)
	grab.set_corner_radius_all(99)
	t.set_stylebox("grabber", "VScrollBar", grab)
	var grab_hi := grab.duplicate() as StyleBoxFlat
	grab_hi.bg_color = SAFFRON
	t.set_stylebox("grabber_highlight", "VScrollBar", grab_hi)
	t.set_stylebox("grabber_pressed", "VScrollBar", grab_hi)
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(NAVY_DEEP, 0.8)
	bar_bg.set_corner_radius_all(99)
	t.set_stylebox("background", "ProgressBar", bar_bg)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = SAFFRON
	bar_fill.set_corner_radius_all(99)
	t.set_stylebox("fill", "ProgressBar", bar_fill)
	t.set_font("font", "ProgressBar", body(700))
	t.set_font_size("font_size", "ProgressBar", SIZE_SMALL)


## A round grabber drawn in code: no pictures in git.
static func _dot(px: int, fill: Color, ring: Color) -> ImageTexture:
	var img := Image.create_empty(px, px, false, Image.FORMAT_RGBA8)
	var c := (px - 1) * 0.5
	for y in px:
		for x in px:
			var d := Vector2(x - c, y - c).length()
			var r := c
			var a := clampf(r - d + 0.5, 0.0, 1.0)
			var col := ring if d > r - 3.0 else fill
			img.set_pixel(x, y, Color(col, a))
	return ImageTexture.create_from_image(img)


static func _check(on: bool) -> ImageTexture:
	var px := 22
	var img := Image.create_empty(px, px, false, Image.FORMAT_RGBA8)
	for y in px:
		for x in px:
			var edge := x < 2 or y < 2 or x >= px - 2 or y >= px - 2
			var col := Color(0, 0, 0, 0)
			if edge:
				col = SAFFRON if on else Color(CREAM, 0.5)
			elif on:
				col = SAFFRON
			img.set_pixel(x, y, col)
	if on:
		# the tick, navy on saffron
		for i in 5:
			_plot(img, 5 + i, 10 + i, NAVY_DEEP)
		for i in 8:
			_plot(img, 9 + i, 14 - i, NAVY_DEEP)
	return ImageTexture.create_from_image(img)


static func _plot(img: Image, x: int, y: int, col: Color) -> void:
	for dy in 2:
		for dx in 2:
			img.set_pixel(clampi(x + dx, 0, img.get_width() - 1), clampi(y + dy, 0, 21), col)


static func _switch(on: bool) -> ImageTexture:
	var w := 44
	var h := 24
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var r := h * 0.5
	var knob_x := w - r if on else r
	for y in h:
		for x in w:
			var px := Vector2(x + 0.5, y + 0.5)
			var cx := clampf(px.x, r, w - r)
			var d := px.distance_to(Vector2(cx, r))
			var a := clampf(r - d, 0.0, 1.0)
			var col := SAFFRON if on else Color(FAINT, 0.6)
			var dk := px.distance_to(Vector2(knob_x, r))
			col = col.lerp(CREAM, clampf(r - 3.0 - dk, 0.0, 1.0))
			img.set_pixel(x, y, Color(col, a))
	return ImageTexture.create_from_image(img)
