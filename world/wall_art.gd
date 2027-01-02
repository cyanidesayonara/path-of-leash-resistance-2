class_name WallArt
extends RefCounted
## Murals on a barri's end walls, and a piece sprayed at the foot of each
## (docs/specs/barri-style.md, Street art). A building's end that is painted
## has no windows (HouseMesh asks `painted`). The pictures are from Santtu's
## portfolio walk, two sheets of them; shutters and doorways take theirs in
## the facade shader. Beside them bills (StreetBills). One MultiMesh to a building.

const SHADER := preload("res://world/shaders/wall_art.gdshader")
const PIECES := preload("res://world/textures/street_art.webp")
const MURALS := preload("res://world/textures/murals.webp")
const MURAL_COUNT := 10
const TAGS := 8  # the first pictures on the sheet are small ones, for a doorway
const PIECE_COUNT := 28  # and these come after them
const SHARE := 0.75  # of the end walls, where the street art is all it can be
const MURAL := Vector2(4.0, 3.0)  # its shape
const PIECE := Vector2(3.0, 1.5)  # m
const LARGEST := 9.6  # m, a mural
const SMALLEST := 4.0
const FOOT := 3.6  # m of wall under it, where the street's plaque is
const MARGIN := 0.7  # m of wall round it
const OFF := 0.03  # m off the wall
const NEXT := &"next_mural"  # on the material, for the whole barri
const REACH := 1.25  # m up, the middle of a piece


## Is the low or high `end` (-1, 1) of row `of` a painted wall?
static func painted(b: Solid, style: BarriStyle, of: Houses.Row, end: int) -> bool:
	if of.inside or style.houses.landmarks.has(b.id) or of.far - of.near < SMALLEST + MARGIN * 2:
		return false
	return Houses.roll([b.id, roundi(of.near), end], 61) < style.street_art * SHARE


static func add(
	node: Node3D, b: Solid, style: BarriStyle, cache: Dictionary[String, Material]
) -> void:
	var at: Array[Transform3D] = []
	var what: Array[Color] = []
	pictures(b, style, at, what)
	if at.is_empty():
		return
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = at.size()
	if not cache.has("wall_art"):
		var sheet := ShaderMaterial.new()
		sheet.shader = SHADER
		sheet.set_shader_parameter("pieces", PIECES)
		sheet.set_shader_parameter("murals", MURALS)
		sheet.set_shader_parameter("bills", StreetBills.SHEET)
		cache["wall_art"] = sheet
	# one after another, so that no two walls near each other have the same cat
	var paint: Material = cache["wall_art"]
	var next: int = paint.get_meta(NEXT, 0)
	for i in at.size():
		if what[i].g > 0.5:
			what[i].r = next % MURAL_COUNT
			next += 1
	paint.set_meta(NEXT, next)
	MeshSpots.put_all(mm, at)
	for i in at.size():
		mm.set_instance_custom_data(i, what[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "WallArt"
	mi.multimesh = mm
	mi.material_override = cache["wall_art"]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)


## Where `b`'s pictures hang, in its frame, and which each is.
static func pictures(
	b: Solid, style: BarriStyle, at: Array[Transform3D], what: Array[Color]
) -> void:
	for of in style.houses.rows(b, style):
		for end: int in [-1, 1]:
			if painted(b, style, of, end):
				_wall(b, style, of, end, at, what)


static func _wall(
	b: Solid,
	style: BarriStyle,
	of: Houses.Row,
	end: int,
	at: Array[Transform3D],
	what: Array[Color]
) -> void:
	var h := style.houses
	var one := of.houses[0] if end < 0 else of.houses[-1]
	var foot := Houses.foot(b)
	var room := Vector2(
		of.far - of.near - (HouseMesh.ROUND + MARGIN) * 2.0,
		h.top_of(b, one) - (h.storey if one.roof == "attic" else 0.0) - foot - FOOT - MARGIN
	)
	var wide := minf(minf(room.x, room.y * MURAL.x / MURAL.y), LARGEST)
	var key := [b.id, roundi(of.near), end]
	var spot := (of.near + of.far) * 0.5
	var edge := (one.lo if end < 0 else one.hi) + end * OFF
	if wide >= SMALLEST:
		var size := Vector2(wide, wide * MURAL.y / MURAL.x)
		var pick := int(Houses.roll(key, 62) * MURAL_COUNT) % MURAL_COUNT
		at.append(_hang(b, of, end, edge, spot, foot + FOOT + size.y * 0.5, size))
		what.append(Color(pick, 1.0, 0.0))
	var piece := TAGS + int(Houses.roll(key, 63) * PIECE_COUNT) % PIECE_COUNT
	var slack := maxf(room.x - PIECE.x, 0.0) * 0.5
	spot += (Houses.roll(key, 64) * 2.0 - 1.0) * slack
	at.append(_hang(b, of, end, edge, spot, foot + REACH, PIECE))
	what.append(Color(piece, 0.0, 0.0))
	# the bills have the wider side of it
	var middle := (of.near + of.far) * 0.5
	var from := middle - room.x * 0.5
	var to := spot - PIECE.x * 0.5
	if middle > spot:
		from = spot + PIECE.x * 0.5
		to = middle + room.x * 0.5
	var place := func(along: float, up: float, lean: float) -> void:
		var hung := _hang(b, of, end, edge, along, foot + up, StreetBills.ON_WALL)
		hung.basis = Basis(hung.basis.z, lean) * hung.basis
		at.append(hung)
	for bill in StreetBills.on_wall(key, from, to, place):
		what.append(Color(bill, 0.0, 1.0))


## A picture `size` m on the wall at `edge` along the row, `across` it.
static func _hang(
	b: Solid, of: Houses.Row, end: int, edge: float, across: float, y: float, size: Vector2
) -> Transform3D:
	var out := Vector3(end, 0, 0) if of.along_x else Vector3(0, 0, end)
	var spot := Vector3(edge, y, across) if of.along_x else Vector3(across, y, edge)
	var turned := Basis(Vector3.UP.cross(out) * size.x, Vector3.UP * size.y, out)
	return Transform3D(turned, spot - b.center)
