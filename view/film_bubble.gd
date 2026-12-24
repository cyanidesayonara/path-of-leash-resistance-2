class_name FilmBubble
extends Control
## What somebody in a film says (docs/specs/cutscenes.md, captions): a paper
## bubble that pops up over their head and points at them.

const ROLE := "Title"  # the theme's, whose face it speaks in
const SIZE_PX := 44
const PAD := Vector2(26.0, 12.0)
const PAPER := Color("#fff6e3")
const INK := Color("#2b2230")
const TAIL := 24.0  # px
const POP := 0.28  # s
const GO := 0.14  # s
const EDGE := 24.0  # px kept from the picture's edges

var text := ""
var _tip := Vector2.ZERO
var _grown := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## Shows `line`, `since` seconds after it was first said, `left` before it goes.
func say(line: String, since: float, left: float) -> void:
	text = line
	visible = true
	var u := clampf(since / POP, 0.0, 1.0)
	_grown = 1.0 - exp(-6.0 * u) * cos(u * 9.0) * (1.0 - u)
	_grown *= clampf(left / GO, 0.0, 1.0)
	queue_redraw()


## Its tail ends at `tip`, on the screen.
func point_at(tip: Vector2) -> void:
	_tip = tip


func _draw() -> void:
	if _grown < 0.02:
		return
	var face := get_theme_font("font", ROLE)
	var typing := text == "..."
	var wide := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE_PX)
	var inner := Vector2(74.0, 34.0) if typing else Vector2(wide.x, SIZE_PX * 1.05)
	var box := inner + PAD * 2.0
	var at := _tip - Vector2(box.x * 0.38, box.y + TAIL)
	var view := get_viewport_rect().size
	at.x = clampf(at.x, EDGE, maxf(view.x - box.x - EDGE, EDGE))
	at.y = clampf(at.y, view.y * 0.09, maxf(view.y - box.y - EDGE, EDGE))
	draw_set_transform(_tip * (1.0 - _grown), 0.0, Vector2.ONE * _grown)
	var style := StyleBoxFlat.new()
	style.bg_color = PAPER
	style.set_corner_radius_all(int(minf(box.y * 0.5, 34.0)))
	style.shadow_color = Color(0.1, 0.05, 0.12, 0.28)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0.0, 5.0)
	draw_style_box(style, Rect2(at, box))
	var root := Vector2(clampf(_tip.x, at.x + 40.0, at.x + box.x - 40.0), at.y + box.y - 1.0)
	draw_colored_polygon([root + Vector2(-15, 0), root + Vector2(15, 0), _tip], PAPER)
	if typing:
		for i in 3:
			var beat := sin(Time.get_ticks_msec() * 0.008 - i * 0.9)
			var dot := at + box * 0.5 + Vector2((i - 1) * 25.0, minf(0.0, -beat * 5.0))
			draw_circle(dot, 7.5, INK, true, -1.0, true)
		return
	var base := at + PAD + Vector2(0.0, SIZE_PX * 0.84)
	draw_string(face, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE_PX, INK)
