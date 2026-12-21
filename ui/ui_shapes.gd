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


## The braided leash as a flourish under the logo: a saffron cord with a
## woven stripe, sagging between two ends like the rope in play.
class RopeFlourish:
	extends Control

	var sag := 0.55
	var phase := 0.0
	var color := UiTheme.SAFFRON

	func _init() -> void:
		custom_minimum_size = Vector2(360, 34)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		phase = fmod(phase + delta * 0.6, 1.0)
		queue_redraw()

	func _draw() -> void:
		var pts := PackedVector2Array()
		var n := 48
		var h := size.y
		for i in n + 1:
			var t := float(i) / n
			var y := 6.0 + (h - 12.0) * sag * 4.0 * t * (1.0 - t)
			y += sin(t * TAU * 1.5 + phase * TAU) * 1.2
			pts.append(Vector2(t * size.x, y))
		draw_polyline(pts, UiTheme.NAVY_DEEP, 9.0, true)
		draw_polyline(pts, color, 6.0, true)
		# the weave: short dark ticks along the cord, scrolling
		for i in n:
			if (i + int(phase * 4.0)) % 3 != 0:
				continue
			var a := pts[i]
			var b := pts[i + 1]
			var nrm := (b - a).orthogonal().normalized() * 2.6
			draw_line(a.lerp(b, 0.2) - nrm, a.lerp(b, 0.8) + nrm, UiTheme.SAFFRON_DEEP, 2.0, true)
		draw_circle(pts[0], 5.5, UiTheme.CREAM)
		draw_circle(pts[n], 6.5, UiTheme.MAGENTA)
		draw_circle(pts[n], 3.0, UiTheme.CREAM)
