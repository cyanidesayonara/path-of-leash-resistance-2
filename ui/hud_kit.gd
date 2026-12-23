class_name HudKit
extends RefCounted
## The parts the play HUD is drawn from (docs/ART_DIRECTION.md, UI), so the
## combo bar, the business prompt and the boss banner are one set: a navy
## panel with a cream hairline, key caps, a meter, pips and player tags.

## A pair's color is its leash's: saffron, then turquoise.
const PAIRS: Array[Color] = [UiTheme.SAFFRON, UiTheme.TURQUOISE]
const PANEL_ALPHA := 0.88


## The HUD's panel: the menus' own, lighter on its feet.
static func panel() -> PanelContainer:
	var box := UiTheme.panel_box()
	box.bg_color = Color(UiTheme.NAVY, PANEL_ALPHA)
	box.shadow_size = 12
	box.shadow_offset = Vector2(0, 4)
	box.content_margin_left = 18
	box.content_margin_right = 18
	box.content_margin_top = 9
	box.content_margin_bottom = 11
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## A label in one of the theme's roles, centered on its row.
static func label(role: String, text := "") -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = role
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


## A row, centered, its parts `gap` apart.
static func row(gap := 10) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", gap)
	return r


## "P1" in the color of that pair's leash.
static func tag(pair: int) -> Label:
	var l := label("Kicker", "P%d" % (pair + 1))
	l.add_theme_color_override("font_color", PAIRS[pair % PAIRS.size()])
	return l


## Something just changed: `c` jumps and settles.
static func pop(c: Control, from := 1.35) -> void:
	if not c.is_inside_tree():
		return
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2.ONE * from
	var tw := c.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE, 0.3)


## A key as it looks on a keyboard: a cream cap, thicker at the foot.
class KeyCap:
	extends PanelContainer

	var letter: Label

	func _init(key: String) -> void:
		var cap := StyleBoxFlat.new()
		cap.bg_color = UiTheme.CREAM
		cap.border_color = UiTheme.CREAM.darkened(0.3)
		cap.border_width_bottom = 3
		cap.set_corner_radius_all(6)
		cap.content_margin_left = 8
		cap.content_margin_right = 8
		cap.content_margin_top = 1
		cap.content_margin_bottom = 4
		add_theme_stylebox_override("panel", cap)
		custom_minimum_size = Vector2(29, 0)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		letter = HudKit.label("Subhead", key)
		letter.add_theme_color_override("font_color", UiTheme.NAVY_DEEP)
		letter.add_theme_font_size_override("font_size", 16)
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(letter)


## A rounded bar, `share` of it full.
class Meter:
	extends Control

	const HIGH := 7.0

	var share := 0.0
	var color := UiTheme.SAFFRON
	var _track := StyleBoxFlat.new()
	var _fill := StyleBoxFlat.new()

	func _init(wide := 150.0) -> void:
		custom_minimum_size = Vector2(wide, HIGH)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_track.bg_color = Color(UiTheme.CREAM, 0.18)
		_track.set_corner_radius_all(4)
		_fill.set_corner_radius_all(4)

	func show_share(to: float, in_color := UiTheme.SAFFRON) -> void:
		share = clampf(to, 0.0, 1.0)
		color = in_color
		queue_redraw()

	func _draw() -> void:
		draw_style_box(_track, Rect2(Vector2.ZERO, size))
		if share <= 0.0:
			return
		_fill.bg_color = color
		# never thinner than it is high, or its round ends fold over
		draw_style_box(_fill, Rect2(0, 0, maxf(size.y, size.x * share), size.y))


## A row of round pips, `left` of them lit and the rest only rings.
class Pips:
	extends Control

	const ACROSS := 13.0
	const GAP := 7.0

	var count := 0
	var left := 0

	func _init(p_count: int) -> void:
		count = p_count
		left = p_count
		custom_minimum_size = Vector2(count * (ACROSS + GAP) - GAP, ACROSS)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_left(n: int) -> void:
		if n == left:
			return
		left = n
		queue_redraw()
		HudKit.pop(self)

	func _draw() -> void:
		for i in count:
			var c := Vector2(ACROSS * 0.5 + i * (ACROSS + GAP), size.y * 0.5)
			if i < left:
				draw_circle(c, ACROSS * 0.5, UiTheme.SAFFRON, true, -1.0, true)
			else:
				var ring := Color(UiTheme.CREAM, 0.4)
				draw_arc(c, ACROSS * 0.5 - 1.0, 0.0, TAU, 24, ring, 1.6, true)
