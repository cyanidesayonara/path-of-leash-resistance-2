class_name PlaceLabels
extends Node3D
## The names of squares and streets (anchors "plaza_*", "street_*" and "place_*"), each
## where a town has them (docs/specs/skyline.md, Names of places): a square's set
## into its paving, a street's on stone plaques at the corners. In the
## zoomed-out view (V) a plate like the barri's own comes up over each.

## What a street is called; every other place is a square or a sight, its name laid
## before it if there is paving to lay it in.
const STREETS: Array[String] = [
	"Carrer",
	"Passeig",
	"Avinguda",
	"Travessera",
	"Carretera",
	"Passatge",
	"Rambla",
	"La Rambla",
	"El Call"
]
const MAX_PLACE_DIST := 42.0  # m for current-place banner lookup
const RAISED := 1.0  # m over the lowest ground, a place is up the hill

const INLAY := Color("#6d3a30")  # brick laid among the stones
const INLAY_CAPS: Array[float] = [1.5, 1.25, 1.0, 0.8]  # m, the largest that fits
const INLAY_REACH := Vector2i(14, 12)  # m from its anchor, on a square
const INLAY_BY := Vector2i(6, 6)  # and by a sight: any farther is another place
const INLAY_WIDE := 18.5  # m, a line of it
## Ground that nobody would lay a name in: sand, leaves, and what has a pattern.
const INLAY_NOT: Array[String] = ["litter", "saulo", "waves", "games", "yard", "lattice"]
const OVERHEAD := 2.0  # m over an anchor, a floor is a roof
const INLAY_CLEAR := 0.5  # m round it
const INLAY_UP := 0.012  # m over the paving

const STONE := Color("#f4f1ea")  # the place banner's own (ui/, UiTheme.STONE)
const NAVY := Color("#14203d")
const WALL_CAP := 0.27  # m
const WALL_DOWN := 0.26  # m under the first floor's, its foot: over the shops
const WALL_IN := 0.5  # m from the house's corner to the plaque
const WALL_OUT := 0.19  # m off the wall, over its string course
const WALL_SEEN := 55.0  # m
const LOOK := 26.0  # m to the houses of a street, at most
const ALONG := 90.0  # m either way, to its corners

const PLAZA_CAP := 4.4  # m
const STREET_CAP := 3.3  # m
const PIN_Y := Vector2(25.0, 23.0)  # m over the ground, the foot of a square's and a street's
const POLE := 0.35  # m
const PIN_FROM := 0.2  # of the zoom, before the first comes up
const PIN_EACH := 0.35  # of the zoom, from the first to the last

var places: Array[Dictionary] = []
var pins: Array[Node3D] = []
var _spots: Array[PinSpots.Pin] = []  # of the pins
var _barri := ""  # its name
var _ground_y := 0.0
var _down := false  # the plates, as in play


func bind(layout: Layout, show_3d := true, enamel: Material = null) -> void:
	places = places_of(layout)
	_ground_y = layout.ground_y
	if not show_3d or places.is_empty():
		return
	if enamel == null:
		enamel = Plaque.painted(Color("#faf2e0"), 0.5)
	var around := BarriAround.of(layout.style, DataReader.new())
	var paint := around.plate
	_barri = around.text
	var red := Plaque.painted(paint.darkened(1.0 - BarriSign.NOON))
	var stone := Plaque.painted(STONE)
	var ink := Plaque.painted(NAVY)
	var brick := Plaque.painted(INLAY)
	var style := GreyboxBuilder.load_style(layout)
	for p in places:
		var label: String = p["label"]
		var pos: Vector3 = p["pos"]
		var is_plaza: bool = p["is_plaza"]
		if is_plaza:
			_inlay(layout, style, p, brick)
			_pin(p, Plaque.named(label, PLAZA_CAP, red, enamel), PIN_Y.x, ink)
		else:
			_on_walls(label, corners_of(layout, style, pos), stone, ink)
			_pin(p, Plaque.named(label, STREET_CAP, stone, ink), PIN_Y.y, ink)


func follow(camera: FollowCamera) -> void:
	if _down and camera.overview.share() > 0.0 and not pins.is_empty():
		var to := camera.zoomed_out()
		arrange(to[0], to[1], camera.rig.fov_deg)
	update(camera.overview.share(), camera.overview.yaw, camera.position)


## Finds room for every plate in the picture from `eye` toward `look`, `fov` degrees tall.
func arrange(eye: Vector3, look: Vector3, fov: float) -> void:
	PinSpots.arrange(_spots, eye, look, fov)
	for i in pins.size():
		var high := _spots[i].high + _spots[i].up
		var stick: Node3D = pins[i].get_child(0)
		stick.scale.y = high / _spots[i].high
		stick.position.y = high * 0.5
		var board: Node3D = pins[i].get_child(1)
		board.position.y = high


## Raises the plates as `share` goes 0 (play) to 1 (the V view, from side `yaw`
## and from `eye`), one after another, out of the ground each of them names.
func update(share: float, yaw := 0.0, eye := Vector3.INF) -> void:
	if share <= 0.0 and _down:
		return
	_down = share <= 0.0
	var near := PinSpots.nearest(_spots, eye)
	for i in pins.size():
		var from := PIN_FROM + PIN_EACH * i / pins.size()
		var up := clampf((share - from) / (1.0 - PIN_FROM - PIN_EACH), 0.0, 1.0)
		up = 1.0 - pow(1.0 - up, 3.0)
		pins[i].visible = up > 0.0 and _spots[i].shown
		pins[i].rotation.y = yaw
		if eye.is_finite():
			up *= PinSpots.scale_of(pins[i].position, eye, near)
		pins[i].scale = Vector3.ONE * maxf(up, 0.001)


## A plate on a pole, leaning back to face the camera up there.
func _pin(p: Dictionary, plate: Plaque.Named, high: float, ink: Material) -> void:
	var pos: Vector3 = p["pos"]
	# over its own ground, where the town climbs (docs/specs/santa-coloma.md)
	var foot := pos.y if pos.y > _ground_y + RAISED else _ground_y
	var pin := Node3D.new()
	pin.name = "Pin_%s" % p["id"]
	pin.position = Vector3(pos.x, foot, pos.z)
	pin.visible = false
	add_child(pin)
	pins.append(pin)
	var spot := PinSpots.Pin.new()
	spot.foot = pin.position
	spot.high = high
	spot.size = plate.size
	var label: String = p["label"]
	spot.rank = 0 if is_square(label) else (1 if p["is_plaza"] else 2)
	if label.to_upper() == _barri.to_upper():  # its sign says so already
		spot.rank = PinSpots.NEVER
		spot.shown = false
	_spots.append(spot)
	var pole := CylinderMesh.new()
	pole.top_radius = POLE
	pole.bottom_radius = POLE
	pole.height = high
	pole.radial_segments = 10
	var stick := MeshInstance3D.new()
	stick.mesh = pole
	stick.material_override = ink
	stick.position.y = high * 0.5
	pin.add_child(stick)
	var board := MeshInstance3D.new()
	board.mesh = plate.mesh
	board.position.y = high
	board.rotation.x = -deg_to_rad(BarriSign.LEAN)
	pin.add_child(board)
	var line := Node3D.new()  # what is measured: the name's own line
	line.position.y = plate.middle
	board.add_child(line)
	Readable.mark(line, "place_label", str(p["id"]))
	var cap := PLAZA_CAP if p["is_plaza"] else STREET_CAP
	line.set_meta(Readable.LINE, Vector2(plate.wide, cap / Plaque.CAP))


func _inlay(layout: Layout, style: BarriStyle, p: Dictionary, brick: Material) -> void:
	var label: String = p["label"]
	var near: Vector3 = p["pos"]
	var reach := INLAY_REACH if is_square(label) else INLAY_BY
	for cap in INLAY_CAPS:
		var mesh := Plaque.laid(label, cap)
		var box := mesh.get_aabb().size
		var at := room_for(layout, style, near, Vector2(box.x, box.z), reach)
		if box.x > INLAY_WIDE or not at.is_finite():
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Inlay_%s" % p["id"]
		mi.mesh = mesh
		mi.material_override = brick
		mi.position = at + Vector3.UP * INLAY_UP
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var line := Node3D.new()  # what is measured: the name's own line, on its back
		line.rotation.x = -PI * 0.5
		line.position.z = box.z * 0.5 - cap * 0.5
		mi.add_child(line)
		Readable.mark(line, "place_name", str(p["id"]))
		line.set_meta(Readable.LINE, Vector2(box.x, cap / Plaque.CAP))
		return


## The middle of the nearest open paving round `near` that takes `size` (m along
## x and z), all of one height and with nothing standing on it; INF for none.
static func room_for(
	layout: Layout, style: BarriStyle, near: Vector3, size: Vector2, far_off := INLAY_REACH
) -> Vector3:
	var half := size * 0.5 + Vector2.ONE * INLAY_CLEAR
	var reach := Vector2(far_off) + half
	var grounds: Array[Solid] = []
	var things: Array[Rect2] = []
	for s in layout.solids:
		if absf(s.center.x - near.x) > reach.x + s.half.length() + 1.0:
			continue
		if absf(s.center.z - near.z) > reach.y + s.half.length() + 1.0:
			continue
		if s.kind.shape == KindRecord.Shape.GROUND:
			if s.top() < near.y + OVERHEAD:
				grounds.append(s)
		else:
			var wide := Vector2(s.half.x, s.half.z)
			if not is_zero_approx(s.yaw):
				var c := absf(cos(s.yaw))
				var t := absf(sin(s.yaw))
				wide = Vector2(wide.x * c + wide.y * t, wide.x * t + wide.y * c)
			things.append(Rect2(Vector2(s.center.x, s.center.z) - wide, wide * 2.0))
	var best := Vector3.INF
	var least := INF
	for i in range(-far_off.x, far_off.x + 1):
		for j in range(-far_off.y, far_off.y + 1):
			var far := Vector2(i, j).length_squared()
			if far >= least:
				continue
			var at := Vector2(near.x + i, near.z + j)
			var room := Rect2(at - half, half * 2.0)
			var top := _one_floor(grounds, style, room)
			if is_nan(top) or things.any(func(r: Rect2) -> bool: return r.intersects(room)):
				continue
			least = far
			best = Vector3(at.x, top, at.y)
	return best


## How high the paving is all over `room`, NAN where it is not all the same or is
## no paving: nobody lays bricks in sand.
static func _one_floor(grounds: Array[Solid], style: BarriStyle, room: Rect2) -> float:
	var top := NAN
	var paved := false
	for g in grounds:
		var r := GroundMesh.rect_of(g)
		if r.encloses(room) and (is_nan(top) or g.top() > top):
			top = g.top()
			paved = GroundMesh.is_paved(g) and g.piece_of == ""
			paved = paved and style.paving_of(g.id).kind not in INLAY_NOT
	for g in grounds:  # and no other paving laid over part of it
		var r := GroundMesh.rect_of(g)
		if g.top() > top - 0.002 and r.intersects(room) and not r.encloses(room):
			return NAN
	return top if paved else NAN


func _on_walls(label: String, at: Array[Transform3D], stone: Material, ink: Material) -> void:
	if at.is_empty():
		return
	var plate := Plaque.strip(label, WALL_CAP, stone, ink)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = plate.mesh
	mm.instance_count = at.size()
	for i in at.size():
		# its near edge a little in from the corner
		var inward := WALL_IN + plate.size.x * 0.5
		var spot := at[i]
		MeshSpots.put(mm, i, Transform3D(_square(spot.basis), spot * Vector3(inward, 0.0, 0.0)))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Walls_%s" % label.validate_node_name()
	mi.multimesh = mm
	mi.visibility_range_end = ALONG * 0.5 + WALL_SEEN  # from the middle of its street
	add_child(mi)


## The way a wall faces, its x to the right as it is read.
static func _square(b: Basis) -> Basis:
	return Basis(Vector3.UP.cross(b.z), Vector3.UP, b.z)


## The corners of the houses along the street at `at`: origin on the wall by the
## corner, z out of the wall, x along it away from the corner.
static func corners_of(layout: Layout, style: BarriStyle, at: Vector3) -> Array[Transform3D]:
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
	var out: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		for dir: float in [-1.0, 1.0]:
			var house: Array[Solid] = []
			var got := _last_house(houses, style, at, across * side, street * dir, house)
			if got.is_finite():
				var wall := (
					Vector3(got.x, at.y + got.y - WALL_DOWN, got.z) - across * side * WALL_OUT
				)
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
				out.append(Transform3D(basis_at, wall))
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
		corner.y = Houses.foot(house) + style.houses.storey - at.y
	return corner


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


## Whether `label` is a square's: "Plaça del Sol", "Pla de la Seu".
static func is_square(label: String) -> bool:
	return label.begins_with("Pla") and not label.begins_with("Platja")


## Every named place of `layout`, squares and sights (`is_plaza`) and streets.
static func places_of(layout: Layout) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids: Array[String] = []
	for id: String in layout.anchors:
		if (
			id.begins_with("plaza_")
			or id.begins_with("street_")
			or layout.anchor_kinds[id] == "place"
		):
			ids.append(id)
	ids.sort()
	for id in ids:
		var label: String = layout.anchor_labels.get(id, id)
		var street := STREETS.any(func(s: String) -> bool: return label.begins_with(s))
		var place := {
			"id": id,
			"label": label,
			"pos": layout.anchor(id),
			"is_plaza": not street,
		}
		out.append(place)
	return out


## Returns the label of the nearest named plaza or street within MAX_PLACE_DIST.
func nearest_label(at: Vector3) -> String:
	var best_d := MAX_PLACE_DIST
	var best := ""
	for p in places:
		var pos: Vector3 = p["pos"]
		var d := Vector2(at.x - pos.x, at.z - pos.z).length()
		if d < best_d:
			best_d = d
			best = p["label"]
	return best
