class_name SolidGrid
extends RefCounted
## The layout's solids by where they stand, for Collide: a body tests the
## solids near it, not every solid in the barri. Built once per world;
## solids never move. A query returns solid indices in ascending order, the
## order of the full list, and leaves out only solids that cannot touch the
## query's square, so Collide's answers are bit for bit the full list's.

## Cell edge in meters: a body's query touches one to four cells.
const CELL := 4.0
## Footprints grow by this much, so rounding never leaves out a solid that
## just touches.
const PAD := 0.01
const QUERY_WRAP := 1 << 30

var solids: Array[Solid] = []
## The sea beside them, where there is one to swim in; null elsewhere.
var sea: SwimSea
## True when any ground solid has a non-zero slope (Collide.slide_near fast path).
var has_slopes := false
## What the ground floor covers (x, z). A house of floors has no street round
## it: past this there is nothing to stand on (keep_in).
var floor_area := Rect2()
## Per solid: 1 where it blocks bodies (not ground, and solid to bodies).
var blocker := PackedByteArray()
## Per solid: 1 where it is ground, which gives bodies their floor.
var ground := PackedByteArray()
## Per solid: 1 where it is a sloped ground surface (Solid.slope_axis != 0).
var sloped := PackedByteArray()
var top := PackedFloat64Array()
var bottom := PackedFloat64Array()
## Per solid: its footprint's box on the ground plane, min and max (x, z).
var lo := PackedVector2Array()
var hi := PackedVector2Array()

var _cells: Dictionary[Vector2i, PackedInt32Array] = {}
## The query that last marked each solid, so a solid in two cells is listed once.
var _mark := PackedInt32Array()
var _query := 0


func _init(p_solids: Array[Solid] = []) -> void:
	solids = p_solids
	var n := solids.size()
	blocker.resize(n)
	ground.resize(n)
	sloped.resize(n)
	top.resize(n)
	bottom.resize(n)
	lo.resize(n)
	hi.resize(n)
	_mark.resize(n)
	_mark.fill(0)
	for i in n:
		var s := solids[i]
		var is_ground := s.kind.shape == KindRecord.Shape.GROUND
		ground[i] = 1 if is_ground else 0
		var is_sloped := is_ground and s.slope_axis != 0
		sloped[i] = 1 if is_sloped else 0
		if is_sloped:
			has_slopes = true
		if is_ground and s.kind.id != "deck":
			var span := Rect2(
				s.center.x - s.half.x, s.center.z - s.half.z, s.half.x * 2, s.half.z * 2
			)
			floor_area = span if floor_area.size == Vector2.ZERO else floor_area.merge(span)
		blocker[i] = 1 if not is_ground and s.kind.is_solid() else 0
		top[i] = s.top()
		bottom[i] = s.bottom()
		var c := absf(s.cos_yaw)
		var sn := absf(s.sin_yaw)
		var ex := c * s.half.x + sn * s.half.z
		var ez := sn * s.half.x + c * s.half.z
		if s.kind.shape == KindRecord.Shape.POLE:
			ex = maxf(ex, s.radius())
			ez = maxf(ez, s.radius())
		lo[i] = Vector2(s.center.x - ex - PAD, s.center.z - ez - PAD)
		hi[i] = Vector2(s.center.x + ex + PAD, s.center.z + ez + PAD)
		for cx in range(_cell(lo[i].x), _cell(hi[i].x) + 1):
			for cz in range(_cell(lo[i].y), _cell(hi[i].y) + 1):
				var key := Vector2i(cx, cz)
				if not _cells.has(key):
					_cells[key] = PackedInt32Array()
				_cells[key].append(i)


## A body in a house of floors, kept over its ground floor; anywhere else,
## where it is.
func keep_in(p: Vector3, radius: float) -> Vector3:
	if not has_slopes:
		return p
	var area := floor_area.grow(-radius)
	p.x = clampf(p.x, area.position.x, area.end.x)
	p.z = clampf(p.z, area.position.y, area.end.y)
	return p


## Into `out`: the solids whose footprint, grown by `reach`, overlaps the
## square of half-size `half` round (x, z), in ascending order.
func near(x: float, z: float, half: float, reach: float, out: PackedInt32Array) -> void:
	out.clear()
	_query += 1
	if _query >= QUERY_WRAP:
		# _mark holds 32 bits: start the count again before it would overflow.
		_mark.fill(0)
		_query = 1
	var r := half + reach
	for cx in range(_cell(x - r), _cell(x + r) + 1):
		for cz in range(_cell(z - r), _cell(z + r) + 1):
			var key := Vector2i(cx, cz)
			if not _cells.has(key):
				continue
			for i in _cells[key]:
				if _mark[i] == _query:
					continue
				_mark[i] = _query
				if lo[i].x - reach > x + half or hi[i].x + reach < x - half:
					continue
				if lo[i].y - reach > z + half or hi[i].y + reach < z - half:
					continue
				out.append(i)
	out.sort()


static func _cell(v: float) -> int:
	return floori(v / CELL)
