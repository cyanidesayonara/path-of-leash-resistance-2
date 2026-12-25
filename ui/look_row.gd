class_name LookRow
extends Button
## One part of a look (docs/specs/your-human.md): its name on the left and
## its options on the right, as swatches of color or as one name between two
## arrows. Left and right go through them, a press takes the next, and a
## click on a swatch or an arrow takes that one. Pure ui/.

signal chosen(index: int)

const TALL := 44.0
const SWATCH := 12.0  # px, radius
const APART := 34.0  # px between swatches
const RIGHT := 26.0  # px from the row's end to the last option's middle
const NAME_WIDE := 190.0  # px, the arrows' distance
const ARROW := 6.0

var at := 0
var names: Array[String] = []
var colors: Array[Color] = []


func _init(label := "") -> void:
	text = label
	theme_type_variation = "MenuRow"
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	custom_minimum_size = Vector2(0, TALL)
	pressed.connect(func() -> void: turn(1))


func count() -> int:
	return maxi(names.size(), colors.size())


func show_choice(index: int) -> void:
	at = index
	queue_redraw()


## Goes `step` options on, round the end.
func turn(step: int) -> void:
	choose(posmod(at + step, count()))


func choose(index: int) -> void:
	if index == at:
		return
	show_choice(index)
	chosen.emit(index)


func _gui_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ui_left", true):
		turn(-1)
		accept_event()
	elif ev.is_action_pressed("ui_right", true):
		turn(1)
		accept_event()
	elif ev is InputEventMouseButton:
		var click: InputEventMouseButton = ev
		var hit := option_at(click.position)
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT and hit >= 0:
			grab_focus()
			choose(hit)
			accept_event()


## The option under a point in the row, or -1.
func option_at(p: Vector2) -> int:
	if not colors.is_empty():
		for i in colors.size():
			if absf(p.x - _spot(i).x) < APART * 0.5:
				return i
		return -1
	if absf(p.x - _arrow(-1).x) < 20.0:
		return posmod(at - 1, count())
	return posmod(at + 1, count()) if absf(p.x - _arrow(1).x) < 20.0 else -1


func _spot(i: int) -> Vector2:
	return Vector2(size.x - RIGHT - (colors.size() - 1 - i) * APART, size.y * 0.5)


func _arrow(side: int) -> Vector2:
	return Vector2(size.x - RIGHT - (0.0 if side > 0 else NAME_WIDE), size.y * 0.5)


func _draw() -> void:
	for i in colors.size():
		var spot := _spot(i)
		if i == at:
			draw_circle(spot, SWATCH + 4.0, UiTheme.SAFFRON, true, -1.0, true)
			draw_circle(spot, SWATCH + 1.5, UiTheme.NAVY_DEEP, true, -1.0, true)
		draw_circle(spot, SWATCH, colors[i], true, -1.0, true)
	if names.is_empty():
		return
	var ink := UiTheme.SAFFRON if has_focus() else UiTheme.MUTED
	for side: int in [-1, 1]:
		var tip := _arrow(side) + Vector2(side * ARROW, 0.0)
		var back := Vector2(-side * ARROW * 1.6, ARROW * 1.2)
		draw_colored_polygon([tip, tip + back, tip + back * Vector2(1.0, -1.0)], ink)
	var font := get_theme_font("font")
	var px := get_theme_font_size("font_size")
	var from := Vector2(
		_arrow(-1).x, size.y * 0.5 + font.get_ascent(px) * 0.5 - font.get_descent(px) * 0.5
	)
	draw_string(
		font, from, Words.t(names[at]), HORIZONTAL_ALIGNMENT_CENTER, NAME_WIDE, px, UiTheme.SAFFRON
	)
