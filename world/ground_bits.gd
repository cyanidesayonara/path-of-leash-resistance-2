class_name GroundBits
extends RefCounted
## What lies flat on a street in use (docs/specs/street-life.md, Underfoot):
## manhole covers, drains, stains, gum, a flyer, cigarette ends, a patch where a pipe
## was dug up, the dirt along the foot of every wall, and leaves under the trees.
## Painted quads a hair over the paving, a MultiMesh to each square of the
## barri: nothing to trip on, and the same each time.

enum Bit {
	MANHOLE,
	DRAIN,
	LEAVES,
	STAIN,
	GUM,
	PAPER,
	PEBBLES,
	TRACKS,
	DAISIES,
	FOOT,
	WEE,
	BUTTS,
	DROPPINGS,
	PATCH
}

const SHADER := preload("res://world/shaders/ground_bits.gdshader")
const CELL := 32.0  # m
const RANGE := 60.0  # m
const EVERY := 2.3  # m between two places something may lie
const EDGE := 0.6  # m in from the edge of its ground
const LIFT := 0.004  # m over it, and a little more each so none fight
const CLEAR := 0.2  # m off anything solid
const FOOT_EVERY := 2.4  # m along a wall
const FOOT_SIZE := Vector2(1.5, 0.95)  # of FOOT_EVERY, and m out from the wall
const FOOT_IN := 0.12  # m of it that goes in under the wall
const WEE_SHARE := 0.09  # of the places along a wall
## Ground with things of its own on it already.
const SPARED := ["litter", "timber", "yard"]
const SOFT := ["litter", "saulo"]  # and no wall stains it
## How much of what comes, on a street, on sand and on grass: the rest of the
## places stay clean.
const STREET: Dictionary[Bit, float] = {
	Bit.MANHOLE: 0.022,
	Bit.DRAIN: 0.02,
	Bit.LEAVES: 0.05,
	Bit.STAIN: 0.17,
	Bit.GUM: 0.14,
	Bit.PAPER: 0.035,
	Bit.BUTTS: 0.09,
	Bit.DROPPINGS: 0.035,
	Bit.PATCH: 0.02
}
const DIRTY: Array[Bit] = [Bit.STAIN, Bit.GUM, Bit.PAPER, Bit.BUTTS, Bit.DROPPINGS, Bit.PATCH]
## A street takes this much of it where nothing is grimy, and where all is.
const DIRT := Vector2(0.6, 1.75)
const SAND: Dictionary[Bit, float] = {
	Bit.PEBBLES: 0.42, Bit.TRACKS: 0.16, Bit.LEAVES: 0.12, Bit.PAPER: 0.012
}
const LAWN: Dictionary[Bit, float] = {Bit.DAISIES: 0.38, Bit.LEAVES: 0.12}
const TUFTS := Vector2(1.7, 1.7)  # m between two places grass may stand up
const TUFT_SHARE := 0.55
const TUFT_TALL := 0.13  # m
const DRIFTS := 7  # of leaves round a tree
const DRIFT_REACH := 3.2  # m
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
	var soft: Array[Rect2] = []
	for s in layout.drawn():
		if s.kind.id == "tree" and BarriTrees.kind_of(s, style) != "palm":
			trees.append(Vector3(s.center.x, s.bottom(), s.center.z))
		if s.kind.shape != KindRecord.Shape.GROUND or GroundMesh.is_step(s.id):
			continue
		if s.kind.id == "road" or BeachDressing.is_shore(s):
			continue
		for zone in style.paving_of(s.id).zones(GroundMesh.rect_of(s)):
			if zone.paving.kind in SOFT:
				soft.append(zone.rect)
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
	for s in layout.drawn():
		if s.kind.id == "building":
			_along_walls(laid, grid, s, soft)
	return laid


## The dirt along the foot of a building's walls, and where a dog has been.
static func _along_walls(laid: Array[Array], grid: SolidGrid, b: Solid, soft: Array[Rect2]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(b.id.hash())
	var turned := Basis(Vector3.UP, b.yaw)
	for out: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var along := Vector3.UP.cross(out)
		var deep := absf(out.dot(b.half))
		var wide := absf(along.dot(b.half)) * 2.0
		var many := maxi(1, roundi(wide / FOOT_EVERY))
		for k in many:
			var t := ((k + 0.5) / many - 0.5) * wide
			var foot := Vector3(b.center.x, b.bottom(), b.center.z)
			var at := foot + turned * (out * deep + along * t)
			var to := foot + turned * (out * (deep + 0.3) + along * t)
			if b.bend != null:
				at = b.bend.carry(at)
				to = b.bend.carry(to)
			if soft.any(func(r: Rect2) -> bool: return r.has_point(Vector2(to.x, to.z))):
				continue
			var face := to - at
			var size := Vector2(wide / many * FOOT_SIZE.x, FOOT_SIZE.y)
			_by_wall(laid, grid, rng, Bit.FOOT, at, face, size)
			if rng.randf() < WEE_SHARE:
				var aside := turned * along * rng.randf_range(-0.8, 0.8)
				var wee := Vector2(0.4, rng.randf_range(0.6, 1.3))
				_by_wall(laid, grid, rng, Bit.WEE, at + aside, face, wee)


## One of them on the ground that the wall at `at` stands on, out from it along `face`.
static func _by_wall(
	laid: Array[Array],
	grid: SolidGrid,
	rng: RandomNumberGenerator,
	bit: Bit,
	at: Vector3,
	face: Vector3,
	size: Vector2
) -> void:
	var out := Vector3(face.x, 0.0, face.z).normalized()
	var near := at + out * 0.3 + Vector3.UP * 0.6
	var y := Collide.floor_near(grid, near, -INF)
	if not is_finite(y) or not Collide.push_out_near(grid, near, 0.1, 0.4).is_equal_approx(near):
		return  # another house, or nothing to stand on
	for side: float in [-0.4, 0.4]:
		var spot := near + Vector3.UP.cross(out) * side * size.x + out * (size.y - FOOT_IN - 0.35)
		if absf(Collide.floor_near(grid, spot, -INF) - y) > 0.01:
			return  # a kerb or a step
	var mid := Vector3(at.x, y, at.z) + out * (size.y * 0.5 - FOOT_IN)
	_put(laid, mid, atan2(out.x, out.z), Color(bit, rng.randf(), size.x, size.y))


static func _put(laid: Array[Array], at: Vector3, turn: float, data: Color) -> void:
	var up := LIFT + 0.0004 * (laid.size() % 9)
	var turned := Basis(Vector3.UP, turn).scaled_local(Vector3(data.b, 1.0, data.a))
	laid.append([Transform3D(turned, at + Vector3.UP * up), data])


## How much of what lies on a street in a barri as grimy as this. The covers
## and drains are the city's own: as many everywhere.
static func on_street(grime: float) -> Dictionary[Bit, float]:
	var out := STREET.duplicate()
	for bit in DIRTY:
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
	var step := EVERY * (1.5 if (WebPerf.is_web() or WebPerf.is_phone()) else 1.0)
	for i in ceili(room.size.x / step):
		for j in ceili(room.size.y / step):
			var at := room.position + Vector2(i + rng.randf(), j + rng.randf()) * step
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
	if bit in [Bit.MANHOLE, Bit.DRAIN, Bit.PATCH]:
		turn = 0.0
	var draw := rng.randf()
	var data := Color(bit, draw, size.x, size.y)
	var body := at + Vector3.UP * 0.05
	if not Collide.push_out_near(grid, body, CLEAR, 0.4).is_equal_approx(body):
		return
	if absf(Collide.floor_near(grid, body, -INF) - at.y) > 0.01:
		return  # another ground lies over this one here
	_put(laid, at, turn, data)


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
		Bit.BUTTS, Bit.DROPPINGS:
			return Vector2.ONE * rng.randf_range(0.5, 1.1)
		Bit.PATCH:
			return Vector2(rng.randf_range(0.5, 1.1), rng.randf_range(0.5, 2.4))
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
	mat.set_shader_parameter("grime", style.grime)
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
		mi.visibility_range_end = (
			RANGE * WebPerf.prop_range_scale(WebPerf.is_web(), WebPerf.is_phone())
		)
		root.add_child(mi)
