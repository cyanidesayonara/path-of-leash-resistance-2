class_name StreetMap
extends RefCounted
## A barri from above for the HUD (docs/specs/hud-wayfinding.md): a picture of its
## streets, the square or street a spot is in, and the way from one spot to another.
## Made once from the layout, and read by nothing in the sim.

const PX := 2.0  # pixels to a m of the picture
const CELL := 1.0  # m, of the grid the way is found on
const CLIMB := 0.75  # m between two cells: a flight of stairs, and no wall
const LOW := 0.35  # m: what is no higher is walked over
const ROOF := 8.0  # m: a floor as high over another is its roof
const HEAD := 1.2  # m: what starts over this is walked under
const POST := 0.6  # m, half of what is too small to walk a line round
const WALL := 0.5  # m round a wall that is closed: no cell of a thin one is missed
const NEAR := 30  # cells round a goal to look for open ground in
const STEP := 0.5  # m, along a look from one turn to another
const WALK_MOST := 220.0  # m either way along a street from its anchor
const WIDE_MOST := 30.0  # m from a street's anchor to its houses
const SIDE := 1.0  # m: who walks by the wall is in the street
const LANE := 60.0  # m2, paving that is no square
const SIGHT := 20.0  # m round a sight
const NEAREST := 42.0  # m from a place, off every street
const OPEN_SEA := 60.0  # m
const BEND_EVERY := 2.0  # m along a bent wall
const CROWN := 1.7  # m, a tree

const BACK := Color("#b9b09d")
const STREET := Color("#f1e9d8")
const ROAD := Color("#cfc9bd")
const EARTH := Color("#e6d2a4")
const GREEN := Color("#a9c48a")
const TREE := Color("#86ab6c")
const HOUSE := Color("#a3988a")
const SEA := Color("#8fc3d8")

var picture: ImageTexture
var bounds := Rect2()
var places: Array[Place] = []
var _way := AStarGrid2D.new()
var _wide := 0
var _floors := PackedFloat32Array()
var _walls := PackedByteArray()  # 1 where a house stands


## A square, a street or a sight, and where it is.
class Place:
	enum Kind { SQUARE, STREET, SIGHT }

	var label := ""
	var kind := Kind.SQUARE
	var at := Vector2.ZERO
	var box := Rect2()

	func has(p: Vector2) -> bool:
		if kind == Kind.SIGHT:
			return p.distance_to(at) < SIGHT
		return box.has_point(p)


static func of(layout: Layout) -> StreetMap:
	var out := StreetMap.new()
	out.bounds = layout.world_bounds
	out._find_ground(layout)
	out._find_places(layout)
	return out


## The square or street that `p` is in. `last` holds until `p` is out of it, where two
## streets cross; a square always wins, and off every street the nearest place does.
func label_at(p: Vector3, last := "") -> String:
	var at := Vector2(p.x, p.z)
	var found := ""
	for place in places:
		if not place.has(at):
			continue
		if place.kind == Place.Kind.SQUARE:
			return place.label
		if place.label == last:
			return last
		if found == "":
			found = place.label
	if found != "":
		return found
	var best := NEAREST
	for place in places:
		var gap := place.at.distance_to(at)
		if gap < best:
			best = gap
			found = place.label
	return found


## The way from `from` to `to` along the streets, turn by turn (x and z), and from as
## near as one can walk straight on.
func way(from: Vector3, to: Vector3) -> PackedVector2Array:
	var a := _open_by(from)
	var b := _open_by(to)
	if a.x < 0 or b.x < 0:
		return PackedVector2Array()
	var cells := _way.get_id_path(a, b, true)
	var out := PackedVector2Array([Vector2(from.x, from.z)])
	var i := 0
	while i < cells.size() - 1:
		var k := i + 1
		while k + 1 < cells.size() and clear(_mid(cells[i]), _mid(cells[k + 1])):
			k += 1
		out.append(_mid(cells[k]))
		i = k
	out.append(Vector2(to.x, to.z))  # up on a wall or out in the water, the last bit too
	return out


## What is left of `line` for who is at `p`: empty when that is more than `off` m from it.
static func left_of(line: PackedVector2Array, p: Vector2, off: float) -> PackedVector2Array:
	var best := off
	var at := -1
	for i in range(1, line.size()):
		var near := Geometry2D.get_closest_point_to_segment(p, line[i - 1], line[i])
		var gap := near.distance_to(p)
		if gap <= best:
			best = gap
			at = i
	if at < 0:
		return PackedVector2Array()
	var out := PackedVector2Array([p])
	out.append_array(line.slice(at))
	return out


static func long(line: PackedVector2Array) -> float:
	var sum := 0.0
	for i in range(1, line.size()):
		sum += line[i - 1].distance_to(line[i])
	return sum


func is_open(p: Vector2) -> bool:
	var c := _cell(p)
	return _way.is_in_boundsv(c) and not _way.is_point_solid(c)


func _cell(p: Vector2) -> Vector2i:
	return Vector2i(((p - bounds.position) / CELL).floor())


func _mid(c: Vector2i) -> Vector2:
	return bounds.position + (Vector2(c) + Vector2(0.5, 0.5)) * CELL


func clear(a: Vector2, b: Vector2) -> bool:
	var many := ceili(a.distance_to(b) / STEP)
	for i in range(1, many):
		if not is_open(a.lerp(b, float(i) / many)):
			return false
	return true


## The open cell nearest to `p`, x -1 for none about.
func _open_by(p: Vector3) -> Vector2i:
	var mid := _cell(Vector2(p.x, p.z))
	var best := Vector2i(-1, -1)
	for reach in NEAR:
		var gap := INF
		for dx in range(-reach, reach + 1):
			for dz in range(-reach, reach + 1):
				if maxi(absi(dx), absi(dz)) != reach:
					continue
				var c := mid + Vector2i(dx, dz)
				if not _way.is_in_boundsv(c) or _way.is_point_solid(c):
					continue
				var far := _mid(c).distance_to(Vector2(p.x, p.z))
				if far < gap:
					gap = far
					best = c
		if best.x >= 0:
			return best
	return best


func _find_ground(layout: Layout) -> void:
	_wide = ceili(bounds.size.x / CELL)
	var deep := ceili(bounds.size.y / CELL)
	_way.region = Rect2i(0, 0, _wide, deep)
	_way.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_way.update()
	_way.fill_solid_region(_way.region)
	_floors.resize(_wide * deep)
	_floors.fill(-INF)
	_walls.resize(_wide * deep)
	var style := GreyboxBuilder.load_style(layout)
	var sheet := Image.create_empty(
		ceili(bounds.size.x * PX), ceili(bounds.size.y * PX), false, Image.FORMAT_RGBA8
	)
	sheet.fill(BACK)
	var ground: Array[Solid] = []
	ground.assign(layout.solids.filter(_is_ground))
	ground.sort_custom(func(a: Solid, b: Solid) -> bool: return a.top() < b.top())
	for s in ground:
		for c in _cells_of(s, 0.0):
			var d := _mid(c) - Vector2(s.center.x, s.center.z)
			var lx := d.x * s.cos_yaw - d.y * s.sin_yaw
			var lz := d.x * s.sin_yaw + d.y * s.cos_yaw
			var i := c.y * _wide + c.x
			var y := s.top_at(lx, lz)
			if _floors[i] == -INF or y < _floors[i] + ROOF:
				_floors[i] = maxf(_floors[i], y)
	ground.assign(layout.drawn().filter(_is_ground))
	ground.sort_custom(func(a: Solid, b: Solid) -> bool: return a.top() < b.top())
	for s in ground:
		if s.id.begins_with(BeachDressing.SEA):  # it goes on along the shore
			var long_x := s.half.x > s.half.z
			var more := Vector2(OPEN_SEA, 0.0) if long_x else Vector2(0.0, OPEN_SEA)
			var box := GroundMesh.rect_of(s)
			_paint(sheet, _corners(Rect2(box.position - more, box.size + more * 2.0)), SEA)
	for s in ground:
		_paint(sheet, _outline(s), _color_of(s, style))
	for s in layout.drawn():
		if s.kind.id == "tree":
			_paint(sheet, _round(Vector2(s.center.x, s.center.z), CROWN), TREE)
	for s in layout.drawn():
		if s.kind.id == "building":
			_paint(sheet, _outline(s), HOUSE)
	picture = ImageTexture.create_from_image(sheet)
	_open_up(deep)
	for s in layout.solids:
		if _in_the_way(s):
			for c in _cells_of(s, WALL):
				var i := c.y * _wide + c.x
				if s.bottom() < _floors[i] + HEAD and s.top() > _floors[i] + LOW:
					_way.set_point_solid(c)
					_walls[i] = int(s.kind.id == "building")
	_close_off(deep, layout.anchors.values())


## Every cell with a floor, but for the edge of a drop.
func _open_up(deep: int) -> void:
	for z in deep:
		for x in _wide:
			var y := _floors[z * _wide + x]
			if y == -INF:
				continue
			var right := _floors[z * _wide + x + 1] if x + 1 < _wide else -INF
			var down := _floors[(z + 1) * _wide + x] if z + 1 < deep else -INF
			var drop := (
				(right > -INF and absf(right - y) > CLIMB)
				or (down > -INF and absf(down - y) > CLIMB)
			)
			_way.set_point_solid(Vector2i(x, z), drop)


## Leaves only the piece of ground that most of the walks' anchors are on: no way ends in
## a yard with no gate or in a fountain.
func _close_off(deep: int, anchors: Array[Vector3]) -> void:
	var piece := PackedInt32Array()
	piece.resize(_wide * deep)
	var many := 0
	for from in piece.size():
		if piece[from] != 0 or _way.is_point_solid(_cell_at(from)):
			continue
		many += 1
		piece[from] = many
		var reached := PackedInt32Array([from])
		var k := 0
		while k < reached.size():
			var c := _cell_at(reached[k])
			k += 1
			for by: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n := c + by
				var i := n.y * _wide + n.x
				if _way.is_in_boundsv(n) and piece[i] == 0 and not _way.is_point_solid(n):
					piece[i] = many
					reached.append(i)
	var said := PackedInt32Array()
	said.resize(many + 1)
	for a in anchors:
		var c := _cell(Vector2(a.x, a.z))
		if _way.is_in_boundsv(c):
			said[piece[c.y * _wide + c.x]] += 1
	said[0] = 0
	var best := Array(said).find(Array(said).max())
	for i in piece.size():
		if piece[i] != best:
			_way.set_point_solid(_cell_at(i))


func _cell_at(i: int) -> Vector2i:
	@warning_ignore("integer_division")
	return Vector2i(i % _wide, i / _wide)


static func _is_ground(s: Solid) -> bool:
	return s.kind.shape == KindRecord.Shape.GROUND


static func _in_the_way(s: Solid) -> bool:
	if _is_ground(s) or not s.kind.is_solid():
		return false
	return s.bend == null and maxf(s.half.x, s.half.z) > POST


static func _color_of(s: Solid, style: BarriStyle) -> Color:
	if s.id.begins_with(BeachDressing.SEA) or s.kind.id.contains("water"):
		return SEA
	if s.kind.id == "road":
		return ROAD
	var paving := style.paving_of(s.id)
	if paving.kind in ["saulo", "litter"]:
		return GREEN if paving.kind == "litter" or GroundBits.is_lawn(paving.color) else EARTH
	return EARTH if s.id.begins_with(BeachDressing.SAND) else STREET


## The cells whose middle is over `s`, or no more than `by` m beside it.
func _cells_of(s: Solid, by: float) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var reach := Vector2(
		absf(s.cos_yaw) * s.half.x + absf(s.sin_yaw) * s.half.z + by,
		absf(s.sin_yaw) * s.half.x + absf(s.cos_yaw) * s.half.z + by
	)
	var mid := Vector2(s.center.x, s.center.z)
	var lo := _cell(mid - reach).max(Vector2i.ZERO)
	var hi := _cell(mid + reach).min(_way.region.size - Vector2i.ONE)
	for z in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var d := _mid(Vector2i(x, z)) - mid
			var lx := d.x * s.cos_yaw - d.y * s.sin_yaw
			var lz := d.x * s.sin_yaw + d.y * s.cos_yaw
			if absf(lx) <= s.half.x + by and absf(lz) <= s.half.z + by:
				out.append(Vector2i(x, z))
	return out


## Round the foot of `s` as it is drawn, in world x and z.
static func _outline(s: Solid) -> PackedVector2Array:
	var turned := Basis(Vector3.UP, s.yaw)
	var out := PackedVector2Array()
	var corners: Array[Vector2] = [
		Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)
	]
	for k in 4:
		var from := Vector3(corners[k].x * s.half.x, 0.0, corners[k].y * s.half.z)
		var to := Vector3(corners[k + 1].x * s.half.x, 0.0, corners[k + 1].y * s.half.z)
		var many := 1 if s.bend == null else maxi(1, ceili(from.distance_to(to) / BEND_EVERY))
		for i in many:
			var p := s.center + turned * from.lerp(to, float(i) / many)
			if s.bend != null:
				p = s.bend.carry(p)
			out.append(Vector2(p.x, p.z))
	return out


static func _corners(box: Rect2) -> PackedVector2Array:
	var far := box.end
	var at := box.position
	return PackedVector2Array([at, Vector2(far.x, at.y), far, Vector2(at.x, far.y)])


static func _round(mid: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 10:
		out.append(mid + Vector2.from_angle(TAU * k / 10.0) * r)
	return out


## Fills a shape with a color, a row at a time.
func _paint(sheet: Image, shape: PackedVector2Array, color: Color) -> void:
	var pts := PackedVector2Array()
	var top := INF
	var low := -INF
	for p in shape:
		var q := (p - bounds.position) * PX
		pts.append(q)
		top = minf(top, q.y)
		low = maxf(low, q.y)
	for y in range(maxi(0, floori(top)), mini(sheet.get_height(), ceili(low))):
		var line := y + 0.5
		var cuts := PackedFloat32Array()
		for i in pts.size():
			var a := pts[i]
			var b := pts[(i + 1) % pts.size()]
			if (a.y <= line) != (b.y <= line):
				cuts.append(a.x + (b.x - a.x) * (line - a.y) / (b.y - a.y))
		cuts.sort()
		for i in range(0, cuts.size() - 1, 2):
			var x0 := clampi(roundi(cuts[i]), 0, sheet.get_width())
			var x1 := clampi(roundi(cuts[i + 1]), 0, sheet.get_width())
			if x1 > x0:
				sheet.fill_rect(Rect2i(x0, y, x1 - x0, 1), color)


func _find_places(layout: Layout) -> void:
	for p in PlaceLabels.places_of(layout):
		var place := Place.new()
		var pos: Vector3 = p["pos"]
		var square: bool = p["is_plaza"]
		place.label = p["label"]
		place.at = Vector2(pos.x, pos.z)
		if square and not PlaceLabels.is_square(place.label):
			place.kind = Place.Kind.SIGHT
		elif square:
			place.box = _square_at(layout, place.at)
		else:
			place.kind = Place.Kind.STREET
			place.box = _street_at(place.at)
		places.append(place)
	# a square before the street that runs into it, and a narrow street before a wide
	places.sort_custom(
		func(a: Place, b: Place) -> bool:
			if a.kind != b.kind:
				return a.kind < b.kind
			return a.box.get_area() < b.box.get_area()
	)


## The paving a square's anchor lies on.
func _square_at(layout: Layout, at: Vector2) -> Rect2:
	var best := Rect2()
	for s in layout.drawn():
		if s.kind.shape != KindRecord.Shape.GROUND or s.kind.id == "road":
			continue
		var box := GroundMesh.rect_of(s)
		if box.has_point(at) and box.get_area() > maxf(LANE, best.get_area()):
			best = box
	var most := Rect2(at, Vector2.ZERO).grow(WIDE_MOST)
	return most if best.get_area() == 0.0 else best.intersection(most.grow(WIDE_MOST))


## Between its houses, and as far along as none stands in it.
func _street_at(at: Vector2) -> Rect2:
	var across := Vector2(_to_wall(at, Vector2.LEFT), _to_wall(at, Vector2.RIGHT))
	var along := Vector2(_to_wall(at, Vector2.UP), _to_wall(at, Vector2.DOWN))
	var runs_x := along.x + along.y < across.x + across.y
	if runs_x:
		across = Vector2(
			_to_wall(at, Vector2.LEFT, WALK_MOST), _to_wall(at, Vector2.RIGHT, WALK_MOST)
		)
	else:
		along = Vector2(_to_wall(at, Vector2.UP, WALK_MOST), _to_wall(at, Vector2.DOWN, WALK_MOST))
	var box := Rect2(
		at - Vector2(across.x, along.x), Vector2(across.x + across.y, along.x + along.y)
	)
	return box.grow(SIDE)


func _to_wall(from: Vector2, way_out: Vector2, most := WIDE_MOST) -> float:
	var gone := 0.0
	while gone < most:
		var c := _cell(from + way_out * (gone + CELL))
		if not _way.is_in_boundsv(c) or _walls[c.y * _wide + c.x] == 1:
			break
		gone += CELL
	return gone
