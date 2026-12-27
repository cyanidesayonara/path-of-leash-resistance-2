class_name Yards
extends RefCounted
## What is inside a block, a storey up behind its houses: a garden, a workshop
## under a tiled roof, a terrace with skylights or one with the washing out, each
## behind its own wall. Seen from above, zoomed out (V) and in the films.

const PLOT := Vector2(6.4, 9.0)  # m, about
const UNEVEN := 0.45  # of a plot, how far a wall is off an even row
const WALL := Vector2(0.2, 1.3)  # m thick, m tall
const SHOP := Vector2(2.6, 1.3)  # m, a workshop's walls, and its roof over them
const LIGHT := Vector3(1.1, 0.35, 2.6)  # m, a skylight
const FRAME := 0.25  # m, round its glass
const LINE := 1.7  # m up, the washing
const TRUNK := 0.16  # m
const TREE := Vector2(1.1, 1.9)  # m, a crown's radius
const GREEN := HouseMesh.Part.GREEN


## The yard from `lo` to `hi` (world x and z), its floor at `y`.
static func fill(m: HouseMesh, b: Solid, lo: Vector2, hi: Vector2, y: float) -> void:
	var x := _cuts(lo.x, hi.x, PLOT.x, [b.id, "x"])
	var z := _cuts(lo.y, hi.y, PLOT.y, [b.id, "z"])
	for i in x.size() - 1:
		for j in z.size() - 1:
			var plot := Rect2(x[i], z[j], x[i + 1] - x[i], z[j + 1] - z[j])
			var key := [b.id, i, j]
			m.number(absi(hash(key)) % 97)
			_walls(m, plot, y, i > 0, j > 0)
			var what := Houses.roll(key, 71)
			if what < 0.5:
				_garden(m, plot, y, key)
			elif what < 0.68:
				_workshop(m, plot, y)
			elif what < 0.84:
				_skylights(m, plot, y)
			else:
				_washing(m, plot, y, key)


## From `lo` to `hi` in pieces of about `each`, no two quite as wide.
static func _cuts(lo: float, hi: float, each: float, key: Array) -> PackedFloat64Array:
	var n := maxi(1, roundi((hi - lo) / each))
	var out := PackedFloat64Array([lo])
	for i in range(1, n):
		var aside := (Houses.roll(key + [i], 70) - 0.5) * UNEVEN
		out.append(lo + (hi - lo) * (i + aside) / n)
	out.append(hi)
	return out


static func _walls(m: HouseMesh, r: Rect2, y: float, west: bool, north: bool) -> void:
	var mid := r.get_center()
	var up := y + WALL.y * 0.5
	if west:
		var along := Vector3(WALL.x, WALL.y, r.size.y)
		m.box(r.position.x, up, mid.y, along, HouseMesh.Part.BLANK)
	if north:
		var along := Vector3(r.size.x, WALL.y, WALL.x)
		m.box(mid.x, up, r.position.y, along, HouseMesh.Part.BLANK)


static func _garden(m: HouseMesh, r: Rect2, y: float, key: Array) -> void:
	var bed := r.grow(-0.5)
	m.lay(bed, y + 0.05, GREEN)
	var trees := 1 + int(Houses.roll(key, 72) * 2.99)
	for k in trees:
		var most := minf(TREE.y, minf(bed.size.x, bed.size.y) * 0.5)
		if most < TREE.x:
			return
		var wide := lerpf(TREE.x, most, Houses.roll(key, 73 + k))
		var room := bed.grow(-wide * 0.8)
		var at := (
			room.position
			+ room.size * Vector2(Houses.roll(key, 76 + k), (k + Houses.roll(key, 79 + k)) / trees)
		)
		var tall := wide * 1.3
		m.box(at.x, y + tall * 0.5, at.y, Vector3(TRUNK, tall, TRUNK), HouseMesh.Part.DARK)
		m.ball(Vector3(at.x, y + tall + wide * 0.5, at.y), Vector3(wide, wide * 0.8, wide), GREEN)


static func _workshop(m: HouseMesh, r: Rect2, y: float) -> void:
	var house := r.grow_individual(-0.1, -0.1, -0.1, -r.size.y * 0.3)
	var mid := house.get_center()
	var size := Vector3(house.size.x, SHOP.x, house.size.y)
	m.box(mid.x, y + SHOP.x * 0.5, mid.y, size, HouseMesh.Part.BLANK)
	m.pitched(house, y + SHOP.x, SHOP.y)


static func _skylights(m: HouseMesh, r: Rect2, y: float) -> void:
	var mid := r.get_center()
	for i: float in [-1.0, 1.0]:
		for j: float in [-1.0, 1.0]:
			var at := mid + Vector2(i * r.size.x * 0.22, j * r.size.y * 0.22)
			m.box(at.x, y + LIGHT.y * 0.5, at.y, LIGHT, HouseMesh.Part.PALE)
			var pane := Vector2(LIGHT.x, LIGHT.z) - Vector2.ONE * FRAME
			m.lay(Rect2(at - pane * 0.5, pane), y + LIGHT.y + 0.02, HouseMesh.Part.DARK)


static func _washing(m: HouseMesh, r: Rect2, y: float, key: Array) -> void:
	var rows := 3
	for k in rows:
		var z := r.position.y + r.size.y * (k + 1.0) / (rows + 1.0)
		var x0 := r.position.x + 0.8
		var x1 := r.end.x - 0.8
		for x: float in [x0, x1]:
			m.box(x, y + LINE * 0.5, z, Vector3(0.06, LINE, 0.06), HouseMesh.Part.DARK)
		var x := x0 + 0.3
		var n := 0
		while x < x1 - 0.9:
			var wide := lerpf(0.5, 1.3, Houses.roll(key + [k, n], 81))
			var drop := lerpf(0.6, 1.2, Houses.roll(key + [k, n], 82))
			var part := HouseMesh.Part.CLOTH if n % 2 == 0 else HouseMesh.Part.PALE
			m.hung(Vector3(x, y + LINE, z), Vector2(wide, drop), part)
			x += wide + 0.15
			n += 1
