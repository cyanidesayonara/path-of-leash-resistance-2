class_name BossFaces
extends RefCounted
## The bosses' faces on the transit map (TransitMap), each on a badge about
## 30 px across.

const NAVY := Color("#14203d")
const GOLD := Color("#ffb020")
const YELLOW := Color("#f5c231")  # line L4's
const BRISTLE := Color("#7a4a2c")
const BRONZE := Color("#8a6a45")
const TILE_BLUE := Color("#2f7fb8")
const TILE_GREEN := Color("#4d9a5e")


## The face of the boss whose mission is at `path`, in the middle of `c`.
static func draw(on: CanvasItem, c: Vector2, path: String) -> void:
	match path.get_file().get_basename():
		"la_gavina":
			_gull(on, c)
		"la_neteja":
			_sweeper(on, c)
		"el_gat":
			_cat(on, c)
		"el_drac":
			_salamander(on, c)
		_:
			_king(on, c)


## Two lamps in a scowl over a bristle moustache.
static func _sweeper(on: CanvasItem, c: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		var eye := c + Vector2(side * 5.5, -2.5)
		on.draw_circle(eye, 4.2, Color.WHITE)
		on.draw_arc(eye, 4.2, 0.0, TAU, 20, NAVY, 1.3, true)
		on.draw_circle(eye + Vector2(-side * 0.8, 0.8), 1.7, NAVY)
		var inner := eye + Vector2(-side * 4.5, -2.6)
		on.draw_line(inner, eye + Vector2(side * 4.0, -6.0), NAVY, 2.4, true)
		for k in 4:
			var root := c + Vector2(side * (1.0 + k * 2.6), 4.0 + k * 0.4)
			var tip := root + Vector2(side * (0.6 + k * 0.7), 5.0 - k * 0.6)
			on.draw_line(root, tip, BRISTLE, 2.3, true)


## A white head and a bill with somebody's lunch in mind.
static func _gull(on: CanvasItem, c: Vector2) -> void:
	on.draw_circle(c + Vector2(3.0, 0.0), 8.5, Color.WHITE)
	on.draw_arc(c + Vector2(3.0, 0.0), 8.5, 0.0, TAU, 28, NAVY, 1.5, true)
	var bill := PackedVector2Array(
		[
			c + Vector2(-4.0, -2.0),
			c + Vector2(-13.0, 1.0),
			c + Vector2(-12.5, 5.0),
			c + Vector2(-3.5, 4.0)
		]
	)
	on.draw_colored_polygon(bill, YELLOW)
	bill.append(bill[0])
	on.draw_polyline(bill, NAVY, 1.2, true)
	on.draw_circle(c + Vector2(0.0, -1.0), 1.8, NAVY)
	on.draw_line(c + Vector2(-3.5, -3.0), c + Vector2(3.5, -5.5), NAVY, 2.0, true)


## A round bronze face with its lids half down.
static func _cat(on: CanvasItem, c: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		var ear := PackedVector2Array(
			[c + Vector2(side * 9.5, 0), c + Vector2(side * 9, -11), c + Vector2(side * 2, -6)]
		)
		on.draw_colored_polygon(ear, BRONZE)
	on.draw_circle(c + Vector2(0.0, 1.5), 9.8, BRONZE)
	for side: float in [-1.0, 1.0]:
		var eye := c + Vector2(side * 4.2, 0.0)
		on.draw_circle(eye, 3.1, GOLD)
		on.draw_rect(Rect2(eye - Vector2(0.7, 2.6), Vector2(1.4, 5.2)), NAVY)
		on.draw_rect(Rect2(eye - Vector2(3.4, 3.4), Vector2(6.8, 3.0)), BRONZE)
		on.draw_line(eye + Vector2(-3.4, -0.4), eye + Vector2(3.4, -0.4), NAVY, 1.3, true)
		var lip := c + Vector2(side * 2.2, 5.6)
		on.draw_arc(lip, 2.2, 0.0, PI, 10, NAVY, 1.2, true)
	on.draw_circle(c + Vector2(0.0, 4.4), 1.5, NAVY)


## A flat mosaic face from above, its two eyes on top.
static func _salamander(on: CanvasItem, c: Vector2) -> void:
	var face := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		face.append(c + Vector2(cos(a) * (10.0 - 2.4 * maxf(0.0, sin(a))), sin(a) * 8.6 + 1.0))
	on.draw_colored_polygon(face, TILE_BLUE)
	for at: Vector2 in [Vector2(-5.5, 4.0), Vector2(0.5, -4.5), Vector2(4.5, 5.0)]:
		on.draw_circle(c + at, 2.0, TILE_GREEN)
	on.draw_circle(c + Vector2(0.0, 2.0), 2.0, Color("#e08a2c"))
	for side: float in [-1.0, 1.0]:
		var eye := c + Vector2(side * 6.0, -5.0)
		on.draw_circle(eye, 3.9, TILE_GREEN)
		on.draw_circle(eye, 2.9, GOLD)
		on.draw_rect(Rect2(eye - Vector2(0.7, 2.2), Vector2(1.4, 4.4)), NAVY)
		on.draw_circle(c + Vector2(side * 1.6, 6.8), 0.8, NAVY)


## Crowned, and bearded.
static func _king(on: CanvasItem, c: Vector2) -> void:
	on.draw_circle(c + Vector2(0.0, 3.5), 7.0, Color("#ecc4a0"))
	on.draw_arc(c + Vector2(0.0, 3.5), 7.0, 0.1, PI - 0.1, 20, Color("#4b2a1a"), 4.0, true)
	var crown := PackedVector2Array()
	for p: Vector2 in [
		Vector2(-8, -1),
		Vector2(-9, -10),
		Vector2(-4, -5.5),
		Vector2(0, -12),
		Vector2(4, -5.5),
		Vector2(9, -10),
		Vector2(8, -1)
	]:
		crown.append(c + p)
	on.draw_colored_polygon(crown, GOLD)
	crown.append(crown[0])
	on.draw_polyline(crown, NAVY, 1.2, true)
	on.draw_circle(c + Vector2(-2.7, 2.5), 1.3, NAVY)
	on.draw_circle(c + Vector2(2.7, 2.5), 1.3, NAVY)
