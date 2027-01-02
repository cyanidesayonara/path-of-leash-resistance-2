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
## Neighbouring cells may differ this much in height: a flight of stairs.
const CLIMB := 0.5  # m
const TREADS := 8  # looks at the floor between two cells
## What a cell beside a blocked one costs more, where there is a hall to
## cross: hugging its columns walks her human into them.
const POST_ROOM := 1.5  # m to keep from a post, where there is room
const POST_COST := 2  # cells
const TIGHT := 1.5
## Open ground smaller than this many cells is a niche nobody walks into.
const NICHE := 60
## How far ahead she looks for an edge, and up a slide for its top.
const EDGE_STEP := 0.4  # m
const EDGE_LOOKS := 4
const SLIDE_LOOKS := 60
const OFF_SIDE := 3.0  # m
const FALL_OK := 2.9  # m
const FAR_OFF := 60.0  # m
const FAR_ON_A_FLOOR := 5.0  # m, the same in a house of floors
const BY := 15.0  # m
const BY_ON_A_FLOOR := 4.0  # m

var grid: SolidGrid
var ground_y := 0.0
var _origin := Vector2.ZERO
var _w := 0
var _h := 0
## A node is a cell as seen from above, or, `_size` further on for each deck
## down, the floor under it. 0 unknown, 1 open, 2 blocked.
var _open := PackedByteArray()
var _floor := PackedFloat32Array()
var _size := 0
var _posts := PackedByteArray()  # what a cell by a post costs more
var _decks: Array[Solid] = []  # highest first
var _levels := 1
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
	_size = _w * _h
	for s in layout.solids:
		if s.kind.id == "deck":
			_decks.append(s)
	_decks.sort_custom(func(a: Solid, c: Solid) -> bool: return a.bottom() > c.bottom())
	for s in _decks:
		_levels = maxi(_levels, 1 + _over(Vector3(s.center.x, s.bottom() - 0.1, s.center.z)).size())
	_open.resize(_size * _levels)
	_floor.resize(_size * _levels)
	_posts.resize(_size)
	if not stacked():
		for s in layout.solids:
			if s.kind.shape == KindRecord.Shape.POLE and s.half.y > 0.5:
				_mark_post(Vector2(s.center.x, s.center.z))


## Cells by a post cost more: her human cuts the corner behind her, into it.
func _mark_post(at: Vector2) -> void:
	var cells := ceili(POST_ROOM / CELL)
	var mid := Vector2i(((at - _origin) / CELL).floor())
	for dz in range(-cells, cells + 1):
		for dx in range(-cells, cells + 1):
			var c := mid + Vector2i(dx, dz)
			if c.x < 0 or c.y < 0 or c.x >= _w or c.y >= _h:
				continue
			if (Vector2(c) + Vector2(0.5, 0.5)).distance_to((at - _origin) / CELL) <= cells:
				_posts[c.y * _w + c.x] = POST_COST


## Whether a body can stand at p, judged at the floor under it.
func open_at(p: Vector3) -> bool:
	var c := _cell(p)
	return c >= 0 and _is_open(c)


## Whether nothing stands in the straight way from a to b.
func straight(a: Vector3, b: Vector3) -> bool:
	var steps := ceili(a.distance_to(b) / CELL)
	for i in steps:
		if not open_at(a.lerp(b, float(i) / steps)):
			return false
	return true


## Whether there are floors over floors here.
func stacked() -> bool:
	return _levels > 2


## Whether a body at `p` is on the floor that `to` is on, not one above or
## below it.
func same_floor(p: Vector3, to: Vector3) -> bool:
	return _over(p).size() == _over(Vector3(p.x, to.y, p.z)).size()


## Whether a few steps `way` from p go off a floor's edge or onto a slide.
func edge(p: Vector3, way: Vector2) -> bool:
	var y := p.y
	for k in range(1, EDGE_LOOKS + 1):
		var at := Vector3(p.x + way.x * EDGE_STEP * k, y, p.z + way.y * EDGE_STEP * k)
		var low := Collide.floor_near(grid, at, ground_y)
		if y - low > CLIMB or Collide.slide_near(grid, at) != Vector3.ZERO:
			return true
		y = low
	return false


## A step in a house of floors, turned along the edge when it goes off it.
func kept_on(p: Vector3, f: InputFrame) -> InputFrame:
	if not stacked() or f.move == Vector2.ZERO:
		return f
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		var way := f.move.rotated(turn)
		if not edge(p, way.normalized()):
			return InputFrame.make(way, f.buttons)
	return InputFrame.make(Vector2.ZERO, f.buttons)


func slides(p: Vector3) -> bool:
	return Collide.slide_near(grid, p) != Vector3.ZERO


## Done on a slide, she steps off its side to the floor it runs along, where
## her human is, before it drops her past that.
func off_the_slide(p: Vector3, human: Vector3) -> InputFrame:
	var down := Collide.slide_near(grid, p)
	var aside := Vector2(-down.z, down.x).normalized()
	if aside.dot(Vector2(human.x - p.x, human.z - p.z)) < 0.0:
		aside = -aside
	var low := Collide.floor_near(grid, p + Vector3(aside.x, 0.0, aside.y) * OFF_SIDE, ground_y)
	# not yet: ride on until the floor below is a step away
	return InputFrame.make(aside if p.y - low < FALL_OK else Vector2.ZERO, InputFrame.Act.SPRINT)


## The height of the floor `p` is reached from: its own, or for a place on a
## slide, the floor at the top of it.
func reached_from(p: Vector3) -> float:
	var at := p
	var y := p.y
	for _i in SLIDE_LOOKS:
		var down := Collide.slide_near(grid, at)
		if down == Vector3.ZERO:
			break
		y = at.y
		at -= down.normalized() * EDGE_STEP
		at.y = Collide.floor_near(grid, at + Vector3.UP * CLIMB, at.y)
		if at.y < y:
			break  # past its lip, onto what is under it
	return y


## Whether the rest of a human's walk comes to the floor at height y.
func comes_to(h: HumanSim, y: float) -> bool:
	for i in range(h.next, h.route.size()):
		if absf(y - h.route[i].y) <= MissionBot.STOREY:
			return true
	return false


## Whether the rest of a human's walk passes by a far-off `at`: no need to
## drag them there now.
func passes(h: HumanSim, at: Vector3) -> bool:
	var spot := Vector2(at.x, at.z)
	var off := FAR_ON_A_FLOOR if stacked() else FAR_OFF
	var near := BY_ON_A_FLOOR if stacked() else BY
	if spot.distance_to(Vector2(h.position.x, h.position.z)) < off:
		return false
	var y := reached_from(at)
	for i in range(maxi(h.next, 1), h.route.size()):
		var a := Vector2(h.route[i - 1].x, h.route[i - 1].z)
		var b := Vector2(h.route[i].x, h.route[i].z)
		if stacked() and absf(h.route[i].y - y) > MissionBot.STOREY:
			continue
		if Geometry2D.get_closest_point_to_segment(spot, a, b).distance_to(spot) < near:
			return true
	return false


## Whether p is in a niche: open, yet walled off from everywhere else.
func in_niche(p: Vector3) -> bool:
	var c := _nearest_open(_cell(p), 1)
	if c < 0:
		return true
	var seen: Dictionary[int, bool] = {c: true}
	var next: Array[int] = [c]
	while not next.is_empty() and seen.size() < NICHE:
		var cur: int = next.pop_back()
		var x := cur % _size % _w
		@warning_ignore("integer_division")
		var z := cur % _size / _w
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if x + d.x < 0 or z + d.y < 0 or x + d.x >= _w or z + d.y >= _h:
				continue
			var n := _step_to(cur, x + d.x, z + d.y)
			if n >= 0 and not seen.has(n):
				seen[n] = true
				next.append(n)
	return seen.size() < NICHE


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
		var cx := cur % _size % _w
		@warning_ignore("integer_division")
		var cz := cur % _size / _w
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				if dx == 0 and dz == 0:
					continue
				var nx := cx + dx
				var nz := cz + dz
				if nx < 0 or nz < 0 or nx >= _w or nz >= _h:
					continue
				var n := _step_to(cur, nx, nz)
				if n < 0:
					continue
				if dx != 0 and dz != 0 and (_step_to(cur, nx, cz) < 0 or _step_to(cur, cx, nz) < 0):
					continue
				var c: float = cost[cur] + (1.4142 if dx != 0 and dz != 0 else 1.0)
				if not _decks.is_empty() and _tight(n):
					c += TIGHT
				c += _posts[n % _size]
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


## The open node at (x, z) a body on node `from` can step onto, or -1.
func _step_to(from: int, x: int, z: int) -> int:
	var n := z * _w + x
	for k in _levels:
		var at := n + k * _size
		if _is_open(at) and absf(_floor[at] - _floor[from]) <= CLIMB and _climbs(from, at):
			return at
	return -1


## Whether a body walks up from one node to the next: the treads of a flight,
## yes, but not onto the side of a step higher than a body steps, which it
## walks in under.
func _climbs(from: int, to: int) -> bool:
	if _floor[to] - _floor[from] <= Collide.STEP_UP:
		return true
	var a := _center(from)
	var b := _center(to)
	var y := a.y
	for k in range(1, TREADS + 1):
		var p := a.lerp(b, k / float(TREADS))
		p.y = y
		y = Collide.floor_near(grid, p, ground_y)
	return absf(y - _floor[to]) < 0.05


func _tight(n: int) -> bool:
	for d: int in [2, -2, 2 * _w, -2 * _w]:
		var at := n % _size + d
		if at >= 0 and at < _size and not _is_open(n + d):
			return true
	return false


func _h_cost(a: int, b: int) -> float:
	a %= _size
	b %= _size
	var dx := absi(a % _w - b % _w)
	@warning_ignore("integer_division")
	var dz := absi(a / _w - b / _w)
	return maxi(dx, dz) + 0.4142 * mini(dx, dz)


## The node p is at: a level down for each deck over it.
func _cell(p: Vector3) -> int:
	var x := floori((p.x - _origin.x) / CELL)
	var z := floori((p.z - _origin.y) / CELL)
	if x < 0 or z < 0 or x >= _w or z >= _h:
		return -1
	return z * _w + x + _size * mini(_over(p).size(), _levels - 1)


func _center(node: int) -> Vector3:
	var c := node % _size
	@warning_ignore("integer_division")
	var z := c / _w
	var p := Vector3(_origin.x + (c % _w + 0.5) * CELL, ground_y, _origin.y + (z + 0.5) * CELL)
	@warning_ignore("integer_division")
	var level := node / _size
	var over: Array[Solid] = []
	if level > 0:
		over = _over(Vector3(p.x, -INF, p.z))
	level = mini(level, over.size())
	p.y = ground_y + 50.0 if level == 0 else over[level - 1].bottom() - 1.0
	p.y = Collide.floor_near(grid, p, ground_y)
	if grid.sea != null:
		p.y = grid.sea.stand(p, SwimSea.DOG_DRAUGHT)
	return p


## The decks `p` is under, highest first.
func _over(p: Vector3) -> Array[Solid]:
	var out: Array[Solid] = []
	for s in _decks:
		var off := Vector2(absf(p.x - s.center.x), absf(p.z - s.center.z))
		if p.y < s.bottom() and off.x <= s.half.x and off.y <= s.half.z:
			out.append(s)
	return out


func _is_open(node: int) -> bool:
	if _open[node] == 0:
		var p := _center(node)
		var pushed := Collide.push_out_near(grid, p, CLEAR, BODY_HEIGHT)
		pushed = pushed if grid.sea == null else grid.sea.hold(pushed, CLEAR)
		_open[node] = 1 if pushed.is_equal_approx(p) else 2
		_floor[node] = p.y
	return _open[node] == 1


## The open cell nearest c, searched outward a few rings; -1 if none.
func _nearest_open(c: int, rings := 7) -> int:
	if c < 0:
		return -1
	if _is_open(c):
		return c
	var level := c - c % _size
	var cx := c % _size % _w
	@warning_ignore("integer_division")
	var cz := c % _size / _w
	for ring in range(1, rings + 1):
		for dz in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dz)) != ring:
					continue
				var nx := cx + dx
				var nz := cz + dz
				if nx < 0 or nz < 0 or nx >= _w or nz >= _h:
					continue
				if _is_open(level + nz * _w + nx):
					return level + nz * _w + nx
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


## A dog at height `y` is a floor below her human, who will come down to her: she keeps
## under them, for the leash is too short to reach the stairs without them.
func under(y: float, h: HumanSim) -> bool:
	return stacked() and h.position.y - y > MissionBot.FELL and comes_to(h, y)
