class_name UiShapes
extends RefCounted
## Shapes the UI draws in code (no pictures in git, no symbol glyphs the
## emoji check refuses): stars, the braided rope flourish and the stamp.


## A five-point star's outline around `c`, point up.
static func star_points(c: Vector2, outer: float, inner := 0.0) -> PackedVector2Array:
	var r_in := inner if inner > 0.0 else outer * 0.46
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + i * PI / 5.0
		var r := outer if i % 2 == 0 else r_in
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


static func draw_star(ci: CanvasItem, c: Vector2, outer: float, filled: bool, col: Color) -> void:
	var pts := star_points(c, outer)
	if filled:
		ci.draw_colored_polygon(pts, col)
	var ring := pts.duplicate()
	ring.append(pts[0])
	ci.draw_polyline(ring, col, maxf(1.5, outer * 0.12), true)


## Navy from the left edge fading into the diorama, so a menu
## reads over whatever is behind it.
static func left_scrim(share: float) -> TextureRect:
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
	rect.anchor_right = share
	rect.anchor_bottom = 1.0
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## A row of `count` stars, `lit` of them filled.
class StarRow:
	extends Control

	var count := 3
	var lit := 0
	var star_size := 18.0
	var color := UiTheme.SAFFRON
	var dim := Color(UiTheme.CREAM, 0.28)

	func _init(p_size := 18.0) -> void:
		star_size = p_size
		custom_minimum_size = Vector2(star_size * 2.4 * count, star_size * 2.2)

	func set_lit(n: int, of := 3) -> void:
		lit = n
		count = of
		custom_minimum_size = Vector2(star_size * 2.4 * count, star_size * 2.2)
		queue_redraw()

	func _draw() -> void:
		var step := star_size * 2.4
		var x0 := (size.x - step * count) * 0.5 + step * 0.5
		for i in count:
			var c := Vector2(x0 + i * step, size.y * 0.52)
			var on := i < lit
			UiShapes.draw_star(self, c, star_size, on, color if on else dim)
