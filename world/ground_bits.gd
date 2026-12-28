class_name GroundBits
extends RefCounted
## What lies flat on a street in use (docs/specs/street-life.md, Underfoot):
## manhole covers, drains, stains, gum, a flyer, what children drew in chalk, and
## leaves under the trees.
## Painted quads a hair over the paving, a MultiMesh to each square of the
## barri: nothing to trip on, and the same each time.

enum Bit { MANHOLE, DRAIN, LEAVES, STAIN, GUM, PAPER, PEBBLES, TRACKS, DAISIES, CHALK }

const SHADER := preload("res://world/shaders/ground_bits.gdshader")
const CELL := 32.0  # m
const RANGE := 60.0  # m
const EVERY := 2.3  # m between two places something may lie
const EDGE := 0.6  # m in from the edge of its ground
const LIFT := 0.004  # m over it, and a little more each so none fight
const CLEAR := 0.2  # m off anything solid
const CHALK_CLEAR := 1.3  # m: nobody draws under a bench
## Ground with things of its own on it already.
const SPARED := ["litter", "timber", "yard"]
## How much of what comes, on a street, on sand and on grass: the rest of the
## places stay clean.
const STREET: Dictionary[Bit, float] = {
	Bit.MANHOLE: 0.022,
	Bit.DRAIN: 0.02,
	Bit.LEAVES: 0.05,
	Bit.STAIN: 0.2,
	Bit.GUM: 0.17,
	Bit.PAPER: 0.035
}
## A street takes this much of it where nothing is grimy, and where all is.
const DIRT := Vector2(0.6, 1.9)
const SAND: Dictionary[Bit, float] = {
	Bit.PEBBLES: 0.42, Bit.TRACKS: 0.16, Bit.LEAVES: 0.12, Bit.PAPER: 0.012
}
const LAWN: Dictionary[Bit, float] = {Bit.DAISIES: 0.38, Bit.LEAVES: 0.12}
const TUFTS := Vector2(1.7, 1.7)  # m between two places grass may stand up
const TUFT_SHARE := 0.55
const TUFT_TALL := 0.13  # m
const DRIFTS := 7  # of leaves round a tree
const DRIFT_REACH := 3.2  # m
## A square's name is laid about its anchor (PlaceLabels): this much each way round it is
## kept from what would show through the letters.
const NAME_ROOM := Vector2(9.5, 2.6)  # m
const OFF_NAMES: Array[Bit] = [Bit.MANHOLE, Bit.DRAIN, Bit.CHALK]
const HOPSCOTCH := 5.0 / 5.99  # of the drawings, the seed from which it is one (the shader's)
const FALLEN := Color("#a07a35")


static func add(root: Node3D, layout: Layout, style: BarriStyle) -> void:
	_draw(root, spread(root, layout, style), style)


## Everything that lies about, a transform and its custom data (the kind first); the
## grass goes into `root` itself.
static func spread(root: Node3D, layout: Layout, style: BarriStyle) -> Array[Array]:
	var grid := SolidGrid.new(layout.solids)
	var laid: Array[Array] = []  # transform, custom data
	var trees: Array[Vector3] = []
	var cache: Dictionary[String, Material] = {}
	var street := on_street(style.grime)
	street[Bit.LEAVES] *= Seasons.strewn(style.season)
	street[Bit.CHALK] = style.chalk
	for s in layout.drawn():
		if s.kind.id == "tree" and BarriTrees.kind_of(s, style) != "palm":
			trees.append(Vector3(s.center.x, s.bottom(), s.center.z))
		if s.kind.shape != KindRecord.Shape.GROUND or GroundMesh.is_step(s.id):
			continue
		if s.kind.id == "road" or BeachDressing.is_shore(s):
			continue
		for zone in style.paving_of(s.id).zones(GroundMesh.rect_of(s)):
			if zone.paving.kind == "saulo" and is_lawn(zone.paving.color):
				_fill(laid, grid, zone.rect, s.top(), LAWN, s.bend)
				var spots := WildWeeds.spots(grid, zone.rect, s.top(), TUFTS, TUFT_SHARE, 7)
				var green := zone.paving.color.lightened(0.08)
				WildWeeds.lay(root, WildWeeds.tuft(cache, green, TUFT_TALL), spots, s.top(), 7)
			elif zone.paving.kind == "saulo":
				_fill(laid, grid, zone.rect, s.top(), SAND, s.bend)
			elif zone.paving.kind not in SPARED:
				_fill(laid, grid, zone.rect, s.top(), street, s.bend)
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(style.id.hash())
	for foot in trees:
		for _k in roundi(DRIFTS * Seasons.heaps(style.season)):
			var a := rng.randf() * TAU
			var out := Vector3(cos(a), 0.0, sin(a)) * DRIFT_REACH * sqrt(rng.randf())
			var y := Collide.floor_near(grid, foot + out + Vector3.UP * 0.1, -INF)
			if is_equal_approx(y, foot.y):
				_lay(laid, grid, rng, Bit.LEAVES, foot + out)
	var names := names_of(layout)
	return laid.filter(func(one: Array) -> bool: return not _under_a_name(one, names))


## Where a place's name may be laid.
static func names_of(layout: Layout) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for id: String in layout.anchors:
		if id.begins_with("plaza_") or layout.anchor_kinds[id] == "place":
			var at := layout.anchor(id)
			out.append(Rect2(Vector2(at.x, at.z) - NAME_ROOM, NAME_ROOM * 2.0))
	return out


static func _under_a_name(one: Array, names: Array[Rect2]) -> bool:
	var data: Color = one[1]
	var where: Transform3D = one[0]
	if roundi(data.r) not in OFF_NAMES:
		return false
	var at := Vector2(where.origin.x, where.origin.z)
	return names.any(func(r: Rect2) -> bool: return r.has_point(at))


## How much of what lies on a street in a barri as grimy as this. The covers
## and drains are the city's own: as many everywhere.
static func on_street(grime: float) -> Dictionary[Bit, float]:
	var out := STREET.duplicate()
	for bit: Bit in [Bit.STAIN, Bit.GUM, Bit.PAPER]:
		out[bit] = STREET[bit] * lerpf(DIRT.x, DIRT.y, grime)
	return out


## Sand and grass are one kind of ground in two colors.
static func is_lawn(c: Color) -> bool:
	return c.g > c.r


static func _fill(
	laid: Array[Array],
	grid: SolidGrid,
	rect: Rect2,
	y: float,
	shares: Dictionary[Bit, float],
	bend: Bend = null
) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(str(rect).hash())
	var room := rect.grow(-EDGE)
	if minf(room.size.x, room.size.y) <= 0.0:
		return
	for i in ceili(room.size.x / EVERY):
		for j in ceili(room.size.y / EVERY):
			var at := room.position + Vector2(i + rng.randf(), j + rng.randf()) * EVERY
			var roll := rng.randf()
			if not room.has_point(at):
				continue
			for bit: Bit in shares:
				roll -= shares[bit]
				if roll < 0.0:
					var spot := Vector3(at.x, y, at.y)
					_lay(laid, grid, rng, bit, spot if bend == null else bend.carry(spot))
					break


static func _lay(
	laid: Array[Array], grid: SolidGrid, rng: RandomNumberGenerator, bit: Bit, at: Vector3
) -> void:
	var size := size_of(bit, rng)
	var turn := rng.randf() * TAU
	if bit in [Bit.MANHOLE, Bit.DRAIN]:
		turn = 0.0
	elif bit == Bit.CHALK:  # the right way up from the south, more or less
		turn = (turn / PI - 1.0) * 0.5
	var draw := rng.randf()
	if bit == Bit.CHALK and draw > HOPSCOTCH:
		size = Vector2(1.25, 3.3)
	var data := Color(bit, draw, size.x, size.y)
	var body := at + Vector3.UP * 0.05
	var clear := CHALK_CLEAR if bit == Bit.CHALK else CLEAR
	if not Collide.push_out_near(grid, body, clear, 0.4).is_equal_approx(body):
		return
	if absf(Collide.floor_near(grid, body, -INF) - at.y) > 0.01:
		return  # another ground lies over this one here
	var up := LIFT + 0.0004 * (laid.size() % 9)
	var turned := Basis(Vector3.UP, turn).scaled_local(Vector3(size.x, 1.0, size.y))
	laid.append([Transform3D(turned, at + Vector3.UP * up), data])


## (m) How wide and deep one of them is.
static func size_of(bit: Bit, rng: RandomNumberGenerator) -> Vector2:
	match bit:
		Bit.MANHOLE:
			return Vector2.ONE * 0.62
		Bit.DRAIN:
			return Vector2(0.72, 0.32)
		Bit.LEAVES:
			return Vector2.ONE * rng.randf_range(0.9, 1.7)
		Bit.STAIN:
			return Vector2.ONE * rng.randf_range(0.4, 1.5)
		Bit.GUM, Bit.PEBBLES:
			return Vector2.ONE * rng.randf_range(1.2, 2.2)
		Bit.TRACKS:
			return Vector2(0.6, rng.randf_range(2.4, 4.4))
		Bit.DAISIES:
			return Vector2.ONE * rng.randf_range(1.0, 2.4)
		Bit.CHALK:
			return Vector2.ONE * rng.randf_range(1.5, 2.2)
	return Vector2(0.15, 0.21) if rng.randf() < 0.6 else Vector2(0.07, 0.14)


static func _draw(root: Node3D, laid: Array[Array], style: BarriStyle) -> void:
	var cells: Dictionary[Vector2i, Array] = {}
	for one in laid:
		var xf: Transform3D = one[0]
		var cell := Vector2i((Vector2(xf.origin.x, xf.origin.z) / CELL).floor())
		if not cells.has(cell):
			cells[cell] = []
		cells[cell].append(one)
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter(
		"leaf_color", Seasons.fallen(style.season, style.leaf_color.lerp(FALLEN, 0.6))
	)
	quad.material = mat
	for cell: Vector2i in cells:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = quad
		mm.instance_count = cells[cell].size()
		var origin := Vector3((cell.x + 0.5) * CELL, 0.0, (cell.y + 0.5) * CELL)
		for k in cells[cell].size():
			var xf: Transform3D = cells[cell][k][0]
			var data: Color = cells[cell][k][1]
			xf.origin -= origin
			MeshSpots.put(mm, k, xf)
			mm.set_instance_custom_data(k, data)
		var mi := MultiMeshInstance3D.new()
		mi.name = "Bits_%d_%d" % [cell.x, cell.y]
		mi.multimesh = mm
		mi.position = origin
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = RANGE
		root.add_child(mi)
