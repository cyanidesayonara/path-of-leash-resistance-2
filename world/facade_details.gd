class_name FacadeDetails
extends RefCounted
## What hangs off a barri's facades, in the barri's style
## (docs/specs/barri-style.md): balconies with iron railings, pot plants,
## laundry, air-conditioning units and iron wall lanterns, laid on the
## facade shader's bays so a balcony stands in front of a balcony door. Each kind is one MultiMesh
## per building. All of it sits above a standing human, out of reach of
## bodies and the rope, so none of it is a solid.

const LAUNDRY_SHADER := preload("res://world/shaders/laundry_sway.gdshader")
const SILL := 0.08  # fraction of a storey where the balcony slab sits
const SLAB_T := 0.1  # m
const RAIL_H := 1.0  # m
const BAR := 0.025  # m, half the side of a railing bar
const EDGE := 0.25  # m kept clear at each end of a wall
const NEIGHBOUR := 0.6  # m out from a wall where another building means a party wall
const AC_SIZE := Vector3(0.7, 0.46, 0.28)
const CLOTH_SIZE := Vector3(0.36, 0.5, 0.015)
const POT_SIZE := Vector3(0.26, 0.24, 0.26)
const BUSH_RADIUS := 0.24
const LANTERN_Y := 2.9  # m above the building's foot, under the first balconies
const LANTERN_ARM := 0.5  # m out from the wall
const LANTERN_GLASS := Vector3(0.2, 0.3, 0.2)
const LANTERN_PLATE := Vector3(0.14, 0.34, 0.04)
const LANTERN_CAP := Vector3(0.26, 0.06, 0.26)
const LANTERN_BASE := Vector3(0.16, 0.04, 0.16)
const LAUNDRY_COLORS: Array[Color] = [
	Color("#f4f1ea"),
	Color("#9fb7c9"),
	Color("#e5b7b0"),
	Color("#d9c27a"),
	Color("#f4f1ea"),
	Color("#7d8f6a"),
	Color("#c9c4ba"),
]
## The cornice's courses, top down: [height, depth out from the wall], m.
const CORNICE: Array[Vector2] = [Vector2(0.16, 0.42), Vector2(0.14, 0.3), Vector2(0.1, 0.18)]
## The string course over the shops: height and depth, m.
const COURSE := Vector2(0.16, 0.12)
const INTO_WALL := 0.04  # m a course round a corner reaches into its facets
const OVERHEAD := 2.6  # m, nothing hangs lower than this over a hill's streets
const DETAIL_RANGE := 160.0  # m; the overview sees the painted facade beyond it
const LEAF_COLORS: Array[Color] = [
	Color("#4d6b3a"), Color("#5e7d40"), Color("#3f5a36"), Color("#6b8a4a")
]


class Placed:
	var balconies: Array[Transform3D] = []
	var acs: Array[Transform3D] = []
	var pots: Array[Transform3D] = []
	var bushes: Array[Transform3D] = []
	var bush_cols: Array[Color] = []
	var cloths: Array[Transform3D] = []
	var cloth_cols: Array[Color] = []
	var lanterns: Array[Transform3D] = []
	## Balconies with a wall for a railing, and awnings pulled out over one.
	var solids: Array[Transform3D] = []
	var solid_cols: Array[Color] = []
	var awnings: Array[Transform3D] = []
	var awning_cols: Array[Color] = []
	## Unit boxes scaled into the cornice's courses and the string course.
	var mouldings: Array[Transform3D] = []

	## Whether what is at `p` hangs on a wall of `block` that runs along x.
	static func on_x(block: Rect2, p: Vector3) -> bool:
		var to_x := minf(absf(p.x - block.position.x), absf(p.x - block.end.x))
		var to_z := minf(absf(p.z - block.position.y), absf(p.z - block.end.y))
		return to_z < to_x

	## Everything to where it is on a street that bends.
	func carry(bend: Bend) -> void:
		if bend == null:
			return
		for list: Array[Transform3D] in [
			balconies, acs, pots, bushes, cloths, lanterns, solids, awnings, mouldings
		]:
			for i in list.size():
				var from := list[i].origin
				var slant := bend.slant(from.x, from.z)
				var along_x := on_x(bend.rect, from)
				var aslant := slant.y if along_x else slant.x
				var turned := Basis(Vector3.UP, atan(-aslant if along_x else aslant))
				var stretch := Vector3.ONE  # as long as its wall is, which is on a slant
				if list == mouldings:
					stretch[0 if along_x else 2] = sqrt(1.0 + aslant * aslant)
				var made := turned * Basis.from_scale(stretch) * list[i].basis
				list[i] = Transform3D(made, bend.carry(from))


## A stretch of one face with one height: a house of a row, or the whole face.
class Front:
	var lo := 0.0
	var hi := 0.0
	var floors := 1
	var foot := 0.0  # where its ground floor starts
	var top := 0.0
	var storey := Layout.FLOOR_HEIGHT
	var house: Houses.House = null
	var is_end := false  # of a row, where no house turns its front
	var cut := Vector2.ZERO  # m its round corners take, at `lo` and at `hi`
	var back := 0.0  # m behind the building's own face

	func glazed(b: Solid, style: BarriStyle, far: bool) -> int:
		if not (is_equal_approx(lo, house.lo) and is_equal_approx(hi, house.hi)):
			return -1  # the end of a row has none
		return house.kind.bay_of(lo, hi, style.bay_width, HouseMesh.own_of(b, house), far)


static func add(root: Node3D, layout: Layout, style: BarriStyle) -> void:
	var nodes: Dictionary[String, Node3D] = {}
	for n in root.get_children():
		if n is Node3D and n.has_meta(GreyboxBuilder.META):
			nodes[str(n.get_meta(GreyboxBuilder.META))] = n
	var buildings: Array[Solid] = []
	for s in layout.drawn():
		if s.kind.id == "building" and is_zero_approx(fmod(s.yaw, PI * 0.5)):
			buildings.append(s)
	var balcony := _balcony_mesh(style.bay_width * 0.64, style.balcony_depth, style, false)
	var spare := _balcony_mesh(style.bay_width * 0.64, style.balcony_depth, style, true)
	var parapet := HouseFittings.parapet(style)
	var awning := HouseFittings.awning(style)
	var ac := HouseFittings.air_conditioner(AC_SIZE)
	var pot := _box_mesh(POT_SIZE, _mat(Color("#b5643c"), 0.85))
	var bush := SphereMesh.new()
	bush.radius = BUSH_RADIUS
	bush.height = BUSH_RADIUS * 1.7
	bush.radial_segments = 6
	bush.rings = 3
	bush.material = _mat(Color.WHITE, 0.9, true)
	var cloth := _box_mesh(CLOTH_SIZE, null)
	var lm := ShaderMaterial.new()
	lm.shader = LAUNDRY_SHADER
	cloth.surface_set_material(0, lm)
	var bracket := _bracket_mesh()
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	add_box(glass, Vector3(0.0, 0.05 - LANTERN_GLASS.y * 0.5, LANTERN_ARM), LANTERN_GLASS)
	var glass_mesh := glass.commit()
	var glow := StreetFurniture.lamp_glass()
	var stone := _box_mesh(Vector3.ONE, _mat(style.plinth.lightened(0.45), 0.8))
	var hill := _raised(layout)
	for bi in buildings.size():
		var node: Node3D = nodes.get(buildings[bi].id, null)
		if node == null:
			continue
		var at := _place(buildings, bi, style, hill)
		at.carry(buildings[bi].bend)
		var local := node.transform.affine_inverse()
		_multi(node, "Balconies", balcony, at.balconies, [], local, false)
		_multi(node, "BalconyShades", spare, at.balconies, [], local, true)
		var shades := node.get_node_or_null("BalconyShades") as GeometryInstance3D
		if shades != null:
			shades.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		_multi(node, "Parapets", parapet, at.solids, at.solid_cols, local, true)
		_multi(node, "Awnings", awning, at.awnings, at.awning_cols, local, true)
		_multi(node, "AcUnits", ac, at.acs, [], local, true)
		_multi(node, "Pots", pot, at.pots, [], local, false)
		_multi(node, "Plants", bush, at.bushes, at.bush_cols, local, false)
		_multi(node, "Laundry", cloth, at.cloths, at.cloth_cols, local, false)
		_multi(node, "Lanterns", bracket, at.lanterns, [], local, true)
		_multi(node, "Mouldings", stone, at.mouldings, [], local, true)
		_multi(node, "LanternGlass", glass_mesh, at.lanterns, [], local, false, glow)


## The ground that stands over the streets' own level: a hill's.
static func _raised(layout: Layout) -> Array[Solid]:
	var out: Array[Solid] = []
	for s in layout.solids:
		if s.kind.shape == KindRecord.Shape.GROUND and s.top() > layout.ground_y + 1.0:
			out.append(s)
	return out


## Where every detail of one building goes, in world space.
static func _place(
	buildings: Array[Solid], bi: int, style: BarriStyle, hill: Array[Solid]
) -> Placed:
	var at := Placed.new()
	var b := buildings[bi]
	for face in 4:
		var out := _normal(face)
		var along_x := absf(out.z) > 0.5
		var c := b.center
		var lo := (c.x - b.half.x) if along_x else (c.z - b.half.z)
		var hi := (c.x + b.half.x) if along_x else (c.z + b.half.z)
		var wall := c + Vector3(out.x * b.half.x, 0.0, out.z * b.half.z)
		var facing := Basis.looking_at(-out, Vector3.UP)
		for f in _fronts(b, style, face, lo, hi):
			var landmark := f.house != null and f.house.landmark
			if f.house != null and not landmark:  # the building's own corners
				f.cut.x = HouseMesh.ROUND if f.lo < lo + 0.01 else 0.0
				f.cut.y = HouseMesh.ROUND if f.hi > hi - 0.01 else 0.0
			if style.houses == null or f.house.kind.cornice and not landmark:
				_mouldings(at, buildings, bi, face, f)
			if landmark:
				continue
			_bays(at, buildings, bi, style, hill, face, f, wall - out * f.back, facing, lo, hi)
	return at


## The stretches of one face: a house each where the barri builds in rows.
static func _fronts(b: Solid, style: BarriStyle, face: int, lo: float, hi: float) -> Array[Front]:
	var out: Array[Front] = []
	if style.houses == null:
		var f := Front.new()
		f.lo = lo
		f.hi = hi
		f.floors = roundi(b.half.y * 2.0 / Layout.FLOOR_HEIGHT)
		f.foot = b.bottom() + 0.15
		f.top = b.top()
		out.append(f)
		return out
	for one in style.houses.rows(b, style):
		if one.along_x == (absf(_normal(face).z) > 0.5):
			if not _on_face(b, one, face):
				continue
			for h in one.houses:
				var f := _front(b, style, h, h.lo, h.hi)
				f.back = h.back
				out.append(f)
			continue
		var end := 1 if _is_far(face) else -1
		# the end of a row is its last house's, and nothing hangs on a mural
		if not one.inside and not WallArt.painted(b, style, one, end):
			var last := one.houses[-1] if end > 0 else one.houses[0]
			var f := _front(b, style, last, one.near, one.far)
			f.is_end = true
			out.append(f)
	return out


static func _is_far(face: int) -> bool:
	var out := _normal(face)
	return out.x + out.z > 0.0


## Whether a row stands along this face of its building, not the far one.
static func _on_face(b: Solid, row: Houses.Row, face: int) -> bool:
	var mid := b.center.z if row.along_x else b.center.x
	var half := b.half.z if row.along_x else b.half.x
	return row.far > mid + half - 0.01 if _is_far(face) else row.near < mid - half + 0.01


static func _front(b: Solid, style: BarriStyle, h: Houses.House, lo: float, hi: float) -> Front:
	var f := Front.new()
	f.lo = lo
	f.hi = hi
	f.floors = h.storeys - (1 if h.roof == "attic" else 0)
	f.foot = Houses.foot(b)
	f.storey = style.houses.storey
	f.top = f.foot + float(f.floors) * f.storey
	f.house = h
	return f


## What hangs off one stretch, bay by bay.
static func _bays(
	at: Placed,
	buildings: Array[Solid],
	bi: int,
	style: BarriStyle,
	hill: Array[Solid],
	face: int,
	f: Front,
	wall: Vector3,
	facing: Basis,
	lo: float,
	hi: float
) -> void:
	var b := buildings[bi]
	var bw := style.bay_width
	var depth := style.balcony_depth
	var balconies := style.balconies
	var units := style.ac_units
	var glazed := -1  # the bay with a glazed bay window, which has no balcony
	if f.house != null:
		var kind := f.house.kind
		depth *= kind.reach.y
		balconies = kind.balconies if kind.balconies >= 0.0 else balconies
		units = kind.ac_units if kind.ac_units >= 0.0 else units
		glazed = f.glazed(b, style, _is_far(face))
	var out := _normal(face)
	var along_x := absf(out.z) > 0.5
	# only the ends of the whole face are kept clear: houses meet on a bay
	var from := lo + EDGE if f.lo <= lo + 0.01 else f.lo - 0.01
	var to := hi - EDGE if f.hi >= hi - 0.01 else f.hi + 0.01
	for k in range(ceili(from / bw), floori(to / bw)):
		var a := (float(k) + 0.5) * bw
		var foot := Vector3(a, 0.0, wall.z) if along_x else Vector3(wall.x, 0.0, a)
		if _party_wall(buildings, bi, foot + out * NEIGHBOUR):
			continue
		if _roll([b.id, face, k, 0], 6) < style.wall_lanterns:
			var post := foot + facing.x * (bw * 0.5)
			at.lanterns.append(
				Transform3D(facing, post + Vector3(0.0, f.foot + LANTERN_Y - 0.15, 0.0))
			)
		var over := foot + out * depth * 0.5 + Vector3.UP * f.top
		var ground := Collide.floor_y(hill, over, -INF)
		for flr in range(1, f.floors):
			var y := f.foot + float(flr) * f.storey
			if y < ground + OVERHEAD:
				continue
			var key := [b.id, face, k, flr]
			var spot := Transform3D(facing, foot + Vector3(0.0, y + SILL * f.storey, 0.0))
			if _roll(key, 1) < units:
				var side := Vector3(foot.x, y + 1.25, foot.z)
				side += facing.x * (bw * 0.5) + out * (AC_SIZE.z * 0.5)
				at.acs.append(Transform3D(facing, side))
			if k == glazed or _roll(key, 0) >= balconies:
				continue
			HouseFittings.place(at, style, f, spot, key)
			if _roll(key, 2) < style.plants:
				for p in 1 + int(_roll(key, 3) * 3.0):
					var px := (float(p) - 1.0) * 0.4 - 0.1
					var pz := depth - 0.22
					at.pots.append(
						spot * Transform3D(Basis(), Vector3(px, SLAB_T + POT_SIZE.y * 0.5, pz))
					)
					var grow := 0.8 + 0.6 * _roll(key, 10 + p)
					var leaf := Basis().scaled(Vector3(grow, grow * 1.2, grow))
					at.bushes.append(spot * Transform3D(leaf, Vector3(px, 0.52 * grow + 0.2, pz)))
					at.bush_cols.append(LEAF_COLORS[int(_roll(key, 20 + p) * 4.0) % 4])
			if _roll(key, 4) < style.laundry:
				for w in 2 + int(_roll(key, 5) * 3.0):
					var wx := (float(w) - 1.5) * 0.42
					var tilt := Basis(Vector3.FORWARD, (_roll(key, 30 + w) - 0.5) * 0.12)
					var pos := Vector3(wx, RAIL_H + SLAB_T - CLOTH_SIZE.y * 0.5, depth + 0.06)
					at.cloths.append(spot * Transform3D(tilt, pos))
					var ci := int(_roll(key, 40 + w) * LAUNDRY_COLORS.size())
					at.cloth_cols.append(LAUNDRY_COLORS[ci % LAUNDRY_COLORS.size()])


## The cornice and string course along one face's free runs: a run is the
## bays with no party wall against them, carried round a free corner.
static func _mouldings(at: Placed, buildings: Array[Solid], bi: int, face: int, f: Front) -> void:
	var b := buildings[bi]
	var out := _normal(face)
	var along_x := absf(out.z) > 0.5
	var c := b.center
	var lo := f.lo
	var hi := f.hi
	var wall := c + Vector3(out.x * b.half.x, 0.0, out.z * b.half.z) - out * f.back
	var step := Layout.FLOOR_HEIGHT * 0.5
	var start := NAN
	var a := lo
	while true:
		var mid := minf(a + step * 0.5, hi)
		var foot := Vector3(mid, 0.0, wall.z) if along_x else Vector3(wall.x, 0.0, mid)
		var free := a < hi - 0.01 and not _party_wall(buildings, bi, foot + out * NEIGHBOUR)
		if free and is_nan(start):
			start = a
		elif not free and not is_nan(start):
			_run(at, out, along_x, wall, start, minf(a, hi), f)
			start = NAN
		if a >= hi:
			break
		a = minf(a + step, hi)


static func _run(
	at: Placed, out: Vector3, along_x: bool, wall: Vector3, from: float, to: float, f: Front
) -> void:
	var at_lo := from <= f.lo + 0.01
	var at_hi := to >= f.hi - 0.01
	var cut := Vector2(f.cut.x if at_lo else 0.0, f.cut.y if at_hi else 0.0)
	var courses: Array[Vector3] = []  # height, depth, centre y
	var y := f.top
	for k in CORNICE:
		courses.append(Vector3(k.x, k.y, y - k.x * 0.5))
		y -= k.x
	var reach := Vector2(CORNICE[0].y if at_lo else 0.0, CORNICE[0].y if at_hi else 0.0)
	for k in courses:
		var a0 := from + (cut.x if cut.x > 0.0 else -reach.x)
		_course(at, out, along_x, wall, a0, to - (cut.y if cut.y > 0.0 else -reach.y), k)
		if cut.x > 0.0 and not f.is_end:
			_round(at, out, along_x, wall, from, 1.0, k)
		if cut.y > 0.0 and not f.is_end:
			_round(at, out, along_x, wall, to, -1.0, k)
	if f.floors < 2:
		return
	if f.house == null:
		var band := Vector3(COURSE.x, COURSE.y, f.foot + f.storey - COURSE.x)
		_course(at, out, along_x, wall, from - reach.x, to + reach.y, band)
	elif f.is_end:  # HouseRelief draws it on the fronts and round the corners
		var size := HouseRelief.COURSE
		var band := Vector3(size.x, size.y, f.foot + f.storey - size.x)
		_course(at, out, along_x, wall, from + cut.x, to - cut.y, band)


## One straight course of stone, `k` its height, its depth and its middle's y.
static func _course(
	at: Placed, out: Vector3, along_x: bool, wall: Vector3, a0: float, a1: float, k: Vector3
) -> void:
	var size := Vector3(a1 - a0, k.x, k.y) if along_x else Vector3(k.y, k.x, a1 - a0)
	var mid := (a0 + a1) * 0.5
	var pos := Vector3(mid, k.z, wall.z) if along_x else Vector3(wall.x, k.z, mid)
	at.mouldings.append(Transform3D(Basis().scaled(size), pos + out * (k.y * 0.5)))


## A course round the corner at `edge`, the building `inward` of it along the
## wall, drawn with the front and not with the row's end, which may be a mural.
## The wall is round there (HouseCorner) and a straight course ran on past it.
static func _round(
	at: Placed, out: Vector3, along_x: bool, wall: Vector3, edge: float, inward: float, k: Vector3
) -> void:
	var along := (Vector3.RIGHT if along_x else Vector3.BACK) * inward
	var middle := Vector3(edge, k.z, wall.z) if along_x else Vector3(wall.x, k.z, edge)
	middle += (along - out) * HouseMesh.ROUND
	var step := PI * 0.5 / HouseCorner.STEPS
	var deep := k.y + INTO_WALL
	var wide := 2.0 * (HouseMesh.ROUND + k.y) * tan(step * 0.5)
	for i in HouseCorner.STEPS:
		var a := step * (i + 0.5)
		var way := out * cos(a) - along * sin(a)
		var turn := Basis(Vector3.UP, atan2(way.x, way.z))
		var pos := middle + way * (HouseMesh.ROUND + k.y - deep * 0.5)
		at.mouldings.append(Transform3D(turn * Basis.from_scale(Vector3(wide, k.x, deep)), pos))


## Instances under a building's node, so the camera fades them with it;
## skipped when there are none.
static func _multi(
	node: Node3D,
	label: String,
	mesh: Mesh,
	xforms: Array[Transform3D],
	colors: Array[Color],
	local: Transform3D,
	shadows: bool,
	override: Material = null
) -> void:
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	var placed: Array[Transform3D] = []
	for xf in xforms:
		placed.append(local * xf)
	MeshSpots.put_all(mm, placed)
	if mm.use_colors:
		for i in xforms.size():
			mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = label
	mmi.multimesh = mm
	mmi.material_override = override
	var scale := WebPerf.prop_range_scale(WebPerf.is_web(), WebPerf.is_phone())
	mmi.visibility_range_end = DETAIL_RANGE * scale
	mmi.visibility_range_end_margin = GreyboxBuilder.RANGE_MARGIN * scale
	if not shadows or WebPerf.is_phone():
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mmi)


static func _normal(face: int) -> Vector3:
	match face:
		0:
			return Vector3.RIGHT
		1:
			return Vector3.LEFT
		2:
			return Vector3.BACK
	return Vector3.FORWARD


static func _party_wall(buildings: Array[Solid], self_i: int, p: Vector3) -> bool:
	for i in buildings.size():
		if i == self_i:
			continue
		var o := buildings[i]
		if absf(p.x - o.center.x) <= o.half.x and absf(p.z - o.center.z) <= o.half.z:
			return true
	return false


## A repeatable 0..1 roll for one bay, storey and question.
static func _roll(key: Array, question: int) -> float:
	var h := hash(key + [question])
	return float(absi(h) % 10007) / 10007.0


static func _mat(col: Color, rough: float, instance_colors := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.vertex_color_use_as_albedo = instance_colors
	return m


static func _box_mesh(size: Vector3, mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	add_box(st, Vector3.ZERO, size)
	var mesh := st.commit()
	if mat != null:
		mesh.surface_set_material(0, mat)
	return mesh


## A wall plate and an arm out to the lantern's cap; the glass hangs below
## the arm's end. The wall at local z 0, the street toward +z.
static func _bracket_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var t := BAR * 2.4
	add_box(st, Vector3(0.0, 0.0, LANTERN_PLATE.z * 0.5), LANTERN_PLATE)
	add_box(st, Vector3(0.0, 0.12, LANTERN_ARM * 0.5), Vector3(t, t, LANTERN_ARM))
	add_box(st, Vector3(0.0, 0.0, LANTERN_ARM * 0.35), Vector3(t * 0.7, 0.26, t * 0.7))
	add_box(st, Vector3(0.0, 0.08, LANTERN_ARM), LANTERN_CAP)
	add_box(st, Vector3(0.0, 0.03 - LANTERN_GLASS.y, LANTERN_ARM), LANTERN_BASE)
	var mesh := st.commit()
	mesh.surface_set_material(0, _mat(Color("#23292e"), 0.5))
	return mesh


## A slab in stone and a railing in iron, the wall at local z 0, the street
## toward +z, the slab's underside at y 0.
## A balcony. The `spare` one casts the shadow, for every railing in the barri
## is drawn again in each shadow cascade.
static func _balcony_mesh(width: float, depth: float, style: BarriStyle, spare: bool) -> ArrayMesh:
	var slab := SurfaceTool.new()
	slab.begin(Mesh.PRIMITIVE_TRIANGLES)
	add_box(slab, Vector3(0.0, SLAB_T * 0.5, depth * 0.5), Vector3(width, SLAB_T, depth))
	var mesh := slab.commit()
	mesh.surface_set_material(0, _mat(style.plinth.lightened(0.12), 0.85))
	var rail := SurfaceTool.new()
	rail.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := SLAB_T + RAIL_H
	var t := BAR * 2.0
	add_box(rail, Vector3(0.0, top, depth - BAR), Vector3(width, t * 1.4, t * 1.4))
	if not spare:
		add_box(rail, Vector3(0.0, SLAB_T + 0.12, depth - BAR), Vector3(width, t, t))
	for side: float in [-1.0, 1.0]:
		var sx := side * (width * 0.5 - BAR)
		add_box(rail, Vector3(sx, top, depth * 0.5), Vector3(t * 1.4, t * 1.4, depth))
	var bars := maxi(4, roundi(width / 0.18))
	for i in range(0, bars + 1, 3 if spare else 1):
		var x := -width * 0.5 + BAR + (width - t) * float(i) / float(bars)
		var bar_at := Vector3(x, SLAB_T + RAIL_H * 0.5, depth - BAR)
		add_box(rail, bar_at, Vector3(t * 0.7, RAIL_H, t * 0.7), false)
	for i in 0 if spare else 2:
		var x := (float(i) - 0.5) * width * 0.5
		add_box(
			rail,
			Vector3(x, SLAB_T + RAIL_H * 0.55, depth - BAR),
			Vector3(width * 0.18, 0.16, t * 0.6)
		)
	rail.commit(mesh)
	mesh.surface_set_material(1, _mat(Color("#23292e"), 0.5))
	return mesh


## A box's faces; without caps, the top and bottom are left off (bars).
static func add_box(st: SurfaceTool, c: Vector3, size: Vector3, caps := true) -> void:
	var h := size * 0.5
	var faces := [
		[Vector3.RIGHT, Vector3.BACK, Vector3.UP],
		[Vector3.LEFT, Vector3.FORWARD, Vector3.UP],
		[Vector3.UP, Vector3.RIGHT, Vector3.BACK],
		[Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD],
		[Vector3.BACK, Vector3.LEFT, Vector3.UP],
		[Vector3.FORWARD, Vector3.RIGHT, Vector3.UP],
	]
	for f: Array in faces:
		var n: Vector3 = f[0]
		if not caps and absf(n.y) > 0.5:
			continue
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var o := c + n * h
		var du := u * h
		var dv := v * h
		var quad: Array[Vector3] = [o - du - dv, o + du - dv, o + du + dv, o - du + dv]
		var uvs: Array[Vector2] = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for idx: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.set_uv(uvs[idx])
			st.add_vertex(quad[idx])
