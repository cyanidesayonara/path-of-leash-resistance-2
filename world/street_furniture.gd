class_name StreetFurniture
extends RefCounted
## Street furniture in the barri's style (docs/specs/barri-style.md, Street
## furniture). A bench, bin, recycling container or bike dock is drawn as its
## solid's one mesh, built inside the solid's box, so LayoutAudit's one-mesh
## rule holds and nothing overhangs the collider. A tree or lamppost keeps
## its pole as the trunk or post and is dressed above it; at body height its
## dressing stays within the pole's slack.

const FOLIAGE_SHADER := preload("res://world/shaders/foliage_sway.gdshader")
const IRON := Color("#23292e")
const STEEL := Color("#6f7579")
const GLOW := Color("#ffe6a3")
const WOOD := Color("#9c6b3f")
const STONE := Color("#9d8d72")
const BARK := Color("#9a927a")  # plane-tree bark, grey-olive and peeling
const CONCRETE := Color("#bcb8ae")
const SEAT := Color("#8c7056")
const SOIL := Color("#4a3a2c")
const BIN_STEEL := Color("#7d8386")
const CONTAINER_BODY := Color("#55595a")
const GAUDI_RED := Color("#7a2a22")
const BRONZE := Color("#a8843a")
## Container lid colour by stream, as the city paints them.
const STREAMS: Dictionary[String, Color] = {
	"resta": Color("#4a4d4c"),
	"envasos": Color("#e0b526"),
	"paper": Color("#2f62a8"),
	"vidre": Color("#3f8a4a"),
	"organica": Color("#7a5534"),
}
const PIT := 1.2  # m, side of a tree pit
const TREES := preload("res://world/models/trees.glb")  # tools/sculpt/trees.py
const CROWNS := 3  # plane trees' crowns, turned and stretched
const DETAIL_RANGE := 90.0  # m
## Part sizes in meters (the parts are placed relative to the solid's box).
const COLUMN_ARM := Vector3(0.06, 0.06, 1.2)
const COLUMN_HEAD := Vector3(0.38, 0.14, 0.75)
const COLUMN_GLASS := Vector3(0.3, 0.03, 0.62)
const GAUDI_ARM := Vector3(0.05, 0.05, 0.75)
const GAUDI_WING := Vector3(0.03, 0.2, 0.28)
const BENCH_FRONT_LEG := Vector3(0.05, 0.44, 0.05)
const BENCH_BACK_LEG := Vector3(0.05, 0.84, 0.05)
const BENCH_RAIL := Vector3(0.05, 0.05, 0.5)
const BENCH_ARMREST := Vector3(0.05, 0.04, 0.42)
const BENCH_ARM_POST := Vector3(0.04, 0.22, 0.04)
const CONTAINER_FOOT := Vector3(0.1, 0.12, 0.1)
const CONTAINER_PEDAL := Vector3(0.5, 0.04, 0.12)

## The pole's own material for a tree or lamppost in this style; null for
## anything else, and for palms, which keep their kind colour.
static var _crowns: Dictionary[String, Mesh] = {}
static var _pits: Dictionary[String, Mesh] = {}


static func pole_material(
	cache: Dictionary[String, Material], s: Solid, style: BarriStyle
) -> Material:
	match s.kind.id:
		"tree":
			match BarriTrees.kind_of(s, style):
				"palm":
					return null
				"pine":
					return _mat(cache, "_pine_bark", BarriTrees.PINE_BARK, 0.92)
				"oak":
					return _mat(cache, "_oak_bark", BarriTrees.OAK_BARK, 0.95)
			return _mat(cache, "_bark", BARK, 0.9)
		"lamppost":
			if s.variant == "gaudi":
				return _mat(cache, "_gaudi_post", GAUDI_RED, 0.5, Color.BLACK, 0.3)
			if s.variant == PasseigFurniture.WAY:
				return PasseigFurniture.iron(cache)
			if lamp_of(s, style) != "lantern":
				return _mat(cache, "_steel", STEEL, 0.45, Color.BLACK, 0.5)
			return _mat(cache, "_sf_iron", IRON, 0.45, Color.BLACK, 0.35)
	return null


## The one mesh for a sculpted solid, in its node's frame; null when the
## kind is drawn as its plain shape.
static func mesh_for(
	s: Solid,
	style: BarriStyle,
	cache: Dictionary[String, Material],
	meshes: Dictionary[String, Mesh]
) -> Mesh:
	var key := ""
	match s.kind.id:
		"bench":
			if s.id.begins_with("trencadis_bench"):
				return null
			key = "bench_" + (s.variant if s.variant else style.bench)
		"bin":
			key = "bin"
		"container":
			key = "container_" + s.variant
		"bike_dock":
			key = "bike_dock_" + style.bikes
		_:
			return null
	key += "_%.2f_%.2f_%.2f" % [s.half.x, s.half.y, s.half.z]
	if not meshes.has(key) and s.variant == PasseigFurniture.WAY:
		meshes[key] = PasseigFurniture.bench(s.half, cache)
	if not meshes.has(key):
		var parts: Array[Array] = []
		match s.kind.id:
			"bench":
				if style.bench == "block":
					parts = _block_bench(s.half, cache)
				elif style.bench == "stone":
					parts = _stone_bench(s.half, cache)
				else:
					parts = _romantic_bench(s.half, cache)
			"bin":
				parts = _bin(s.half, cache)
			"container":
				parts = _container(s.half, s.variant, cache)
			"bike_dock":
				meshes[key] = BikeDocks.mesh(s.half, style.bikes, cache)
				return meshes[key]
		meshes[key] = _compose(parts)
	return meshes[key]


## Dressing above a tree's or lamppost's pole.
static func dress(
	node: Node3D, s: Solid, style: BarriStyle, cache: Dictionary[String, Material]
) -> void:
	match s.kind.id:
		"tree":
			if BarriTrees.kind_of(s, style) == "pine":
				BarriTrees.pine(node, s, cache)
			elif BarriTrees.kind_of(s, style) == "cypress":
				BarriTrees.cypress(node, s, cache)
			else:
				_plane_tree(node, s, style, cache)
			_tree_pit(node, s, style, cache)
		"lamppost":
			if s.variant == "gaudi":
				_gaudi_lamp(node, s, cache)
			elif s.variant == PasseigFurniture.WAY:
				node.add_child(PasseigFurniture.lamp(s, cache, _glow(cache)))
			elif lamp_of(s, style) == "mast":
				_mast_lamp(node, s, cache)
			elif lamp_of(s, style) == "column":
				_column_lamp(node, s, cache)
			else:
				_lantern_lamp(node, s, cache)


## Its own by its variant, otherwise its barri's.
static func lamp_of(s: Solid, style: BarriStyle) -> String:
	return s.variant if s.variant in BarriStyle.LAMPS else style.lamp


static func is_sculpted_tree(s: Solid, style: BarriStyle) -> bool:
	return s.kind.id == "tree" and BarriTrees.kind_of(s, style) != "palm"


## A London plane: forked limbs from about half height into a broad, uneven
## crown, two-toned in the barri's leaf colour.
static func _crown(n: int) -> Mesh:
	if _crowns.is_empty():
		var whole := TREES.instantiate()
		for mi: MeshInstance3D in whole.find_children("*", "MeshInstance3D", true, false):
			_crowns[str(mi.name)] = mi.mesh
		whole.free()
	return _crowns["crown_%d" % n]


static func _plane_tree(
	node: Node3D, s: Solid, style: BarriStyle, cache: Dictionary[String, Material]
) -> void:
	var grow := s.half.y / 3.0
	var top := s.half.y
	var h := absi(s.id.hash())
	var turn := float(h % 360) * PI / 180.0
	var bark := _mat(cache, "_bark", BARK, 0.9)
	var limbs: Array[Array] = []
	for i in 3:
		var yaw := turn + float(i) * TAU / 3.0
		var lean := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.6)
		var limb := _cylinder(0.06 * grow, 0.13 * grow, 2.6 * grow, 6)
		limbs.append(
			_part(limb, Vector3(0.0, top - 2.0 * grow, 0.0) + lean.y * 1.2 * grow, bark, lean)
		)
		if Seasons.is_bare(style.season):
			var foot := Vector3(0.0, top - 2.0 * grow, 0.0) + lean.y * 1.2 * grow
			limbs.append_array(Seasons.twigs(lean, foot, grow, h + i * 90, bark))
	var wood := _instance(_compose(limbs), null)
	wood.name = "Limbs"
	node.add_child(wood)
	if Seasons.is_bare(style.season):
		return
	var leaves := foliage(cache, Seasons.leaf(style.season, s.id, style.leaf_color), true)
	var canopy := _instance(_crown(h % CROWNS), leaves)
	canopy.scale = Vector3.ONE * grow * (0.94 + 0.03 * float((h >> 4) % 5))
	canopy.rotation.y = turn
	canopy.name = "Crown"
	canopy.position = Vector3(0.0, top + 0.4 * grow, 0.0)
	node.add_child(canopy)


## An iron grate (Gràcia) or a stone curb round bare soil (Gòtic): ground
## cover a curb high, walked over.
static func _tree_pit(
	node: Node3D, s: Solid, style: BarriStyle, cache: Dictionary[String, Material]
) -> void:
	if style.tree_pit == "none":
		return
	var key := "%s %.2f" % [style.tree_pit, s.half.y]
	if not _pits.has(key):
		_pits[key] = _pit(style, -s.half.y, cache)
	var mi := MeshInstance3D.new()
	mi.name = "Pit"
	mi.mesh = _pits[key]
	mi.visibility_range_end = DETAIL_RANGE
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)


static func _pit(style: BarriStyle, foot: float, cache: Dictionary[String, Material]) -> Mesh:
	var parts: Array[Array] = []
	if style.tree_pit == "grate":
		var iron := _mat(cache, "_grate", IRON.lightened(0.08), 0.6, Color.BLACK, 0.4)
		parts.append(_part(_boxm(Vector3(PIT, 0.02, PIT)), Vector3(0, foot + 0.01, 0), iron))
		for side: float in [-1.0, 1.0]:
			var edge := side * (PIT * 0.5 - 0.03)
			parts.append(
				_part(_boxm(Vector3(PIT, 0.05, 0.06)), Vector3(0, foot + 0.025, edge), iron)
			)
			parts.append(
				_part(_boxm(Vector3(0.06, 0.05, PIT)), Vector3(edge, foot + 0.025, 0), iron)
			)
		for k in 5:
			var z := (float(k) - 2.0) * 0.2
			parts.append(
				_part(_boxm(Vector3(PIT - 0.1, 0.035, 0.03)), Vector3(0, foot + 0.03, z), iron)
			)
	else:
		var stone := _mat(cache, "_pit_stone", STONE.darkened(0.08), 0.95)
		parts.append(
			_part(
				_boxm(Vector3(PIT - 0.1, 0.03, PIT - 0.1)),
				Vector3(0, foot + 0.015, 0),
				_mat(cache, "_soil", SOIL, 0.98)
			)
		)
		for side: float in [-1.0, 1.0]:
			var edge := side * (PIT * 0.5 - 0.06)
			parts.append(
				_part(_boxm(Vector3(PIT, 0.1, 0.12)), Vector3(0, foot + 0.05, edge), stone)
			)
			parts.append(
				_part(_boxm(Vector3(0.12, 0.1, PIT)), Vector3(edge, foot + 0.05, 0), stone)
			)
	return _compose(parts)


## Gràcia: a slim steel column with a flared foot and an arm holding a flat
## lamp head over the street.
static func _column_lamp(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var steel := _mat(cache, "_steel", STEEL, 0.45, Color.BLACK, 0.5)
	var foot := _instance(_cylinder(0.09, 0.15, 0.5, 10), steel)
	foot.position = Vector3(0.0, -s.half.y + 0.25, 0.0)
	node.add_child(foot)
	var yaw := float(absi(s.id.hash()) % 4) * PI * 0.5
	var arm_at := Basis(Vector3.UP, yaw)
	var arm := _instance(_boxm(COLUMN_ARM), steel)
	arm.transform = Transform3D(arm_at, Vector3(0.0, s.half.y - 0.05, 0.0) + arm_at.z * 0.55)
	node.add_child(arm)
	var head := _instance(_boxm(COLUMN_HEAD), steel)
	head.transform = Transform3D(arm_at, Vector3(0.0, s.half.y - 0.08, 0.0) + arm_at.z * 1.2)
	node.add_child(head)
	var glow := _instance(_boxm(COLUMN_GLASS), _glow(cache))
	glow.transform = Transform3D(arm_at, Vector3(0.0, s.half.y - 0.16, 0.0) + arm_at.z * 1.2)
	node.add_child(glow)


## The seafront's mast: four floodlights looking out and down from its top.
static func _mast_lamp(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var steel := _mat(cache, "_steel", STEEL, 0.45, Color.BLACK, 0.5)
	var foot := _instance(_cylinder(0.09, 0.17, 0.7, 10), steel)
	foot.position = Vector3(0.0, -s.half.y + 0.35, 0.0)
	node.add_child(foot)
	for k in 4:
		var turn := Basis(Vector3.UP, TAU * (k + 0.5) / 4.0) * Basis(Vector3.RIGHT, 0.9)
		var at := Vector3(0.0, s.half.y - 0.12 - 0.34 * (k % 2), 0.0) + turn.y * 0.24
		var can := _instance(_cylinder(0.17, 0.11, 0.34, 10), steel)
		can.transform = Transform3D(turn, at)
		node.add_child(can)
		var glass := _instance(_cylinder(0.145, 0.145, 0.02, 10), _glow(cache))
		glass.transform = Transform3D(turn, at + turn.y * 0.17)
		node.add_child(glass)


## Gòtic: a black cast-iron post on a fluted foot, crowned by a four-sided
## glass lantern under a pyramid cap.
static func _lantern_lamp(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var iron := _mat(cache, "_sf_iron", IRON, 0.45, Color.BLACK, 0.35)
	var foot := _instance(_cylinder(0.12, 0.22, 0.9, 8), iron)
	foot.position = Vector3(0.0, -s.half.y + 0.45, 0.0)
	node.add_child(foot)
	var collar := _instance(_cylinder(0.16, 0.16, 0.08, 8), iron)
	collar.position = Vector3(0.0, -s.half.y + 0.94, 0.0)
	node.add_child(collar)
	_lantern(node, Vector3(0.0, s.half.y, 0.0), 1.0, iron, cache)


## Plaça Reial's lampposts: a red-painted post with six arms of lanterns and
## a bronze helmet on top.
static func _gaudi_lamp(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var red := _mat(cache, "_gaudi_post", GAUDI_RED, 0.5, Color.BLACK, 0.3)
	var iron := _mat(cache, "_sf_iron", IRON, 0.45, Color.BLACK, 0.35)
	var bronze := _mat(cache, "_bronze", BRONZE, 0.35, Color.BLACK, 0.7)
	var foot := _instance(_cylinder(0.14, 0.25, 1.1, 6), iron)
	foot.position = Vector3(0.0, -s.half.y + 0.55, 0.0)
	node.add_child(foot)
	var ring_y := s.half.y - 0.7
	for i in 6:
		var yaw := float(i) * TAU / 6.0
		var out := Vector3(sin(yaw), 0.0, cos(yaw))
		var arm := _instance(_boxm(GAUDI_ARM), red)
		arm.transform = Transform3D(
			Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -0.35),
			Vector3(0.0, ring_y, 0.0) + out * 0.36 + Vector3.UP * 0.12
		)
		node.add_child(arm)
		_lantern(node, Vector3(0.0, ring_y + 0.3, 0.0) + out * 0.72, 0.62, iron, cache)
	var helmet := SphereMesh.new()
	helmet.radius = 0.24
	helmet.height = 0.3
	helmet.is_hemisphere = true
	helmet.radial_segments = 10
	helmet.rings = 4
	var h := _instance(helmet, bronze)
	h.position = Vector3(0.0, s.half.y + 0.05, 0.0)
	node.add_child(h)
	for side: float in [-1.0, 1.0]:
		var wing := _instance(_boxm(GAUDI_WING), bronze)
		wing.transform = Transform3D(
			Basis(Vector3.FORWARD, side * 0.5), Vector3(side * 0.22, s.half.y + 0.16, 0.0)
		)
		node.add_child(wing)


## A glass lantern sitting on `at`, its cap above.
static func _lantern(
	node: Node3D, at: Vector3, size: float, iron: Material, cache: Dictionary[String, Material]
) -> void:
	var glass := _instance(_cylinder(0.17 * size, 0.11 * size, 0.42 * size, 4), _glow(cache))
	glass.position = at + Vector3(0.0, 0.21 * size, 0.0)
	glass.rotation.y = PI * 0.25
	node.add_child(glass)
	var cap := _instance(_cylinder(0.02, 0.24 * size, 0.2 * size, 4), iron)
	cap.position = at + Vector3(0.0, 0.52 * size, 0.0)
	cap.rotation.y = PI * 0.25
	node.add_child(cap)


## Barcelona's park bench: wooden slats on cast-iron sides.
static func _romantic_bench(half: Vector3, cache: Dictionary[String, Material]) -> Array[Array]:
	var wood := _mat(cache, "_bench_wood", WOOD, 0.72)
	var iron := _mat(cache, "_sf_iron", IRON, 0.45, Color.BLACK, 0.35)
	var y0 := -half.y
	var w := half.x * 2.0 - 0.16
	var parts: Array[Array] = []
	for k in 4:
		var z := -0.17 + float(k) * 0.11
		parts.append(_part(_boxm(Vector3(w, 0.04, 0.09)), Vector3(0, y0 + 0.44, z), wood))
	var tilt := Basis(Vector3.RIGHT, -0.22)
	for k in 3:
		var y := y0 + 0.58 + float(k) * 0.1
		parts.append(
			_part(
				_boxm(Vector3(w, 0.08, 0.035)),
				Vector3(0, y, -half.z + 0.09 + float(k) * 0.02),
				wood,
				tilt
			)
		)
	for side: float in [-1.0, 1.0]:
		var x := side * (half.x - 0.14)
		parts.append(_part(_boxm(BENCH_FRONT_LEG), Vector3(x, y0 + 0.22, 0.2), iron))
		parts.append(
			_part(_boxm(BENCH_BACK_LEG), Vector3(x, y0 + 0.42, -half.z + 0.13), iron, tilt)
		)
		parts.append(_part(_boxm(BENCH_RAIL), Vector3(x, y0 + 0.4, -0.02), iron))
		parts.append(_part(_boxm(BENCH_ARMREST), Vector3(x, y0 + 0.66, 0.0), iron))
		parts.append(_part(_boxm(BENCH_ARM_POST), Vector3(x, y0 + 0.55, 0.2), iron))
	return parts


## A worn sandstone bench: one slab on two blocks.
static func _stone_bench(half: Vector3, cache: Dictionary[String, Material]) -> Array[Array]:
	var stone := _mat(cache, "_bench_stone", STONE, 0.95)
	var y0 := -half.y
	var parts: Array[Array] = []
	parts.append(
		_part(
			_boxm(Vector3(half.x * 2.0, 0.12, half.z * 2.0 - 0.08)), Vector3(0, y0 + 0.4, 0), stone
		)
	)
	for side: float in [-1.0, 1.0]:
		parts.append(
			_part(
				_boxm(Vector3(0.3, 0.34, half.z * 2.0 - 0.2)),
				Vector3(side * (half.x - 0.32), y0 + 0.17, 0),
				stone
			)
		)
	return parts


## The seafront's: a block of concrete with a timber seat let into it.
static func _block_bench(half: Vector3, cache: Dictionary[String, Material]) -> Array[Array]:
	var concrete := _mat(cache, "_bench_block", CONCRETE, 0.95)
	var wood := _mat(cache, "_bench_seat", SEAT, 0.8)
	var foot := -half.y
	var parts: Array[Array] = []
	parts.append(
		_part(
			_boxm(Vector3(half.x * 2.0, 0.4, half.z * 2.0 - 0.04)),
			Vector3(0, foot + 0.2, 0),
			concrete
		)
	)
	for k in 4:
		var plank := Vector3(half.x * 2.0 - 0.1, 0.045, 0.115)
		parts.append(_part(_boxm(plank), Vector3(0, foot + 0.42, (k - 1.5) * 0.13), wood))
	return parts


## The city's litter bin: a steel drum on a post.
static func _bin(half: Vector3, cache: Dictionary[String, Material]) -> Array[Array]:
	var steel := _mat(cache, "_bin_steel", BIN_STEEL, 0.4, Color.BLACK, 0.6)
	var iron := _mat(cache, "_sf_iron", IRON, 0.45, Color.BLACK, 0.35)
	var y0 := -half.y
	var parts: Array[Array] = []
	parts.append(
		_part(_cylinder(0.035, 0.035, half.y * 2.0, 6), Vector3(0, 0, -half.z + 0.06), iron)
	)
	parts.append(_part(_cylinder(0.22, 0.2, 0.56, 12), Vector3(0, y0 + 0.62, 0.02), steel))
	parts.append(_part(_cylinder(0.235, 0.235, 0.05, 12), Vector3(0, y0 + 0.92, 0.02), iron))
	parts.append(_part(_cylinder(0.12, 0.14, 0.03, 8), Vector3(0, y0 + 0.015, 0), iron))
	return parts


## A kerbside recycling container: a dark body, a lid and a band in its
## stream's colour, and a foot pedal.
static func _container(
	half: Vector3, stream: String, cache: Dictionary[String, Material]
) -> Array[Array]:
	var col: Color = STREAMS.get(stream, STREAMS["resta"])
	var body := _mat(cache, "_container_body", CONTAINER_BODY, 0.7)
	var lid := _mat(cache, "_stream_" + stream, col, 0.6)
	var iron := _mat(cache, "_sf_iron", IRON, 0.45, Color.BLACK, 0.35)
	var y0 := -half.y
	var parts: Array[Array] = []
	var bh := half.y * 2.0 - 0.26
	parts.append(
		_part(
			_boxm(Vector3(half.x * 2.0 - 0.04, bh, half.z * 2.0 - 0.06)),
			Vector3(0, y0 + 0.12 + bh * 0.5, 0),
			body
		)
	)
	parts.append(
		_part(
			_boxm(Vector3(half.x * 2.0, 0.1, half.z * 2.0)),
			Vector3(0, half.y - 0.08, 0),
			lid,
			Basis(Vector3.RIGHT, 0.06)
		)
	)
	parts.append(
		_part(
			_boxm(Vector3(half.x * 2.0 - 0.2, 0.22, 0.02)),
			Vector3(0, half.y - 0.42, half.z - 0.02),
			lid
		)
	)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			parts.append(
				_part(
					_boxm(CONTAINER_FOOT),
					Vector3(sx * (half.x - 0.12), y0 + 0.06, sz * (half.z - 0.12)),
					iron
				)
			)
	parts.append(_part(_boxm(CONTAINER_PEDAL), Vector3(0, y0 + 0.2, half.z - 0.06), iron))
	return parts


## One mesh from many primitive parts: one surface per material.
static func _compose(parts: Array[Array]) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	var order: Array[Material] = []
	for part in parts:
		var m: Mesh = part[0]
		var xf: Transform3D = part[1]
		var mat: Material = part[2]
		if not tools.has(mat):
			var fresh := SurfaceTool.new()
			fresh.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[mat] = fresh
			order.append(mat)
		var st: SurfaceTool = tools[mat]
		st.append_from(m, 0, xf)
	var out := ArrayMesh.new()
	for mat in order:
		var st: SurfaceTool = tools[mat]
		st.commit(out)
		out.surface_set_material(out.get_surface_count() - 1, mat)
	return out


static func _part(m: Mesh, at: Vector3, mat: Material, rot := Basis.IDENTITY) -> Array:
	return [m, Transform3D(rot, at), mat]


static func _boxm(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func _cylinder(top_r: float, bottom_r: float, h: float, sides: int) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top_r
	c.bottom_radius = bottom_r
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return c


static func _instance(m: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	return mi


static func foliage(cache: Dictionary[String, Material], leaf: Color, shaded := false) -> Material:
	var key := "_foliage_%s_%s" % [leaf.to_html(false), shaded]
	if not cache.has(key):
		var sm := ShaderMaterial.new()
		sm.shader = FOLIAGE_SHADER
		sm.set_shader_parameter("leaf_dark", leaf.darkened(0.42))
		sm.set_shader_parameter("leaf_light", leaf.lightened(0.12))
		sm.set_shader_parameter("sway_amp", 0.045)
		sm.set_shader_parameter("shaded", shaded)
		cache[key] = sm
	return cache[key]


## Glass for lanterns drawn outside a solid's node (on facades), one per
## build, so set_evening reaches it through material_override.
static func lamp_glass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = GLOW
	m.roughness = 0.2
	m.emission_enabled = true
	m.emission = GLOW
	m.emission_energy_multiplier = 1.4
	return m


## Lamp glass; BarcelonaDressing.set_evening turns its emission up at dusk.
static func _glow(cache: Dictionary[String, Material]) -> Material:
	return _mat(cache, "_lantern", GLOW, 0.2, GLOW)


static func _mat(
	cache: Dictionary[String, Material],
	key: String,
	col: Color,
	rough: float,
	emit := Color.BLACK,
	metal := 0.0
) -> Material:
	if not cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = rough
		m.metallic = metal
		if emit != Color.BLACK:
			m.emission_enabled = true
			m.emission = emit
			m.emission_energy_multiplier = 1.4
		cache[key] = m
	return cache[key]
