class_name SpeechBubbles
extends Control
## Bubbles for what is said in the street (docs/specs/speech.md): a round one with a tail
## to whoever speaks, a cloud for a thought, a jagged one for a shout and a burst for a
## noise. They keep off each other and off the HUD. Told what there is each frame with
## `show_all`; draws and nothing else.

## Of a line: as Speech.Kind, which ui/ may not know.
enum Shape { SAY, SHOUT, THINK, SOUND }

const PAPER := Color("#fffaf0")
const INK := Color("#14203d")
const LOUD := Color("#ffc94a")
const WIDEST := 230.0  # px a line runs before it wraps
const PAD := Vector2(15.0, 9.0)
const SIZES := Vector2(15.0, 21.0)  # px the letters are, far off and near
const NEAR := Vector2(8.0, 26.0)  # m those are
const OVER := 20.0  # px between a bubble and who says it
const MOST := 4  # at once
const GAP := 6.0  # px between two
const EDGE := 12.0  # px to the edge of the screen
const POP := 0.16  # s it takes to open
const FOLLOWS := 16.0  # 1/s
const ROUND := 7  # points a corner is drawn with
const LINE := 2.5  # px


class Line:
	extends RefCounted
	## One thing said: whose (`key`), what, from where on the screen and how far off (m).
	var key := 0
	var text := ""
	var shape := Shape.SAY
	var from := Vector2.ZERO
	var far := 0.0
	var yours := false
	var tint := Color.TRANSPARENT


class Bubble:
	extends RefCounted
	var line: Line
	var said := ""
	var words := TextParagraph.new()
	var size := Vector2.ZERO
	var at := Vector2.ZERO  # its middle
	var age := 0.0


## What a bubble may not cover: the HUD's panels, in this control's pixels.
var taken: Array[Rect2] = []
## Half of a split screen: which way from its middle this half is, or zero for all of it.
var half := Vector2.ZERO
var _open: Dictionary[int, Bubble] = {}
var _shown: Array[Bubble] = []


func _init() -> void:
	name = "SpeechBubbles"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Everything said now; what is not among `lines` closes.
func show_all(lines: Array[Line], dt: float) -> void:
	lines.sort_custom(
		func(a: Line, b: Line) -> bool: return a.far < b.far if a.yours == b.yours else a.yours
	)
	var before := _open
	_open = {}
	_shown.clear()
	var full: Array[Rect2] = taken.duplicate()
	for line in lines:
		if _shown.size() == MOST:
			break
		var b: Bubble = before.get(line.key, null)
		if b == null or b.said != line.text:
			b = _fresh(line)
		b.line = line
		var spot := _spot(b.size, line, full)
		if not spot.is_finite():
			continue  # no room, and somebody nearer is talking
		b.at = spot if b.age == 0.0 else b.at.lerp(spot, 1.0 - exp(-FOLLOWS * dt))
		b.age += dt
		full.append(Rect2(spot - b.size * 0.5, b.size).grow(GAP))
		_open[line.key] = b
		_shown.append(b)
	queue_redraw()


## The bubbles on the screen, as rects: for the tests and for drives.
func rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for b in _shown:
		out.append(Rect2(b.at - b.size * 0.5, b.size))
	return out


func texts() -> Array[String]:
	var out: Array[String] = []
	for b in _shown:
		out.append(b.said)
	return out


static func _fresh(line: Line) -> Bubble:
	var b := Bubble.new()
	b.said = line.text
	var close := inverse_lerp(NEAR.y, NEAR.x, line.far)
	var tall := roundi(lerpf(SIZES.x, SIZES.y, 1.0 if line.yours else clampf(close, 0.0, 1.0)))
	var heavy := line.shape in [Shape.SHOUT, Shape.SOUND]
	b.words.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.words.add_string(line.text, UiTheme.display(800 if heavy else 640), tall)
	b.words.width = minf(WIDEST, ceilf(b.words.get_non_wrapped_size().x) + 1.0)
	b.size = b.words.get_size() + padding(line.shape) * 2.0
	return b


## From the words to the edge: more where the edge cuts the corners.
static func padding(shape: Shape) -> Vector2:
	match shape:
		Shape.SAY:
			return PAD
		Shape.THINK:
			return PAD * 1.3
	return PAD * 1.6


## Where a bubble of `room` goes: over who says it, or as near that as it fits. INF if
## nowhere.
func _spot(room: Vector2, line: Line, full: Array[Rect2]) -> Vector2:
	var area := Rect2(Vector2.ZERO, size).grow(-EDGE)
	if not line.yours and not area.has_point(line.from):
		return Vector2.INF
	var first := line.from - Vector2(0.0, room.y * 0.5 + OVER)
	for rise: float in [0.0, -1.0, 1.9]:
		for side: float in [0.0, 0.62, -0.62, 1.15, -1.15]:
			var at := first + Vector2(side * room.x, rise * (room.y + GAP))
			at = at.clamp(area.position + room * 0.5, area.end - room * 0.5)
			at = _in_half(at, room)
			var r := Rect2(at - room * 0.5, room)
			if full.all(func(f: Rect2) -> bool: return not f.intersects(r)):
				return at
	return Vector2.INF


func _in_half(at: Vector2, room: Vector2) -> Vector2:
	if half == Vector2.ZERO:
		return at
	var needs := (absf(half.x) * room.x + absf(half.y) * room.y) * 0.5 + GAP
	return at + half * maxf(needs - (at - size * 0.5).dot(half), 0.0)


func _draw() -> void:
	for k in range(_shown.size() - 1, -1, -1):  # the nearest on top
		_draw_one(_shown[k])
	draw_set_transform(Vector2.ZERO)


func _draw_one(b: Bubble) -> void:
	var t := clampf(b.age / POP, 0.0, 1.0)
	var grown := 1.0 + 1.9 * pow(t - 1.0, 3.0) + 0.9 * pow(t - 1.0, 2.0)  # a little past, and back
	draw_set_transform(b.at, 0.0, Vector2.ONE * maxf(grown, 0.05))
	var line := b.line
	var to := line.from - b.at
	var fill := LOUD if line.shape == Shape.SOUND else PAPER
	var edge := INK
	if line.tint.a > 0.0:
		fill = PAPER.lerp(line.tint, 0.3)
	var shape := outline(b.size, to, line.shape)
	var under := PackedVector2Array()
	for p in shape:
		under.append(p + Vector2(0.0, 3.0))
	draw_colored_polygon(under, Color(INK, 0.28))
	draw_colored_polygon(shape, fill)
	shape.append(shape[0])
	draw_polyline(shape, edge, LINE, true)
	if line.shape == Shape.THINK:
		_draw_puffs(b.size, to, fill)
	b.words.draw(get_canvas_item(), Vector2(-b.words.width, -b.words.get_size().y) * 0.5, INK)


## Two small puffs from a thought down to who has it.
func _draw_puffs(room: Vector2, to: Vector2, fill: Color) -> void:
	var from := Vector2(clampf(to.x, -room.x * 0.3, room.x * 0.3), signf(to.y) * room.y * 0.5)
	for puff: Vector2 in [Vector2(0.35, 5.0), Vector2(0.8, 3.0)]:
		var at := from.lerp(to, puff.x) + Vector2(0.0, 4.0 * signf(to.y))
		draw_circle(at, puff.y, fill, true, -1.0, true)
		draw_circle(at, puff.y, INK, false, LINE * 0.8, true)


## A bubble's edge round (0, 0), its tail to `to`.
static func outline(room: Vector2, to: Vector2, shape: Shape) -> PackedVector2Array:
	match shape:
		Shape.SHOUT:
			return _jagged(room, 1.1, 0.0, to)
		Shape.SOUND:
			return _jagged(room, 1.3, 0.35, Vector2.INF)
		Shape.THINK:
			return _cloud(room)
	return _round(room, to)


static func _round(room: Vector2, to: Vector2) -> PackedVector2Array:
	var h := room * 0.5
	var r := minf(h.y, 17.0)
	var out := PackedVector2Array()
	var below := to.y > 0.0
	var root := clampf(to.x * 0.5, -h.x + r + 8.0, h.x - r - 8.0)
	var tip := Vector2(lerpf(root, to.x, 0.7), signf(to.y) * (h.y + OVER * 0.8))
	var reach := to - Vector2(root, signf(to.y) * h.y)
	if absf(to.y) <= h.y or h.x < r + 8.0:
		tip = Vector2.INF  # it lies beside or over them: no tail
	elif reach.length() < OVER:
		tip = to
	var corners: Array[Vector2] = [
		Vector2(h.x - r, h.y - r),
		Vector2(-h.x + r, h.y - r),
		Vector2(-h.x + r, -h.y + r),
		Vector2(h.x - r, -h.y + r),
	]
	for c in 4:
		for k in ROUND + 1:
			out.append(corners[c] + Vector2.from_angle(PI * 0.5 * (c + k / float(ROUND))) * r)
		if tip.is_finite() and c == (0 if below else 2):
			var way := 7.0 if below else -7.0
			out.append_array([Vector2(root + way, signf(to.y) * h.y), tip])
			out.append(Vector2(root - way, signf(to.y) * h.y))
	return out


## Puffs side by side all the way round.
static func _cloud(room: Vector2) -> PackedVector2Array:
	var h := room * 0.5
	var egg := PackedVector2Array()  # between an ellipse and a box: the words have the corners
	for k in 129:
		var way := Vector2.from_angle(TAU * k / 128.0)
		var fat := Vector2(absf(way.x) ** 0.55, absf(way.y) ** 0.55)
		egg.append(way.sign() * fat * h)
	var round_it := 0.0
	for k in 128:
		round_it += egg[k].distance_to(egg[k + 1])
	var bumps := maxi(8, roundi(round_it / 25.0))
	var rim := PackedVector2Array()  # as far from each other all the way
	var gone := 0.0
	for k in 128:
		gone += egg[k].distance_to(egg[k + 1])
		if gone >= round_it / bumps * (rim.size() + 0.5) and rim.size() < bumps:
			rim.append(egg[k + 1])
	var out := PackedVector2Array()
	for k in bumps:
		var from := rim[k]
		var to := rim[(k + 1) % bumps]
		var side := (to - from).orthogonal() * -1.0
		side = side if side.dot(from + to) > 0.0 else -side
		for n in ROUND:
			var t := n / float(ROUND)
			out.append(from.lerp(to, t) + side * 0.36 * sin(PI * t))
	return out


## Points all round; the one toward `to` is drawn out into a tail.
static func _jagged(room: Vector2, out_to: float, uneven: float, to: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var points := maxi(9, roundi((room.x + room.y) / 24.0))
	var tail := roundi(fposmod(to.angle(), TAU) / TAU * points) % points if to.is_finite() else -1
	for k in points * 2:
		var a := TAU * k / (points * 2.0)
		var way := Vector2(cos(a), sin(a))
		var box := Vector2(signf(way.x) * sqrt(absf(way.x)), signf(way.y) * sqrt(absf(way.y)))
		var far := 0.94
		if k % 2 == 0:
			@warning_ignore("integer_division")
			var i := k / 2
			far = out_to + uneven * (0.5 * sin(i * 2.4) + 0.2)
			if i == tail:
				out.append((box * room * 0.5).move_toward(to, OVER + 4.0))
				continue
		out.append(box * room * 0.5 * far)
	return out
