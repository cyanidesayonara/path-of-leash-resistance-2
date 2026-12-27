class_name BentBlock
extends RefCounted
## What a body or a leash meets of a block along a street that bends (Bend):
## boxes, as everything in the sim is. A wall that bends is a slab for each of its
## pieces, laid along it as it stands, and the block between its walls fills in
## behind.

const SLAB := 0.8  # m, a wall's slab, inward
const BEHIND := 0.4  # m from the walls to the fill between them
const THIN := 0.5  # m, less than this of a fill is left out


## `whole` in pieces.
static func pieces(whole: Solid, bend: Bend) -> Array[Solid]:
	var out: Array[Solid] = []
	if not bend.along_x():
		_fill(whole, out, bend, false)
	if not (bend.north.is_empty() and bend.south.is_empty()):
		_fill(whole, out, bend, true)
	for x: bool in [false, true]:
		_walls(whole, out, bend, x, true)
		_walls(whole, out, bend, x, false)
	return out


## The paving of a street that bends, as wide as it wanders: what is too much lies
## under the houses.
static func floor_of(whole: Solid, bend: Bend) -> Array[Solid]:
	var most := bend.most()
	var half := whole.half + Vector3(most.x, 0.0, most.y)
	return [Solid.make("%s~0" % whole.id, whole.kind, whole.district, whole.center, half)]


## How far a line comes in, `way` the direction that is inward.
static func _reach(line: PackedVector2Array, way: float) -> float:
	if line.is_empty():
		return 0.0
	var far := 0.0
	for p in line:
		far = maxf(far, p.y * way)
	return far + BEHIND


## The block between its walls: a box for each piece of those to the west and the
## east, as far as the others let it; or `along_x`, the other way about.
static func _fill(whole: Solid, out: Array[Solid], bend: Bend, along_x: bool) -> void:
	var r := bend.rect
	var low := bend.north if along_x else bend.west
	var high := bend.south if along_x else bend.east
	var from := r.position.x + _reach(bend.west, 1.0)
	var to := r.end.x - _reach(bend.east, -1.0)
	var near := r.position.y
	var far := r.end.y
	if not along_x:
		from = r.position.y + _reach(bend.north, 1.0)
		to = r.end.y - _reach(bend.south, -1.0)
		near = r.position.x
		far = r.end.x
	if to - from < THIN:
		return
	var cuts := Bend.breaks(low, high, from, to)
	for i in range(1, cuts.size()):
		var a := cuts[i - 1]
		var b := cuts[i] - Bend.STEP
		var c0 := (
			near + maxf(Bend.at(low, a), Bend.at(low, b)) + (0.0 if low.is_empty() else BEHIND)
		)
		var c1 := (
			far + minf(Bend.at(high, a), Bend.at(high, b)) - (0.0 if high.is_empty() else BEHIND)
		)
		if c1 - c0 < THIN:
			continue
		var mid := Vector2((c0 + c1) * 0.5, (cuts[i - 1] + cuts[i]) * 0.5)
		var half := Vector2((c1 - c0) * 0.5, (cuts[i] - cuts[i - 1]) * 0.5)
		if along_x:
			mid = Vector2(mid.y, mid.x)
			half = Vector2(half.y, half.x)
		var id := "%s~%d" % [whole.id, out.size()]
		var at := Vector3(mid.x, whole.center.y, mid.y)
		var size := Vector3(half.x, whole.half.y, half.y)
		out.append(Solid.make(id, whole.kind, whole.district, at, size))


## How far the corner of a side is along it from where the layout has it.
static func _corner(bend: Bend, along_x: bool, first: bool, low: bool) -> float:
	if along_x:
		var z := bend.rect.position.y if first else bend.rect.end.y - Bend.STEP
		return Bend.at(bend.west if low else bend.east, z)
	var x := bend.rect.position.x if first else bend.rect.end.x - Bend.STEP
	return Bend.at(bend.north if low else bend.south, x)


## The slabs of one side: the north or the south one (`along_x`), or the west or
## the east one, whichever of the two is `first`. A straight one too, where it
## closes the end of one that bends.
static func _walls(whole: Solid, out: Array[Solid], bend: Bend, along_x: bool, first: bool) -> void:
	var line := bend.west if first else bend.east
	var r := bend.rect
	var side := r.position.x if first else r.end.x
	var span := Vector2(r.position.y, r.end.y)
	if along_x:
		line = bend.north if first else bend.south
		side = r.position.y if first else r.end.y
		span = Vector2(r.position.x, r.end.x)
	var straight := bend.west.is_empty() and bend.east.is_empty()
	if not along_x:
		straight = bend.north.is_empty() and bend.south.is_empty()
	if line.is_empty() and straight:
		return  # the fill comes out to it, all along
	var inward := 1.0 if first else -1.0
	var cuts := Bend.breaks(line, PackedVector2Array(), span.x, span.y)
	# The other two streets move its corners, and what is between them slides along
	# with them, as Bend.off has it.
	var start := _corner(bend, along_x, first, true)
	var more := (_corner(bend, along_x, first, false) - start) / (span.y - span.x)
	for i in range(1, cuts.size()):
		var a := cuts[i - 1]
		var b := cuts[i]
		var from := Bend.at(line, a)
		var to := Bend.at(line, b - Bend.STEP)
		a += start + more * (a - span.x)
		b += start + more * (b - span.x)
		# The first and the last go as far as the corner, and no part of them past it.
		var past := (to - from) / (b - a) * inward * SLAB
		if i == 1:
			a += maxf(past, 0.0)
		if i == cuts.size() - 1:
			b += minf(past, 0.0)
		var p := Vector2(a, side + from) if along_x else Vector2(side + from, a)
		var q := Vector2(b, side + to) if along_x else Vector2(side + to, b)
		var id := "%s~%d" % [whole.id, out.size()]
		var half := Vector2(whole.half.y, SLAB * 0.5)
		var slab := Solid.along(id, whole.kind, whole.district, p, q, whole.bottom(), half)
		var way := (q - p).normalized()
		var into := Vector2(-way.y, way.x) if along_x else Vector2(way.y, -way.x)
		slab.center += Vector3(into.x, 0.0, into.y) * inward * SLAB * 0.5
		out.append(slab)
