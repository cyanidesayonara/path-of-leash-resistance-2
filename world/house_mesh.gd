class_name HouseMesh
extends RefCounted
## A building's row of houses (world/houses.gd) as one mesh in one material:
## walls the facade shader paints, blank party walls where one house stands
## over the next, roofs, and what people keep on them.
##
## Every vertex says what it is part of: UV is (the house's own number, m over
## the foot), UV2 is (wall colour + 16 x shutter colour, Part + 16 x pattern).
## Where the front ends inside a bay, its number there has the share of the bay
## that is lost added, times LOST (taken off, at the front's high end), so the
## shop in it is made to fit.

enum Part {
	FRONT, BLANK, TERRACE, TILES, DARK, PALE, CLOTH, SIGN, TOWER, DOME, GREEN, GLAZED, CERAMIC
}

const PARAPET := 0.95  # m
const THICK := 0.22  # m, a parapet
const INSET := 1.7  # m, an attic stands back from the street
const RIDGE := 2.4  # m, the most a tiled roof rises
const PITCH := 0.42
const EAVES := 0.35  # m
const SHED := Vector3(2.4, 2.3, 2.8)  # a stairhead
const TANK := Vector3(1.3, 1.0, 1.3)
const STAND := Vector3(0.9, 1.0, 0.9)  # under it
const STACK := Vector3(0.6, 1.8, 0.6)  # a chimney
const MAST := 2.6  # m, an aerial
const MERLON := Vector3(1.1, 0.8, 0.5)  # along the wall, up, across it
const MERLON_EVERY := 2.2  # m
const ROD := 0.05
const ROUND := 0.6  # m, a corner: a leash laid round the box is 0.25 m off it
const LOST := 0.4
const BALL := Vector2i(8, 4)  # faces round, and up
const COPING := Vector2(0.12, 0.16)  # m up, and out past the parapet in all

var _verts := PackedVector3Array()
var _norms := PackedVector3Array()
var _uvs := PackedVector2Array()
var _uv2s := PackedVector2Array()
var _foot := 0.0
var _origin := Vector3.ZERO
var _bend: Bend = null
var _code := 0.0
var _pattern := 0
var _seed := 0.0
var _long := true
var _rhythm := 3.2
var _cut: Array[float] = [0.0, 0.0, 0.0, 0.0]  # m off each corner


static func build(b: Solid, style: BarriStyle) -> ArrayMesh:
	var made := HouseMesh.new()
	made._build(b, style)
	var out := ArrayMesh.new()
	if not made._verts.is_empty():
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = made._verts
		arrays[Mesh.ARRAY_NORMAL] = made._norms
		arrays[Mesh.ARRAY_TEX_UV] = made._uvs
		arrays[Mesh.ARRAY_TEX_UV2] = made._uv2s
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


## m, where its ground floor stands, and the number of the house being built.
func foot() -> float:
	return _foot


func own() -> float:
	return _seed


## The number a house's rolls are made with.
static func own_of(b: Solid, one: Houses.House) -> float:
	return float(one.number) + float(absi(b.id.hash()) % 89)


func _build(b: Solid, style: BarriStyle) -> void:
	_origin = b.center
	_bend = b.bend
	_foot = Houses.foot(b)
	var h := style.houses
	h.rhythm = style.bay_width
	_rhythm = style.bay_width
	var rows := h.rows(b, style)
	for of in rows:
		_row(b, style, of, rows)
	if rows.size() > 1:  # the courtyard, a storey up: the shops run in under it
		_long = true
		var y := _foot + h.storey
		var cuts := PackedFloat64Array([rows[0].far, rows[1].near])
		if _bend != null:
			cuts = _bend.turns(false, cuts[0], cuts[1])
		for i in range(1, cuts.size()):
			_floor(rows[2].far, rows[3].near, cuts[i - 1], cuts[i], y)
		var lo := Vector2(rows[2].far, rows[0].far)
		Yards.fill(self, b, lo, Vector2(rows[3].near, rows[1].near), y)


func _row(b: Solid, style: BarriStyle, of: Houses.Row, rows: Array[Houses.Row]) -> void:
	var h := style.houses
	_long = of.along_x
	var shops := style.ground_floor != "farm"
	var low := b.bottom()
	var row := of.houses
	for i in row.size():
		var one := row[i]
		_code = float(one.wall + 16 * one.shutter)
		_pattern = one.pattern
		_seed = own_of(b, one)
		var top := h.top_of(b, one)
		var body := top - (h.storey if one.roof == "attic" else 0.0)
		if one.landmark:  # its wall in quarter meters, for its rows of windows
			_code += 256.0 * floorf((body - _foot) * 4.0)
		var near := of.near + one.back
		var far := of.far - one.back
		_cut_corners(rows, of, i)
		_wall(one.lo + _cut[0], one.hi - _cut[1], near, low, body, false)
		_wall(one.lo + _cut[2], one.hi - _cut[3], far, low, body, true)
		for k in 4:
			if _cut[k] > 0.0:
				HouseCorner.wall(self, corner(one, near, far, k), low, body)
				if Houses.roll([_seed, k], 51) < one.kind.towers:
					HouseCorner.tower(self, corner(one, near, far, k), _foot + h.storey, top)
		HouseRelief.front(self, h, one, near, false, body, shops)
		HouseRelief.front(self, h, one, far, true, body, shops)
		for end: int in [-1, 1]:
			var beside := i + end
			var at := one.lo if end < 0 else one.hi
			if beside < 0 or beside >= row.size():
				var bare := of.inside or WallArt.painted(b, style, of, end)
				var part := Part.BLANK if bare else Part.FRONT
				var k := 0 if end < 0 else 1
				_side(near + _cut[k], far - _cut[k + 2], at, low, body, end > 0, part)
				continue
			var next := h.top_of(b, row[beside])
			if row[beside].roof == "attic":
				next -= h.storey
			var behind := row[beside].back - one.back
			if behind > 0.01:  # its cheeks, where the next one stands back
				_side(near, near + behind, at, low, body, end > 0, Part.BLANK)
				_side(far - behind, far, at, low, body, end > 0, Part.BLANK)
			if next < body - 0.01:
				_side(near, far, at, next, body, end > 0, Part.BLANK)
		match one.roof:
			"tiled":
				_tiles(one, near, far, body)
			"battlements":
				_terrace(one, near, far, body)
				_battlements(one, near, far, body + PARAPET)
			"attic":
				_terrace(one, near, far, body)
				_attic(one, near + INSET, far - INSET, body, top)
				_clutter(one, near + INSET, far - INSET, top, h.clutter)
			_:
				_terrace(one, near, far, body)
				_clutter(one, near, far, body, h.clutter)


## Which corners of house `i` are the building's own, and so rounded.
func _cut_corners(rows: Array[Houses.Row], of: Houses.Row, i: int) -> void:
	_cut = [0.0, 0.0, 0.0, 0.0]
	var one := of.houses[i]
	if of.inside or one.landmark:
		return
	for k in 4:
		var ends := i == 0 if k % 2 == 0 else i == of.houses.size() - 1
		var out := rows.size() == 1 or (k < 2) == (of == rows[0])  # of a ring's
		_cut[k] = ROUND if ends and out else 0.0


## m cut off the front at `far` or near, at its low and its high end.
func cut(far: bool) -> Vector2:
	return Vector2(_cut[2], _cut[3]) if far else Vector2(_cut[0], _cut[1])


## The corner `k` of a house: low and high along the near side, then the far.
static func corner(one: Houses.House, near: float, far: float, k: int) -> HouseCorner:
	var low := k % 2 == 0
	return HouseCorner.new(
		Vector2(one.lo if low else one.hi, near if k < 2 else far),
		Vector2(1.0 if low else -1.0, 1.0 if k < 2 else -1.0)
	)


## A point: `a` along the row, `d` across it.
func p(a: float, y: float, d: float) -> Vector3:
	var at := Vector3(a, y, d) if _long else Vector3(d, y, a)
	return (at if _bend == null else _bend.carry(at)) - _origin


## A front from `lo` to `hi` in walls of (from, to, mark): a bay that it ends
## inside is one of its own, marked with the share of the bay that is lost.
func _bays(lo: float, hi: float) -> Array[Vector3]:
	var first := lo / _rhythm - floorf(lo / _rhythm + 0.001)
	var last := ceilf(hi / _rhythm - 0.001) - hi / _rhythm
	var from := lo + (1.0 - first) * _rhythm if first > 0.002 else lo
	var to := hi - (1.0 - last) * _rhythm if last > 0.002 else hi
	if from > to + 0.01:  # all inside one bay
		return [Vector3(lo, hi, LOST * (first if first > last else -last))]
	var out: Array[Vector3] = []
	if from > lo:
		out.append(Vector3(lo, from, LOST * first))
	if to > from + 0.01:
		out.append(Vector3(from, to, 0.0))
	if to < hi:
		out.append(Vector3(to, hi, -LOST * last))
	return out


func _wall(lo: float, hi: float, d: float, y0: float, y1: float, back: bool) -> void:
	var n := p(0.0, 0.0, 1.0 if back else -1.0) - p(0.0, 0.0, 0.0)
	for w in _bays(lo, hi):
		quad([p(w.x, y0, d), p(w.y, y0, d), p(w.y, y1, d), p(w.x, y1, d)], n, Part.FRONT, w.z)


func _side(d0: float, d1: float, a: float, y0: float, y1: float, end: bool, part: Part) -> void:
	var n := p(1.0 if end else -1.0, 0.0, 0.0) - p(0.0, 0.0, 0.0)
	var walls: Array[Vector3] = [Vector3(d0, d1, 0.0)]
	for w in _bays(d0, d1) if part == Part.FRONT else walls:
		quad([p(a, y0, w.x), p(a, y0, w.y), p(a, y1, w.y), p(a, y1, w.x)], n, part, w.z)


func _terrace(one: Houses.House, near: float, far: float, y: float) -> void:
	var c := _cut
	# a strip along each front as short as its corners leave it, and the rest
	var n := near + maxf(c[0], c[1])
	var f := far - maxf(c[2], c[3])
	_floor(one.lo + c[0], one.hi - c[1], near, n, y)
	_floor(one.lo, one.hi, n, f, y)
	_floor(one.lo + c[2], one.hi - c[3], f, far, y)
	var tall := y + PARAPET * 0.5
	for s: float in [-1.0, 1.0]:
		var off := cut(s > 0.0)
		var edge := near + THICK * 0.5 if s < 0.0 else far - THICK * 0.5
		var a := (one.lo + off.x + one.hi - off.y) * 0.5
		var wide := one.hi - one.lo - off.x - off.y
		box(a, tall, edge, Vector3(wide, PARAPET, THICK), Part.BLANK)
		_coping(a, y + PARAPET, edge, wide)
		var at := 0 if s < 0.0 else 1
		var gable := one.lo + THICK * 0.5 if s < 0.0 else one.hi - THICK * 0.5
		var deep := Vector3(THICK, PARAPET, far - near - c[at] - c[at + 2])
		box(gable, tall, (near + c[at] + far - c[at + 2]) * 0.5, deep, Part.BLANK)
	for k in 4:
		if c[k] > 0.0:
			HouseCorner.parapet(self, corner(one, near, far, k), y, y + PARAPET)


func _floor(a0: float, a1: float, d0: float, d1: float, y: float) -> void:
	if d1 - d0 > 0.01:
		quad([p(a0, y, d0), p(a1, y, d0), p(a1, y, d1), p(a0, y, d1)], Vector3.UP, Part.TERRACE)


## The stone along a parapet, round at its top rather than a slab.
func _coping(a: float, y: float, d: float, wide: float) -> void:
	var h := (THICK + COPING.y) * 0.5
	var side := PackedVector2Array(
		[
			Vector2(-h, 0.0),
			Vector2(-h, COPING.x * 0.45),
			Vector2(-h * 0.45, COPING.x),
			Vector2(h * 0.45, COPING.x),
			Vector2(h, COPING.x * 0.45),
			Vector2(h, 0.0),
		]
	)
	for k in side.size() - 1:
		var u := side[k]
		var v := side[k + 1]
		var n := p(0.0, v.x - u.x, u.y - v.y) - p(0.0, 0.0, 0.0)
		var face: Array[Vector3] = [
			p(a - wide * 0.5, y + u.y, d + u.x),
			p(a + wide * 0.5, y + u.y, d + u.x),
			p(a + wide * 0.5, y + v.y, d + v.x),
			p(a - wide * 0.5, y + v.y, d + v.x),
		]
		quad(face, n.normalized(), Part.PALE)


func _battlements(one: Houses.House, near: float, far: float, y: float) -> void:
	var up := y + MERLON.y * 0.5
	for n in int((one.hi - one.lo) / MERLON_EVERY):
		var a := one.lo + MERLON_EVERY * (n + 0.5)
		for d: float in [near + THICK * 0.5, far - THICK * 0.5]:
			box(a, up, d, MERLON, Part.BLANK)
	for n in int((far - near) / MERLON_EVERY):
		var d := near + MERLON_EVERY * (n + 0.5)
		for a: float in [one.lo + THICK * 0.5, one.hi - THICK * 0.5]:
			box(a, up, d, Vector3(MERLON.z, MERLON.y, MERLON.x), Part.BLANK)


func _attic(one: Houses.House, near: float, far: float, y: float, top: float) -> void:
	_wall(one.lo, one.hi, near, y, top, false)
	_wall(one.lo, one.hi, far, y, top, true)
	_side(near, far, one.lo, y, top, false, Part.BLANK)
	_side(near, far, one.hi, y, top, true, Part.BLANK)
	quad(
		[
			p(one.lo, top, near - 0.3),
			p(one.hi, top, near - 0.3),
			p(one.hi, top, far + 0.3),
			p(one.lo, top, far + 0.3)
		],
		Vector3.UP,
		Part.TERRACE
	)


func _tiles(one: Houses.House, near: float, far: float, y: float) -> void:
	var half := (far - near) * 0.5
	var d := (near + far) * 0.5
	var rise := minf(half * PITCH, RIDGE)
	var drop := rise / half * EAVES
	for s: float in [-1.0, 1.0]:
		var edge := d + s * (half + EAVES)
		var across := p(0.0, half, s * rise) - p(0.0, 0.0, 0.0)
		var slope: Array[Vector3] = [
			p(one.lo, y - drop, edge),
			p(one.hi, y - drop, edge),
			p(one.hi, y + rise, d),
			p(one.lo, y + rise, d),
		]
		quad(slope, across.normalized(), Part.TILES)
		# the eaves' underside
		var under: Array[Vector3] = [
			p(one.lo, y - drop - 0.02, edge),
			p(one.hi, y - drop - 0.02, edge),
			p(one.hi, y, d + s * half),
			p(one.lo, y, d + s * half),
		]
		quad(under, Vector3.DOWN, Part.PALE)
	for end: float in [-1.0, 1.0]:
		var a := one.lo if end < 0.0 else one.hi
		var n := p(end, 0.0, 0.0) - p(0.0, 0.0, 0.0)
		_tri(p(a, y, near), p(a, y, far), p(a, y + rise, d), n, Part.BLANK)
	if Houses.roll([_seed], 11) < 0.6:
		var stack := y + rise * 0.6
		box(lerpf(one.lo, one.hi, 0.75), stack, d + 0.8, STACK, Part.BLANK)


## The stairhead, a water tank, aerials: what a terrace collects.
func _clutter(one: Houses.House, near: float, far: float, y: float, much: float) -> void:
	var wide := one.hi - one.lo
	var deep := far - near
	if deep < 5.0:
		return
	var d := lerpf(near + 2.2, far - 2.2, Houses.roll([_seed], 12))
	if Houses.roll([_seed], 13) < 0.35 + much * 0.6:
		var a := one.lo + SHED.x * 0.5 + 0.5
		box(a, y + SHED.y * 0.5, d, Vector3(SHED.x, SHED.y, SHED.z), Part.BLANK)
		box(a, y + SHED.y, d, Vector3(SHED.x + 0.3, 0.12, SHED.z + 0.3), Part.PALE)
	if wide > 5.0 and Houses.roll([_seed], 14) < much:
		var a := one.hi - 1.4
		box(a, y + 1.0 + TANK.y * 0.5, d, TANK, Part.PALE)
		box(a, y + 0.5, d, STAND, Part.DARK)
	for k in int(Houses.roll([_seed], 15) * 3.0 * much + 0.5):
		var a := lerpf(one.lo + 0.6, one.hi - 0.6, Houses.roll([_seed, k], 16))
		var at := lerpf(near + 0.8, far - 0.8, Houses.roll([_seed, k], 17))
		box(a, y + MAST * 0.5, at, Vector3(ROD, MAST, ROD), Part.DARK)
		for bar in 3:
			var up := y + MAST - 0.12 - 0.22 * bar
			box(a, up, at, Vector3(1.1 - 0.25 * bar, ROD, ROD), Part.DARK)


## Whose it is from here on, for what is no house of a row.
func number(n: int) -> void:
	_seed = float(n)


## The ground `r` (world x and z), at `y`.
func lay(r: Rect2, y: float, part: Part) -> void:
	var at: Array[Vector3] = [
		p(r.position.x, y, r.position.y),
		p(r.end.x, y, r.position.y),
		p(r.end.x, y, r.end.y),
		p(r.position.x, y, r.end.y),
	]
	quad(at, Vector3.UP, part)


## Something that hangs from a line at `at`, `size` wide and long, from both sides.
func hung(at: Vector3, size: Vector2, part: Part) -> void:
	var sheet: Array[Vector3] = [
		p(at.x, at.y, at.z),
		p(at.x + size.x, at.y, at.z),
		p(at.x + size.x, at.y - size.y, at.z),
		p(at.x, at.y - size.y, at.z),
	]
	quad(sheet, Vector3.BACK, part)
	quad(sheet, Vector3.FORWARD, part)


## A tiled roof over `r`, its ridge the long way, `rise` over `y`.
func pitched(r: Rect2, y: float, rise: float) -> void:
	var c := r.get_center()
	var ends: Array[Vector3] = [p(c.x, y + rise, r.position.y), p(c.x, y + rise, r.end.y)]
	for s: float in [-1.0, 1.0]:
		var x := c.x + s * (r.size.x * 0.5 + 0.2)
		var slope: Array[Vector3] = [
			ends[0], ends[1], p(x, y - 0.1, r.end.y), p(x, y - 0.1, r.position.y)
		]
		quad(slope, Vector3(s * rise, r.size.x * 0.5, 0.0).normalized(), Part.TILES)
		var z := r.position.y if s < 0.0 else r.end.y
		var west := p(r.position.x, y, z)
		_tri(west, p(r.end.x, y, z), ends[0 if s < 0.0 else 1], Vector3(0.0, 0.0, s), Part.BLANK)


## A round thing of `size` round `at` (world), low in faces: a tree's crown.
func ball(at: Vector3, size: Vector3, part: Part) -> void:
	var mid := p(at.x, at.y, at.z)
	for j in BALL.y:
		for i in BALL.x:
			var q: Array[Vector3] = []
			var n: Array[Vector3] = []
			for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var a := TAU * (i + k.x) / BALL.x
				var up := PI * ((j + k.y) / float(BALL.y) - 0.5)
				var out := Vector3(cos(a) * cos(up), sin(up), sin(a) * cos(up))
				n.append(out)
				q.append(mid + out * size)
			bent(q, n, part)


## A box round (a, y, d), `size` along the row, up and across it.
func box(a: float, y: float, d: float, size: Vector3, part: Part) -> void:
	var h := size * 0.5
	for s: float in [-1.0, 1.0]:
		var out := p(0.0, 0.0, s) - p(0.0, 0.0, 0.0)
		var z := d + s * h.z
		var front: Array[Vector3] = [
			p(a - h.x, y - h.y, z),
			p(a + h.x, y - h.y, z),
			p(a + h.x, y + h.y, z),
			p(a - h.x, y + h.y, z)
		]
		quad(front, out, part)
		var x := a + s * h.x
		var side: Array[Vector3] = [
			p(x, y - h.y, d - h.z),
			p(x, y - h.y, d + h.z),
			p(x, y + h.y, d + h.z),
			p(x, y + h.y, d - h.z)
		]
		quad(side, p(s, 0.0, 0.0) - p(0.0, 0.0, 0.0), part)
	var lid: Array[Vector3] = [
		p(a - h.x, y + h.y, d - h.z),
		p(a + h.x, y + h.y, d - h.z),
		p(a + h.x, y + h.y, d + h.z),
		p(a - h.x, y + h.y, d + h.z),
	]
	quad(lid, Vector3.UP, part)


## A bent face, each corner with its own normal; `u` is where it lies round a
## tower, 0 to 1, which its windows are painted by.
func bent(q: Array[Vector3], n: Array[Vector3], part: Part, u := Vector2.ZERO) -> void:
	var uv2 := Vector2(_code, float(part + 16 * _pattern))
	var y_off := _origin.y - _foot
	var ux := _seed + 0.8 * (u.x - 0.5)
	var uy := _seed + 0.8 * (u.y - 0.5)
	var flip := (q[1] - q[0]).cross(q[2] - q[0]).dot(n[0] + n[2]) > 0.0
	if flip:
		_push_v(q[0], n[0], Vector2(ux, q[0].y + y_off), uv2)
		_push_v(q[2], n[2], Vector2(uy, q[2].y + y_off), uv2)
		_push_v(q[1], n[1], Vector2(uy, q[1].y + y_off), uv2)
		_push_v(q[0], n[0], Vector2(ux, q[0].y + y_off), uv2)
		_push_v(q[3], n[3], Vector2(ux, q[3].y + y_off), uv2)
		_push_v(q[2], n[2], Vector2(uy, q[2].y + y_off), uv2)
	else:
		_push_v(q[0], n[0], Vector2(ux, q[0].y + y_off), uv2)
		_push_v(q[1], n[1], Vector2(uy, q[1].y + y_off), uv2)
		_push_v(q[2], n[2], Vector2(uy, q[2].y + y_off), uv2)
		_push_v(q[0], n[0], Vector2(ux, q[0].y + y_off), uv2)
		_push_v(q[2], n[2], Vector2(uy, q[2].y + y_off), uv2)
		_push_v(q[3], n[3], Vector2(ux, q[3].y + y_off), uv2)


## A face with a picture on it, from its low near corner round: UV is then where
## on it, across (round the house's number, as a tower's is) and up, plus `mark`.
func painted(q: Array[Vector3], n: Vector3, part: Part, mark := 0.0) -> void:
	var uv2 := Vector2(_code, float(part + 16 * _pattern))
	var u0 := Vector2(_seed - 0.4, mark)
	var u1 := Vector2(_seed + 0.4, mark)
	var u2 := Vector2(_seed + 0.4, mark + 1.0)
	var u3 := Vector2(_seed - 0.4, mark + 1.0)
	var flip := (q[1] - q[0]).cross(q[2] - q[0]).dot(n) > 0.0
	if flip:
		_push_v(q[0], n, u0, uv2)
		_push_v(q[2], n, u2, uv2)
		_push_v(q[1], n, u1, uv2)
		_push_v(q[0], n, u0, uv2)
		_push_v(q[3], n, u3, uv2)
		_push_v(q[2], n, u2, uv2)
	else:
		_push_v(q[0], n, u0, uv2)
		_push_v(q[1], n, u1, uv2)
		_push_v(q[2], n, u2, uv2)
		_push_v(q[0], n, u0, uv2)
		_push_v(q[2], n, u2, uv2)
		_push_v(q[3], n, u3, uv2)


func quad(q: Array[Vector3], n: Vector3, part: Part, mark := 0.0) -> void:
	_tri(q[0], q[1], q[2], n, part, mark)
	_tri(q[0], q[2], q[3], n, part, mark)


## Wound to face `n`, whichever way round its corners came.
func _tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, part: Part, mark := 0.0) -> void:
	var way := (b - a).cross(c - a)
	var flip := way.dot(n) > 0.0
	if _bend != null:  # the way it faces where the street has turned
		var turned := way.normalized() * (1.0 if flip else -1.0)
		n = turned if turned.dot(n) > 0.7 else n
	var u := _seed + mark
	var y_off := _origin.y - _foot
	var uv2 := Vector2(_code, float(part + 16 * _pattern))
	_push_v(a, n, Vector2(u, a.y + y_off), uv2)
	if flip:
		_push_v(c, n, Vector2(u, c.y + y_off), uv2)
		_push_v(b, n, Vector2(u, b.y + y_off), uv2)
	else:
		_push_v(b, n, Vector2(u, b.y + y_off), uv2)
		_push_v(c, n, Vector2(u, c.y + y_off), uv2)


func _push_v(v: Vector3, n: Vector3, uv: Vector2, uv2: Vector2) -> void:
	_verts.append(v)
	_norms.append(n)
	_uvs.append(uv)
	_uv2s.append(uv2)
