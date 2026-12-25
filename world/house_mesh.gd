class_name HouseMesh
extends RefCounted
## A building's row of houses (world/houses.gd) as one mesh in one material:
## walls the facade shader paints, blank party walls where one house stands
## over the next, roofs, and what people keep on them.
##
## Every vertex says what it is part of: UV is (the house's own number, m over
## the foot), UV2 is (wall colour + 16 x shutter colour, Part + 16 x pattern).

enum Part { FRONT, BLANK, TERRACE, TILES, DARK, PALE }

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

var _st := SurfaceTool.new()
var _foot := 0.0
var _origin := Vector3.ZERO
var _code := 0.0
var _pattern := 0
var _seed := 0.0
var _long := true


static func build(b: Solid, style: BarriStyle) -> ArrayMesh:
	var made := HouseMesh.new()
	made._build(b, style)
	return made._st.commit()


func _build(b: Solid, style: BarriStyle) -> void:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_origin = b.center
	_foot = Houses.foot(b)
	var h := style.houses
	var rows := h.rows(b, style)
	for of in rows:
		_row(b, h, of)
	if rows.size() > 1:  # the courtyard, a storey up: the shops run in under it
		_long = true
		var y := _foot + h.storey
		var yard: Array[Vector3] = [
			_p(rows[2].far, y, rows[0].far),
			_p(rows[3].near, y, rows[0].far),
			_p(rows[3].near, y, rows[1].near),
			_p(rows[2].far, y, rows[1].near),
		]
		_quad(yard, Vector3.UP, Part.TERRACE)


func _row(b: Solid, h: Houses, of: Houses.Row) -> void:
	_long = of.along_x
	var near := of.near
	var far := of.far
	var low := b.bottom()
	var row := of.houses
	for i in row.size():
		var one := row[i]
		_code = float(one.wall + 16 * one.shutter)
		_pattern = one.pattern
		_seed = float(one.number) + float(absi(b.id.hash()) % 89)
		var top := h.top_of(b, one)
		var body := top - (h.storey if one.roof == "attic" else 0.0)
		_wall(one.lo, one.hi, near, low, body, false)
		_wall(one.lo, one.hi, far, low, body, true)
		for end: int in [-1, 1]:
			var beside := i + end
			var at := one.lo if end < 0 else one.hi
			if beside < 0 or beside >= row.size():
				var part := Part.BLANK if of.inside else Part.FRONT
				_side(near, far, at, low, body, end > 0, part)
				continue
			var next := h.top_of(b, row[beside])
			if row[beside].roof == "attic":
				next -= h.storey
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


## A point: `a` along the row, `d` across it.
func _p(a: float, y: float, d: float) -> Vector3:
	return (Vector3(a, y, d) if _long else Vector3(d, y, a)) - _origin


func _wall(lo: float, hi: float, d: float, y0: float, y1: float, back: bool) -> void:
	var n := _p(0.0, 0.0, 1.0 if back else -1.0) - _p(0.0, 0.0, 0.0)
	_quad([_p(lo, y0, d), _p(hi, y0, d), _p(hi, y1, d), _p(lo, y1, d)], n, Part.FRONT)


func _side(d0: float, d1: float, a: float, y0: float, y1: float, end: bool, part: Part) -> void:
	var n := _p(1.0 if end else -1.0, 0.0, 0.0) - _p(0.0, 0.0, 0.0)
	_quad([_p(a, y0, d0), _p(a, y0, d1), _p(a, y1, d1), _p(a, y1, d0)], n, part)


func _terrace(one: Houses.House, near: float, far: float, y: float) -> void:
	_quad(
		[_p(one.lo, y, near), _p(one.hi, y, near), _p(one.hi, y, far), _p(one.lo, y, far)],
		Vector3.UP,
		Part.TERRACE
	)
	var a := (one.lo + one.hi) * 0.5
	var d := (near + far) * 0.5
	var wide := one.hi - one.lo
	var tall := y + PARAPET * 0.5
	for s: float in [-1.0, 1.0]:
		var edge := near + THICK * 0.5 if s < 0.0 else far - THICK * 0.5
		_box(a, tall, edge, Vector3(wide, PARAPET, THICK), Part.BLANK)
		_box(a, y + PARAPET, edge, Vector3(wide, 0.09, THICK + 0.12), Part.PALE)
		var gable := one.lo + THICK * 0.5 if s < 0.0 else one.hi - THICK * 0.5
		_box(gable, tall, d, Vector3(THICK, PARAPET, far - near), Part.BLANK)


func _battlements(one: Houses.House, near: float, far: float, y: float) -> void:
	var up := y + MERLON.y * 0.5
	for n in int((one.hi - one.lo) / MERLON_EVERY):
		var a := one.lo + MERLON_EVERY * (n + 0.5)
		for d: float in [near + THICK * 0.5, far - THICK * 0.5]:
			_box(a, up, d, MERLON, Part.BLANK)
	for n in int((far - near) / MERLON_EVERY):
		var d := near + MERLON_EVERY * (n + 0.5)
		for a: float in [one.lo + THICK * 0.5, one.hi - THICK * 0.5]:
			_box(a, up, d, Vector3(MERLON.z, MERLON.y, MERLON.x), Part.BLANK)


func _attic(one: Houses.House, near: float, far: float, y: float, top: float) -> void:
	_wall(one.lo, one.hi, near, y, top, false)
	_wall(one.lo, one.hi, far, y, top, true)
	_side(near, far, one.lo, y, top, false, Part.BLANK)
	_side(near, far, one.hi, y, top, true, Part.BLANK)
	_quad(
		[
			_p(one.lo, top, near - 0.3),
			_p(one.hi, top, near - 0.3),
			_p(one.hi, top, far + 0.3),
			_p(one.lo, top, far + 0.3)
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
		var across := _p(0.0, half, s * rise) - _p(0.0, 0.0, 0.0)
		var quad: Array[Vector3] = [
			_p(one.lo, y - drop, edge),
			_p(one.hi, y - drop, edge),
			_p(one.hi, y + rise, d),
			_p(one.lo, y + rise, d),
		]
		_quad(quad, across.normalized(), Part.TILES)
		# the eaves' underside
		var under: Array[Vector3] = [
			_p(one.lo, y - drop - 0.02, edge),
			_p(one.hi, y - drop - 0.02, edge),
			_p(one.hi, y, d + s * half),
			_p(one.lo, y, d + s * half),
		]
		_quad(under, Vector3.DOWN, Part.PALE)
	for end: float in [-1.0, 1.0]:
		var a := one.lo if end < 0.0 else one.hi
		var n := _p(end, 0.0, 0.0) - _p(0.0, 0.0, 0.0)
		_tri(_p(a, y, near), _p(a, y, far), _p(a, y + rise, d), n, Part.BLANK)
	if Houses.roll([_seed], 11) < 0.6:
		var stack := y + rise * 0.6
		_box(lerpf(one.lo, one.hi, 0.75), stack, d + 0.8, STACK, Part.BLANK)


## The stairhead, a water tank, aerials: what a terrace collects.
func _clutter(one: Houses.House, near: float, far: float, y: float, much: float) -> void:
	var wide := one.hi - one.lo
	var deep := far - near
	if deep < 5.0:
		return
	var d := lerpf(near + 2.2, far - 2.2, Houses.roll([_seed], 12))
	if Houses.roll([_seed], 13) < 0.35 + much * 0.6:
		var a := one.lo + SHED.x * 0.5 + 0.5
		_box(a, y + SHED.y * 0.5, d, Vector3(SHED.x, SHED.y, SHED.z), Part.BLANK)
		_box(a, y + SHED.y, d, Vector3(SHED.x + 0.3, 0.12, SHED.z + 0.3), Part.PALE)
	if wide > 5.0 and Houses.roll([_seed], 14) < much:
		var a := one.hi - 1.4
		_box(a, y + 1.0 + TANK.y * 0.5, d, TANK, Part.PALE)
		_box(a, y + 0.5, d, STAND, Part.DARK)
	for k in int(Houses.roll([_seed], 15) * 3.0 * much + 0.5):
		var a := lerpf(one.lo + 0.6, one.hi - 0.6, Houses.roll([_seed, k], 16))
		var at := lerpf(near + 0.8, far - 0.8, Houses.roll([_seed, k], 17))
		_box(a, y + MAST * 0.5, at, Vector3(ROD, MAST, ROD), Part.DARK)
		for bar in 3:
			var up := y + MAST - 0.12 - 0.22 * bar
			_box(a, up, at, Vector3(1.1 - 0.25 * bar, ROD, ROD), Part.DARK)


## A box round (a, y, d), `size` along the row, up and across it.
func _box(a: float, y: float, d: float, size: Vector3, part: Part) -> void:
	var h := size * 0.5
	for s: float in [-1.0, 1.0]:
		var out := _p(0.0, 0.0, s) - _p(0.0, 0.0, 0.0)
		var z := d + s * h.z
		var front: Array[Vector3] = [
			_p(a - h.x, y - h.y, z),
			_p(a + h.x, y - h.y, z),
			_p(a + h.x, y + h.y, z),
			_p(a - h.x, y + h.y, z)
		]
		_quad(front, out, part)
		var x := a + s * h.x
		var side: Array[Vector3] = [
			_p(x, y - h.y, d - h.z),
			_p(x, y - h.y, d + h.z),
			_p(x, y + h.y, d + h.z),
			_p(x, y + h.y, d - h.z)
		]
		_quad(side, _p(s, 0.0, 0.0) - _p(0.0, 0.0, 0.0), part)
	var lid: Array[Vector3] = [
		_p(a - h.x, y + h.y, d - h.z),
		_p(a + h.x, y + h.y, d - h.z),
		_p(a + h.x, y + h.y, d + h.z),
		_p(a - h.x, y + h.y, d + h.z),
	]
	_quad(lid, Vector3.UP, part)


func _quad(q: Array[Vector3], n: Vector3, part: Part) -> void:
	_tri(q[0], q[1], q[2], n, part)
	_tri(q[0], q[2], q[3], n, part)


## Wound to face `n`, whichever way round its corners came.
func _tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, part: Part) -> void:
	var flip := (b - a).cross(c - a).dot(n) > 0.0
	for v: Vector3 in [a, c, b] if flip else [a, b, c]:
		_st.set_normal(n)
		_st.set_uv(Vector2(_seed, v.y + _origin.y - _foot))
		_st.set_uv2(Vector2(_code, float(part + 16 * _pattern)))
		_st.add_vertex(v)
