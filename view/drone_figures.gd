class_name DroneFigures
extends RefCounted
## What the drones draw over the beach (docs/specs/cremada.md): a human, a
## phone, a leash and a dog; a paw; a boat with a lateen sail; the Dimoni. Our
## own, and no real show's. Each is a set of strokes in a frame about 2 wide
## and 1 high, y up, and `points` spreads the drones along them evenly.

enum Figure { WALK, PAW, BOAT, DEVIL }

const WHITE := Color("#fff4dc")
const SKY := Color("#58b7ff")
const LEASH := Color("#ff9a2e")
const PINK := Color("#ff6fae")
const RED := Color("#ff3a26")
const GOLD := Color("#ffc93a")
const MINT := Color("#7dffcf")
const SIDES := 28  # of a round stroke


## Where each of `n` drones is in `figure`, and its color.
static func points(figure: Figure, n: int) -> Array[Dictionary]:
	var strokes := _strokes(figure)
	var total := 0.0
	for s in strokes:
		var all: PackedVector2Array = s["line"]
		total += _length(all)
	var out: Array[Dictionary] = []
	var gap := total / n
	var want := gap * 0.5
	var gone := 0.0
	for s in strokes:
		var line: PackedVector2Array = s["line"]
		for i in line.size() - 1:
			var step := line[i].distance_to(line[i + 1])
			while want < gone + step and out.size() < n:
				var at := line[i].lerp(line[i + 1], (want - gone) / step)
				out.append({"at": at, "color": s["color"]})
				want += gap
			gone += step
	while out.size() < n:
		out.append(out[-1])
	# in the same order in every figure, so that few of them cross on the way
	out.sort_custom(_before)
	return out


static func _before(a: Dictionary, b: Dictionary) -> bool:
	var p: Vector2 = a["at"]
	var q: Vector2 = b["at"]
	return p.y < q.y if is_equal_approx(p.x, q.x) else p.x < q.x


static func _length(line: PackedVector2Array) -> float:
	var out := 0.0
	for i in line.size() - 1:
		out += line[i].distance_to(line[i + 1])
	return out


static func _strokes(figure: Figure) -> Array[Dictionary]:
	match figure:
		Figure.WALK:
			return _walk()
		Figure.PAW:
			return _paw()
		Figure.BOAT:
			return _boat()
	return _devil()


## Somebody with a phone, and the dog who is taking them for a walk.
static func _walk() -> Array[Dictionary]:
	return [
		_round(WHITE, Vector2(-0.62, 0.52), Vector2(0.13, 0.14)),
		_line(SKY, [-0.62, 0.38, -0.6, -0.08]),
		_line(SKY, [-0.62, 0.38, -0.7, 0.14, -0.86, 0.2]),
		_line(SKY, [-0.61, 0.3, -0.36, 0.12]),
		_line(SKY, [-0.76, -0.5, -0.6, -0.08, -0.5, -0.28, -0.4, -0.5, -0.32, -0.5]),
		_line(MINT, [-0.94, 0.2, -0.94, 0.38, -0.84, 0.38, -0.84, 0.2, -0.94, 0.2]),
		_line(LEASH, [-0.36, 0.12, -0.15, 0.02, 0.1, -0.03, 0.35, 0.0, 0.55, 0.06, 0.72, 0.14]),
		_line(
			WHITE, [0.14, 0.32, 0.17, 0.14, 0.3, 0.02, 0.5, 0.03, 0.7, 0.06, 0.74, 0.34, 0.7, 0.5]
		),
		_line(
			WHITE, [0.7, 0.5, 0.82, 0.42, 0.9, 0.38, 1.02, 0.25, 0.98, 0.18, 0.84, 0.15, 0.76, -0.1]
		),
		_line(WHITE, [0.76, -0.1, 0.8, -0.5, 0.72, -0.5, 0.68, -0.16, 0.42, -0.16]),
		_line(
			WHITE,
			[0.42, -0.16, 0.34, -0.3, 0.36, -0.5, 0.28, -0.5, 0.25, -0.3, 0.27, -0.1, 0.3, 0.02]
		),
	]


static func _paw() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k: float in [1.0, 0.68, 0.36]:
		out.append(_round(PINK, Vector2(0.0, -0.2), Vector2(0.4, 0.32) * k))
	for toe: Vector2 in [
		Vector2(-0.5, 0.14), Vector2(-0.19, 0.42), Vector2(0.19, 0.42), Vector2(0.5, 0.14)
	]:
		for k: float in [1.0, 0.5]:
			out.append(_round(WHITE, toe, Vector2(0.13, 0.18) * k))
	return out


## A llagut under sail, for the town's fishermen.
static func _boat() -> Array[Dictionary]:
	var out: Array[Dictionary] = [
		_line(RED, [-0.62, -0.14, -0.48, -0.36, 0.0, -0.42, 0.46, -0.36, 0.7, -0.1, -0.62, -0.14]),
		_line(GOLD, [0.02, -0.12, 0.06, 0.5]),
		_line(WHITE, [-0.42, -0.02, 0.3, 0.72, 0.42, -0.02, -0.42, -0.02]),
		_line(WHITE, [-0.2, -0.02, 0.24, 0.5, 0.26, -0.02]),
	]
	for row in 2:
		var wave := PackedVector2Array()
		for k in 41:
			var x := -1.0 + k * 0.05
			wave.append(Vector2(x, -0.5 - 0.1 * row + 0.035 * sin(x * 14.0 + row * 1.7)))
		out.append({"color": SKY, "line": wave})
	return out


static func _devil() -> Array[Dictionary]:
	var out: Array[Dictionary] = [
		_line(
			RED,
			[
				-0.4,
				0.3,
				-0.46,
				0.08,
				-0.4,
				-0.16,
				-0.24,
				-0.38,
				0.0,
				-0.52,
				0.24,
				-0.38,
				0.4,
				-0.16,
				0.46,
				0.08,
				0.4,
				0.3,
				0.2,
				0.4,
				0.0,
				0.32,
				-0.2,
				0.4,
				-0.4,
				0.3
			]
		),
		_line(
			WHITE,
			[
				-0.27,
				-0.14,
				-0.14,
				-0.26,
				0.0,
				-0.29,
				0.14,
				-0.26,
				0.27,
				-0.14,
				0.0,
				-0.18,
				-0.27,
				-0.14
			]
		),
		_line(GOLD, [-0.07, -0.02, 0.0, -0.09, 0.07, -0.02]),
	]
	for s: float in [-1.0, 1.0]:
		out.append(
			_line(
				GOLD,
				[s * 0.24, 0.39, s * 0.46, 0.5, s * 0.52, 0.72, s * 0.62, 0.48, s * 0.42, 0.27]
			)
		)
		out.append(_line(GOLD, [s * 0.08, 0.1, s * 0.3, 0.24]))
		out.append(_round(MINT, Vector2(s * 0.2, 0.06), Vector2(0.07, 0.06)))
		out.append(_line(RED, [s * 0.46, 0.08, s * 0.6, 0.2, s * 0.44, -0.04]))
	return out


static func _line(color: Color, xy: Array[float]) -> Dictionary:
	var line := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		line.append(Vector2(xy[i], xy[i + 1]))
	return {"color": color, "line": line}


static func _round(color: Color, mid: Vector2, size: Vector2) -> Dictionary:
	var line := PackedVector2Array()
	for k in SIDES + 1:
		var a := TAU * k / SIDES
		line.append(mid + Vector2(cos(a), sin(a)) * size)
	return {"color": color, "line": line}
