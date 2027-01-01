class_name StreetPlaques
extends Node3D
## The names of streets and squares on the walls, where a town has them
## (docs/specs/skyline.md, Names of places): a small plaque near the corner, of
## what this town makes them of. It hangs on a clear, flat bit of the finished
## wall, never over a window or behind a pipe, and fades with its house.

## By the style's `plaque`: its board, its letters.
const MADE: Dictionary[String, Array] = {
	"marble": [Color("#cfcabd"), Color("#4d4a46")],
	"carved": [Color("#a3967e"), Color("#4f473b")],
	"tile": [Color("#ebe7da"), Color("#33609a")],
	"enamel": [Color("#26477c"), Color("#e6e2d6")],
}
const CAP := 0.1  # m, a capital of the name
const UP: Array[float] = [0.14, 0.5, 0.9, 1.4, 2.0, 2.6]  # m over the first floor, its foot
const IN := Vector2(0.7, 6.0)  # m from the corner, the nearest and the farthest it starts
const TRY := 0.15  # m, between two places that are tried
const OUT := 0.02  # m off the wall, its face
const FLAT := 0.02  # m, no more out of true than this behind it
const PROBE := 1.2  # m before the wall, from where it is felt for
const ROUND_IT := 0.08  # m of bare wall to every side
const WINDOW := 0.21  # of a bay, half of a window
const GLOSS := 0.3  # no rougher than this, it is a window
const SEEN := 35.0  # m
const SILLS := 2.2  # m, under a church's windows (catalan_facade.gdshader)
const WORKS_TIER := 4.6  # m, the least a works gives a row of windows there
const OVER_HEADS := 0.87  # m from the heads of a row to the next one's foot
const LOOK := 26.0  # m to the houses of a street, at most
const ALONG := 90.0  # m either way, to its corners

## Every plaque hung: its "label", its "house" and its own "size".
var hung: Array[Dictionary] = []
var _style: BarriStyle
var _walls: Dictionary[String, TriangleMesh] = {}
var _panes: Dictionary[String, TriangleMesh] = {}  # its windows, where they are modelled
var _in_way: Dictionary[String, Array] = {}  # AABBs of what is hung on a house


## The corner of a house, where a name may hang.
class HouseEnd:
	var house: Solid
	var at: Transform3D  # on the wall by the corner, z out of it
	var inward := 1.0  # the way along x that the wall goes from there

	func _init(p_house: Solid, p_at: Transform3D, p_inward: float) -> void:
		house = p_house
		at = p_at
		inward = signf(p_inward)


## Hangs the names of `layout` on the houses of `greybox`, as they were built.
func bind(layout: Layout, greybox: Node, fader: OcclusionFader = null) -> void:
	_style = GreyboxBuilder.load_style(layout)
	if _style.houses == null:
		return
	var drawn: Dictionary[String, MeshInstance3D] = {}
	for n in greybox.find_children("*", "MeshInstance3D", true, false):
		var id := str(n.get_meta(GreyboxBuilder.META, ""))
		if id != "" and not drawn.has(id):
			drawn[id] = n as MeshInstance3D
	var made := MADE[_style.plaque]
	var board_color: Color = made[0]
	var letter_color: Color = made[1]
	var board := Plaque.painted(board_color, 0.8)
	var letters := Plaque.painted(letter_color, 0.8)
	for squares: bool in [false, true]:  # the streets have the first choice
		for p in PlaceLabels.places_of(layout):
			var label: String = p["label"]
			var is_plaza: bool = p["is_plaza"]
			if is_plaza != squares or (is_plaza and not PlaceLabels.is_square(label)):
				continue  # a sight needs none
			var pos: Vector3 = p["pos"]
			var plate := Plaque.on_wall(label, CAP, board, letters)
			for c in corners_of(layout, _style, pos):
				if drawn.has(c.house.id):
					_hang(c, label, plate, drawn[c.house.id], fader)
	_walls.clear()
	_panes.clear()
	_in_way.clear()


func _hang(
	c: HouseEnd, label: String, plate: Plaque.Named, wall: MeshInstance3D, fader: OcclusionFader
) -> void:
	var at := _room(c, plate.size, wall)
	if not at.origin.is_finite():
		return
	var mi := MeshInstance3D.new()
	mi.name = "Plaque%d" % hung.size()
	mi.mesh = plate.mesh
	mi.transform = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = SEEN
	add_child(mi)
	_in_way[c.house.id].append(at * plate.mesh.get_aabb())
	hung.append({"label": label, "house": c.house, "size": plate.size, "at": at})
	if fader != null:
		var parts: Array[GeometryInstance3D] = [mi]
		fader.fade_with(c.house.id, parts)


## The nearest place to the corner where a plaque of `size` has bare wall, its foot
## in the middle; not finite for none.
func _room(c: HouseEnd, size: Vector2, wall: MeshInstance3D) -> Transform3D:
	var id := c.house.id
	if not _walls.has(id):
		_walls[id] = wall.mesh.generate_triangle_mesh()
		_panes[id] = _glass_of(wall.mesh)
		_in_way[id] = _dressing(wall)
	var kind: String = _style.houses.landmarks.get(id, "")
	var sculpted := LandmarkBuildings.hides_to(c.house) < c.house.top() - 0.01
	for up in UP:
		var x := IN.x
		while x < IN.y:
			var at := c.at.translated_local(Vector3(c.inward * (x + size.x * 0.5), up, 0.0))
			x += TRY
			if kind == "" and not _between_windows(at, size.x):
				continue
			var off := _flat(_walls[id], OcclusionFader.placed(wall), at, size)
			if is_nan(off) or (_panes[id] != null and _over_glass(id, wall, at, size, off)):
				continue
			at = at.translated_local(Vector3(0.0, 0.0, off + OUT))
			if not _is_hidden(at, size, id):
				return at
		if kind != "" and not sculpted:
			break  # its windows are painted, and only here is there none
	return Transform3D(Basis(), Vector3.INF)


## Whether the wall between two windows is as wide as `wide` at `at`.
func _between_windows(at: Transform3D, wide: float) -> bool:
	var bay := _style.houses.rhythm
	var along := absf(at.origin.dot(at.basis.x))
	var off := absf(fposmod(along, bay) - bay * 0.5)  # from the middle of a window
	return off > bay * WINDOW + wide * 0.5 or wide > bay * (1.0 - WINDOW * 2.0)


## How far before `at` (m along z) the wall is, if it is flat and whole behind all of
## the plaque; NAN if not.
static func _flat(wall: TriangleMesh, placed: Transform3D, at: Transform3D, size: Vector2) -> float:
	var to := placed.affine_inverse()
	var way := to.basis * -at.basis.z
	var half := size.x * 0.5 + ROUND_IT
	var least := INF
	var most := -INF
	for i in 7:
		for y: float in [-ROUND_IT, size.y * 0.5, size.y + ROUND_IT]:
			var from := to * (at * Vector3(lerpf(-half, half, i / 6.0), y, PROBE))
			var hit := wall.intersect_ray(from, way)
			if hit.is_empty():
				return NAN
			var found: Vector3 = hit["position"]
			var off := PROBE - from.distance_to(found)
			least = minf(least, off)
			most = maxf(most, off)
			if most - least > FLAT or off < -PROBE:
				return NAN
	return most


## Whether a window is as near as the wall, `off` before `at`, behind any of the plaque.
func _over_glass(
	id: String, wall: MeshInstance3D, at: Transform3D, size: Vector2, off: float
) -> bool:
	var to := OcclusionFader.placed(wall).affine_inverse()
	for i in 7:
		for y: float in [0.0, 0.5, 1.0]:
			var from := to * (at * Vector3(size.x * (i / 6.0 - 0.5), size.y * y, PROBE))
			var hit := _panes[id].intersect_ray(from, to.basis * -at.basis.z)
			if not hit.is_empty():
				var found: Vector3 = hit["position"]
				if PROBE - from.distance_to(found) > off - FLAT:
					return true
	return false


## The windows of a sculpted building alone, or null.
static func _glass_of(mesh: Mesh) -> TriangleMesh:
	var panes := ArrayMesh.new()
	for i in mesh.get_surface_count():
		var mat := mesh.surface_get_material(i) as BaseMaterial3D
		if mat != null and mat.roughness <= GLOSS:
			panes.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(i))
	return panes.generate_triangle_mesh() if panes.get_surface_count() > 0 else null


func _is_hidden(at: Transform3D, size: Vector2, id: String) -> bool:
	var box := at * AABB(Vector3(-size.x * 0.5, 0.0, -0.02), Vector3(size.x, size.y, 0.5))
	return _in_way[id].any(func(b: AABB) -> bool: return b.intersects(box))


## The boxes of what hangs on the house: balconies, signs, pots.
static func _dressing(wall: MeshInstance3D) -> Array[AABB]:
	var out: Array[AABB] = []
	for g in wall.get_parent().find_children("*", "GeometryInstance3D", true, false):
		var many := g as MultiMeshInstance3D
		var one := g as MeshInstance3D
		if many != null and many.multimesh != null and many.multimesh.mesh != null:
			var placed := OcclusionFader.placed(many)
			for box in MeshSpots.boxes(many.multimesh):
				out.append(placed * box)
		elif one != null and one != wall and one.mesh != null:
			out.append(OcclusionFader.placed(one) * one.get_aabb())
	return out


## The corners of the houses along the street at `at`.
static func corners_of(layout: Layout, style: BarriStyle, at: Vector3) -> Array[HouseEnd]:
	var houses: Array[Solid] = []
	for s in layout.drawn():
		if s.kind.id == "building" and is_zero_approx(fmod(s.yaw, PI * 0.5)):
			houses.append(s)
	var ways: Array[Vector3] = [Vector3.RIGHT, Vector3.BACK]
	var widths := PackedFloat32Array()
	for way in ways:
		widths.append(_to_wall(houses, at, way).x + _to_wall(houses, at, -way).x)
	var across := ways[0] if widths[0] <= widths[1] else ways[1]
	var street := ways[1] if widths[0] <= widths[1] else ways[0]
	var out: Array[HouseEnd] = []
	for side: float in [-1.0, 1.0]:
		for dir: float in [-1.0, 1.0]:
			var house: Array[Solid] = []
			var got := _last_house(houses, style, at, across * side, street * dir, house)
			if got.is_finite():
				var wall := Vector3(got.x, at.y + got.y, got.z)
				var inward := -street * dir
				var basis_at := Basis(inward, Vector3.UP, -across * side)
				var before := wall + inward - across * side * 0.4
				if houses.any(func(h: Solid) -> bool: return _covers(h, before)):
					continue  # an inner corner, the next block stands across it
				var bend := house[0].bend
				if bend != null:  # as its wall runs
					var in_it := Vector3(house[0].center.x, 0.0, house[0].center.z)
					var by := (in_it - wall).normalized() * 0.1 + wall
					var slant := bend.slant(by.x, by.z)
					var turn := slant.x if absf(street.z) > 0.5 else -slant.y
					basis_at = Basis(Vector3.UP, atan(turn)) * basis_at
					wall += bend.carry(by) - by
				if house[0].id.begins_with(SeafrontTown.BAR):
					continue  # on the beach, across the line from the street
				# x to the right as it is read, whichever end of the street it is
				var faced := Basis(Vector3.UP.cross(basis_at.z), Vector3.UP, basis_at.z)
				out.append(
					HouseEnd.new(house[0], Transform3D(faced, wall), faced.x.dot(basis_at.x))
				)
	return out


static func _covers(house: Solid, at: Vector3) -> bool:
	var off := at - house.center
	return absf(off.x) < house.half.x and absf(off.z) < house.half.z


## Along `street` from `at`, the corner of the last house in a row whose front
## is on the `side`, y how high its first floor is, and the `block` it is in; INF
## for none.
static func _last_house(
	houses: Array[Solid],
	style: BarriStyle,
	at: Vector3,
	side: Vector3,
	street: Vector3,
	block: Array[Solid]
) -> Vector3:
	var found := _to_wall(houses, at, side)
	var step := 0.5
	var gone := 0.0
	while found.y < 0.0 and gone < ALONG * 0.5:  # a side street right here
		gone += step
		found = _to_wall(houses, at + street * gone, side)
	if found.y < 0.0:
		return Vector3.INF
	var house := houses[int(found.y)]
	var far := found.x
	while gone < ALONG:
		var next := _to_wall(houses, at + street * (gone + step), side)
		if next.y < 0.0 or absf(next.x - far) > 1.0:
			break
		house = houses[int(next.y)]
		far = next.x
		gone += step
	block.append(house)
	var end := absf(street.dot(house.center) + absf(street.dot(house.half)) - street.dot(at))
	var corner := at + side * (far + _set_back(house, style, at + street * (end - 1.5), side))
	corner += street * end
	corner.y = Layout.FLOOR_HEIGHT
	if style.houses != null:
		corner.y = Houses.foot(house) + _clear_of_windows(house, style.houses) - at.y
	return corner


## m over its foot, the first floor of a house; a church or a works has its windows
## there, so its plaque hangs over their heads or under their sills.
static func _clear_of_windows(house: Solid, houses: Houses) -> float:
	match houses.landmarks.get(house.id, ""):
		"church":
			return SILLS
		"works":
			var high := house.top() - Houses.foot(house)
			return high / maxf(floorf(high / WORKS_TIER), 1.0) - OVER_HEADS
	return houses.storey


## m the house at `by` stands back from the front of its building `b`, which
## looks at the street from the `side`.
static func _set_back(b: Solid, style: BarriStyle, by: Vector3, side: Vector3) -> float:
	if style.houses == null:
		return 0.0
	var along_x := absf(side.z) > 0.5
	var a := by.x if along_x else by.z
	var front := (b.center - side * absf(b.half.dot(side))).dot(side.abs())
	for row in style.houses.rows(b, style):
		if row.along_x != along_x or minf(absf(row.near - front), absf(row.far - front)) > 0.01:
			continue
		for h in row.houses:
			if a >= h.lo and a <= h.hi:
				return h.back
	return 0.0


## m from `at` to the first house `way`, and which it is (-1 for none in LOOK).
static func _to_wall(houses: Array[Solid], at: Vector3, way: Vector3) -> Vector2:
	var best := Vector2(LOOK, -1.0)
	for i in houses.size():
		var h := houses[i]
		var d := h.center - at
		var over := Vector3(way.z, 0.0, way.x)
		if absf(d.dot(over)) > absf(h.half.dot(over)):
			continue
		var front := d.dot(way) - absf(h.half.dot(way))
		if front >= 0.0 and front < best.x:
			best = Vector2(front, i)
	return best
