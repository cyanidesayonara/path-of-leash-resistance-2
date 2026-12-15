class_name BotNav
extends RefCounted
## Paths for a mission bot's dog (backlog T13): A* over a grid of cells a
## body can stand in, on the layout's solids. Cells are judged lazily and
## kept, so a big barri costs only the cells a search touches.

const CELL := 0.5  # m
## The dog's radius plus room for her human dragged behind her.
const CLEAR := 0.55  # m
## A body this tall stands in a cell: what blocks the human blocks the path.
const BODY_HEIGHT := 1.6  # m
const MAX_EXPAND := 60000

var grid: SolidGrid
var ground_y := 0.0
var _origin := Vector2.ZERO
var _w := 0
var _h := 0
var _open := PackedByteArray()  # 0 unknown, 1 open, 2 blocked
## The search's open set: a binary heap of costs and cells.
var _heap_f := PackedFloat64Array()
var _heap_c := PackedInt32Array()


func _init(layout: Layout, p_grid: SolidGrid) -> void:
	grid = p_grid
	ground_y = layout.ground_y
	var b := layout.world_bounds
	_origin = b.position
	_w = ceili(b.size.x / CELL) + 1
	_h = ceili(b.size.y / CELL) + 1
	_open.resize(_w * _h)


## Whether a body can stand at p, judged at the floor under it.
func open_at(p: Vector3) -> bool:
	var c := _cell(p)
	return c >= 0 and _is_open(c)


## Waypoints from a to b, b last; empty when no path was found.
func path(a: Vector3, b: Vector3) -> PackedVector3Array:
	var start := _nearest_open(_cell(a))
	var goal := _nearest_open(_cell(b))
	var out := PackedVector3Array()
	if start < 0 or goal < 0:
		return out
	var came := {}
	var cost := {start: 0.0}
	_heap_f.clear()
	_heap_c.clear()
	_push(_h_cost(start, goal), start)
	var expanded := 0
	var found := false
	while not _heap_c.is_empty() and expanded < MAX_EXPAND:
		var cur := _pop()
		if cur == goal:
			found = true
			break
		expanded += 1
		var cx := cur % _w
		@warning_ignore("integer_division")
		var cz := cur / _w
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				if dx == 0 and dz == 0:
					continue
				var nx := cx + dx
				var nz := cz + dz
				if nx < 0 or nz < 0 or nx >= _w or nz >= _h:
					continue
				var n := nz * _w + nx
				if not _is_open(n):
					continue
				if (
					dx != 0
					and dz != 0
					and (not _is_open(cz * _w + nx) or not _is_open(nz * _w + cx))
				):
					continue
				var c: float = cost[cur] + (1.4142 if dx != 0 and dz != 0 else 1.0)
				if not cost.has(n) or c < cost[n]:
					cost[n] = c
					came[n] = cur
					_push(c + _h_cost(n, goal), n)
	if not found:
		return out
	var cells: Array[int] = [goal]
	while cells[-1] != start:
		cells.append(came[cells[-1]])
	cells.reverse()
	for i in range(1, cells.size()):
		out.append(_center(cells[i]))
	if out.is_empty() or b.distance_to(out[-1]) > CELL:
		out.append(b)
	return out


func _h_cost(a: int, b: int) -> float:
	var dx := absi(a % _w - b % _w)
	@warning_ignore("integer_division")
	var dz := absi(a / _w - b / _w)
	return maxi(dx, dz) + 0.4142 * mini(dx, dz)


func _cell(p: Vector3) -> int:
	var x := floori((p.x - _origin.x) / CELL)
	var z := floori((p.z - _origin.y) / CELL)
	if x < 0 or z < 0 or x >= _w or z >= _h:
		return -1
	return z * _w + x


func _center(c: int) -> Vector3:
	@warning_ignore("integer_division")
	var z := c / _w
	var p := Vector3(_origin.x + (c % _w + 0.5) * CELL, ground_y, _origin.y + (z + 0.5) * CELL)
	p.y = Collide.floor_near(grid, Vector3(p.x, ground_y + 50.0, p.z), ground_y)
	return p


func _is_open(c: int) -> bool:
	if _open[c] == 0:
		var p := _center(c)
		var pushed := Collide.push_out_near(grid, p, CLEAR, BODY_HEIGHT)
		_open[c] = 1 if pushed.is_equal_approx(p) else 2
	return _open[c] == 1


## The open cell nearest c, searched outward a few rings; -1 if none.
func _nearest_open(c: int) -> int:
	if c < 0:
		return -1
	if _is_open(c):
		return c
	var cx := c % _w
	@warning_ignore("integer_division")
	var cz := c / _w
	for ring in range(1, 8):
		for dz in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dz)) != ring:
					continue
				var nx := cx + dx
				var nz := cz + dz
				if nx < 0 or nz < 0 or nx >= _w or nz >= _h:
					continue
				if _is_open(nz * _w + nx):
					return nz * _w + nx
	return -1


func _push(f: float, c: int) -> void:
	_heap_f.append(f)
	_heap_c.append(c)
	var i := _heap_f.size() - 1
	while i > 0:
		@warning_ignore("integer_division")
		var up := (i - 1) / 2
		if _heap_f[up] <= _heap_f[i]:
			break
		_swap(i, up)
		i = up


func _pop() -> int:
	var top := _heap_c[0]
	var last := _heap_f.size() - 1
	_swap(0, last)
	_heap_f.resize(last)
	_heap_c.resize(last)
	var i := 0
	while true:
		var l := i * 2 + 1
		var r := l + 1
		var m := i
		if l < last and _heap_f[l] < _heap_f[m]:
			m = l
		if r < last and _heap_f[r] < _heap_f[m]:
			m = r
		if m == i:
			break
		_swap(i, m)
		i = m
	return top


func _swap(a: int, b: int) -> void:
	var f := _heap_f[a]
	_heap_f[a] = _heap_f[b]
	_heap_f[b] = f
	var c := _heap_c[a]
	_heap_c[a] = _heap_c[b]
	_heap_c[b] = c
