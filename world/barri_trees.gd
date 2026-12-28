class_name BarriTrees
extends RefCounted
## Trees other than the plane (docs/specs/barri-style.md, Street furniture):
## which tree a solid is, and the umbrella pine of Montjuïc's and Park
## Güell's slopes and the date palm of the seafront. The plane tree is
## StreetFurniture's.

const FROND_SHADER := preload("res://world/shaders/palm_frond.gdshader")

const PINE_BARK := Color("#7b5a45")
const PINE_NEEDLES := Color("#3f5a2e")
## An umbrella crown: wide, flat, dark; its blobs squashed to a lid.
const PINE_SQUASH := Vector3(1.0, 0.38, 1.0)
const PINE_RING := 7
const PINE_SHAPES := 5
const OAK_BARK := Color("#5d5044")
const OAK_LEAVES := Color("#4c6a34")
const OAK_SHAPES := 4  # crowns shared by a whole forest
const OAK_BLOBS := 11
const CYPRESS := Color("#38542f")
const CYPRESS_FROM := 1.95  # m over the ground
const CYPRESS_STRETCH := Vector3(1.0, 1.5, 1.0)
const CYPRESS_PARTS := 14
const PALM_BARK := Color("#8b6f52")
const PALM_BOOTS := Color("#a5845a")  # the cut stubs under the crown
const DATES := Color("#c98a3a")
const FRONDS := 30
const LEAFLETS := 15  # pairs along a frond
const FROND_LENGTH := 2.7  # m, on a 6 m palm
const LEAFLET := 0.62  # m, the longest
const BLOSSOM := Color("#e7a9b8")
const GOLDEN_ANGLE := 2.39996
const PALM_STUB := Vector3(0.09, 0.2, 0.05)
const DATE_BUNCH := Vector3(0.8, 1.5, 0.8)
const PALM_SIDES := 9

static var _pines: Dictionary[int, Mesh] = {}


## Which tree `s` is drawn as: its variant or a palm_ id names one,
## otherwise its barri's street tree.
static func kind_of(s: Solid, style: BarriStyle) -> String:
	if s.variant in BarriStyle.TREES:
		return s.variant
	if s.id.begins_with("palm_"):
		return "palm"
	return style.tree


## A stone pine: the pole is its bare trunk; two limbs fork out under a
## broad flat crown that leans with them, dark green above, darker below.
static func pine(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var grow := s.half.y / 3.0
	var h := absi(s.id.hash())
	var shape := h % PINE_SHAPES
	if not _pines.has(shape):
		_pines[shape] = _pine_crown(shape)
	var crown := MeshInstance3D.new()
	crown.name = "Crown"
	crown.mesh = _pines[shape]
	crown.set_surface_override_material(0, _foliage(cache))
	crown.set_surface_override_material(1, _mat(cache, "_pine_bark", PINE_BARK))
	crown.scale = Vector3.ONE * grow
	crown.rotation.y = float(h % 360) * PI / 180.0
	crown.position = Vector3.UP * s.half.y
	node.add_child(crown)


## What stands on a trunk, its needles and then its two limbs, for a pine 6 m
## tall that leans along z. A wood of them shares PINE_SHAPES.
static func _pine_crown(shape: int) -> ArrayMesh:
	var h := shape * 7919 + 13
	var needles := SurfaceTool.new()
	needles.begin(Mesh.PRIMITIVE_TRIANGLES)
	var over := Vector3.UP + Vector3.BACK * 0.7
	var blobs: Array[Array] = [[Vector3.ZERO, 1.7]]
	for i in PINE_RING:
		var yaw := float(i) * TAU / float(PINE_RING) + float((h >> i) % 5) * 0.09
		var reach := 2.3 + float((h >> (i + 2)) % 4) * 0.18
		blobs.append(
			[Vector3(sin(yaw) * reach, -0.15 + float(i % 2) * 0.2, cos(yaw) * reach), 1.15]
		)
	for b in blobs:
		var at: Vector3 = b[0]
		var r: float = b[1]
		var sp := SphereMesh.new()
		sp.radius = r
		sp.height = r * 2.0
		sp.radial_segments = 8
		sp.rings = 4
		needles.append_from(sp, 0, Transform3D(Basis().scaled(PINE_SQUASH), over + at))
	var limbs := SurfaceTool.new()
	limbs.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 2:
		var tilt := Basis(Vector3.UP, 0.7 if i == 0 else -0.9) * Basis(Vector3.RIGHT, 0.75)
		var c := CylinderMesh.new()
		c.top_radius = 0.05
		c.bottom_radius = 0.11
		c.height = 2.2
		c.radial_segments = 6
		limbs.append_from(c, 0, Transform3D(tilt, Vector3.DOWN * 0.6 + tilt.y))
	return limbs.commit(needles.commit())


## A holm oak: a short dark trunk under a round, close crown, evergreen. A
## forest of them shares OAK_SHAPES crowns, turned and stretched.
## In bloom it is a cherry.
static func oak(
	node: Node3D,
	s: Solid,
	cache: Dictionary[String, Material],
	meshes: Dictionary[String, Mesh],
	leaves := OAK_LEAVES
) -> void:
	var h := absi(s.id.hash())
	var key := "oak_crown_%d" % (h % OAK_SHAPES)
	var paint := "_oak_leaves " + leaves.to_html()
	if not cache.has(paint):
		var sm := ShaderMaterial.new()
		sm.shader = StreetFurniture.FOLIAGE_SHADER
		sm.set_shader_parameter("leaf_dark", leaves.darkened(0.5 if leaves == OAK_LEAVES else 0.14))
		sm.set_shader_parameter("leaf_light", leaves.lightened(0.14))
		sm.set_shader_parameter("sway_amp", 0.02)
		cache[paint] = sm
	if not meshes.has(key):
		meshes[key] = _oak_crown(h % OAK_SHAPES)
	var tall := s.half.y * 2.0
	var crown := MeshInstance3D.new()
	crown.mesh = meshes[key]
	crown.material_override = cache[paint]
	crown.name = "Crown"
	var wide := tall * (0.9 + 0.05 * float((h >> 5) % 5))
	crown.scale = Vector3(wide, tall, wide)
	crown.rotation.y = float((h >> 3) % 360) * PI / 180.0
	crown.position = Vector3.DOWN * s.half.y
	node.add_child(crown)


## One a metre tall from the ground: lumps round a dome that starts over
## anybody's head.
static func _oak_crown(shape: int) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in OAK_BLOBS:
		var f := (k + 0.5) / OAK_BLOBS
		var a := GOLDEN_ANGLE * (k + shape * 3)
		var out := 0.3 * sqrt(1.0 - f * f) * (0.8 + 0.25 * absf(sin(k * 1.3 + shape)))
		var r := lerpf(0.2, 0.16, f) * (0.9 + 0.2 * absf(cos(k * 2.1 + shape)))
		var ball := SphereMesh.new()
		ball.radius = r
		ball.height = r * 1.7
		ball.radial_segments = 9
		ball.rings = 5
		var at := Vector3(sin(a) * out, 0.58 + 0.34 * f, cos(a) * out)
		st.append_from(ball, 0, Transform3D(Basis(Vector3.UP, a), at))
	return st.commit()


## A cypress: a dark flame of a crown from over anybody's head to the tip,
## uneven round its sides.
static func cypress(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var key := "_cypress_leaves"
	if not cache.has(key):
		var sm := ShaderMaterial.new()
		sm.shader = StreetFurniture.FOLIAGE_SHADER
		sm.set_shader_parameter("leaf_dark", CYPRESS.darkened(0.4))
		sm.set_shader_parameter("leaf_light", CYPRESS.lightened(0.06))
		sm.set_shader_parameter("sway_amp", 0.02)
		cache[key] = sm
	var h := absi(s.id.hash())
	var foot := CYPRESS_FROM - s.half.y
	var tall := s.half.y * 2.0 - CYPRESS_FROM + 1.0 + float(h % 5) * 0.35
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in CYPRESS_PARTS:
		var f := k / (CYPRESS_PARTS - 1.0)
		var r := 0.74 * pow(sin(PI * (0.2 + 0.78 * f)), 0.75)
		var ball := SphereMesh.new()
		ball.radius = maxf(r, 0.14)
		ball.height = ball.radius * 2.0
		ball.radial_segments = 10
		ball.rings = 5
		var a := GOLDEN_ANGLE * k + float(h % 9)
		var at := Vector3(sin(a) * 0.07, foot + 0.6 + (tall - 0.8) * f, cos(a) * 0.07)
		var turned := Basis(Vector3.UP, a).scaled_local(CYPRESS_STRETCH)
		st.append_from(ball, 0, Transform3D(turned, at))
	var crown := MeshInstance3D.new()
	crown.mesh = st.commit()
	crown.material_override = cache[key]
	crown.name = "Crown"
	node.add_child(crown)


## A date palm's ringed trunk: the pole's one mesh, inside its radius.
static func palm_trunk(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	var key := "palm_trunk_%.2f_%.2f" % [s.half.x, s.half.y]
	if not meshes.has(key):
		var r := s.radius()
		var profile := PackedVector2Array([Vector2(r, -s.half.y)])
		var rings := maxi(4, roundi(s.half.y * 2.0 / 0.24))
		for k in rings:
			var f := float(k) / rings
			var y := lerpf(-s.half.y, s.half.y, f)
			var wide := r * lerpf(1.0, 0.84, smoothstep(0.0, 0.25, f))
			profile.append(Vector2(wide * 0.88, y + 0.02))
			profile.append(Vector2(wide, y + s.half.y * 2.0 / rings - 0.02))
		var t := ToyMesh.new()
		t.lathe(_mat(cache, "_palm_bark", PALM_BARK), profile, Vector3.ZERO, PALM_SIDES)
		meshes[key] = t.mesh()
	return meshes[key]


## The palm's crown over its trunk: cut stubs, hanging dates and arching
## fronds, the young ones upright and the old ones drooping and dry.
static func palm(
	node: Node3D, s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> void:
	var mi := palm_top(s.half.y / 3.0, s.radius(), cache, meshes)
	mi.position = Vector3(0.0, s.half.y, 0.0)
	mi.rotation.y = float(absi(s.id.hash()) % 360) * PI / 180.0
	node.add_child(mi)


## A palm's crown, `grow` times a 6 m one's, for a trunk `trunk` m thick.
static func palm_top(
	grow: float, trunk: float, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> MeshInstance3D:
	var key := "palm_crown_%.2f" % grow
	if not meshes.has(key):
		meshes[key] = _palm_crown(grow, trunk, cache)
	var mi := MeshInstance3D.new()
	mi.name = "Crown"
	mi.mesh = meshes[key]
	mi.visibility_range_end = GreyboxBuilder.RANGE_LARGE
	return mi


static func _palm_crown(grow: float, trunk: float, cache: Dictionary[String, Material]) -> Mesh:
	var t := ToyMesh.new()
	var boots := _mat(cache, "_palm_boots", PALM_BOOTS)
	var bulge := PackedVector2Array()
	for p: Vector2 in [
		Vector2(0.9, -0.5),
		Vector2(1.5, -0.25),
		Vector2(1.7, 0.0),
		Vector2(1.1, 0.25),
		Vector2(0, 0.4)
	]:
		bulge.append(Vector2(p.x * trunk, p.y * grow))
	t.lathe(boots, bulge, Vector3.ZERO, PALM_SIDES)
	for k in 18:
		var a := GOLDEN_ANGLE * k
		var out := Vector3(sin(a), 0.0, cos(a))
		var y := (-0.4 + 0.55 * float(k) / 18.0) * grow
		var lean := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.6)
		var stub := PALM_STUB * grow
		t.box(boots, stub, out * trunk * 1.45 + Vector3.UP * y, lean)
	var dates := _mat(cache, "_dates", DATES)
	for k in 5:
		var a := GOLDEN_ANGLE * 3.0 * k + 0.4
		var out := Vector3(sin(a), 0.0, cos(a))
		var tip := out * 0.62 * grow + Vector3.DOWN * 0.42 * grow
		var stem := PackedVector3Array(
			[Vector3.UP * 0.1 * grow, out * 0.45 * grow + Vector3.UP * 0.12 * grow, tip]
		)
		t.tube(dates, stem, 0.018 * grow, 5)
		t.ball(dates, 0.13 * grow, tip, DATE_BUNCH, 7)
	var leaves := _fronds(cache)
	for k in FRONDS:
		_frond(t, leaves, grow, float(k) / float(FRONDS - 1), GOLDEN_ANGLE * k)
	return t.mesh()


## One frond: a rib leaving the crown at an angle its `age` sets (0 young
## and upright, 1 old and hanging) and bending under its own weight, with a
## V of leaflets along it.
static func _frond(t: ToyMesh, mat: Material, grow: float, age: float, yaw: float) -> void:
	var out := Vector3(sin(yaw), 0.0, cos(yaw))
	var side := Vector3(out.z, 0.0, -out.x)
	var pitch := lerpf(1.25, -0.35, pow(age, 0.8))
	var bend := lerpf(1.1, 1.5, age)
	var span := FROND_LENGTH * grow * lerpf(0.72, 1.0, sin(PI * minf(age + 0.2, 1.0)))
	var at := out * 0.12 * grow + Vector3.UP * 0.12 * grow
	var step := span / LEAFLETS
	for i in LEAFLETS:
		var f := float(i) / float(LEAFLETS - 1)
		var a := pitch - bend * f * f
		var dir := out * cos(a) + Vector3.UP * sin(a)
		var up := Vector3.UP * cos(a) - out * sin(a)
		var next := at + dir * step
		var rib := 0.035 * grow * (1.0 - 0.7 * f)
		var u0 := Vector2(f, age)
		var u1 := Vector2(minf(f + 1.0 / LEAFLETS, 1.0), age)
		t.leaf(mat, [at - side * rib, at + side * rib, next], up, [u0, u0, u1])
		var long := LEAFLET * grow * (0.25 + 0.75 * sin(PI * (0.1 + 0.8 * f)))
		for hand: float in [-1.0, 1.0]:
			var droop := 0.28 + 0.35 * f
			var tip := at + side * hand * long * 0.86 + dir * long * 0.55 + up * long * 0.12
			tip += Vector3.DOWN * long * droop
			var normal := (up - side * hand * 0.35).normalized()
			t.leaf(
				mat, [at - dir * step * 0.15, next + dir * step * 0.1, tip], normal, [u0, u1, u1]
			)
		at = next


static func _fronds(cache: Dictionary[String, Material]) -> Material:
	var key := "_palm_fronds"
	if not cache.has(key):
		var sm := ShaderMaterial.new()
		sm.shader = FROND_SHADER
		cache[key] = sm
	return cache[key]


static func _foliage(cache: Dictionary[String, Material]) -> Material:
	var key := "_pine_needles"
	if not cache.has(key):
		var sm := ShaderMaterial.new()
		sm.shader = StreetFurniture.FOLIAGE_SHADER
		sm.set_shader_parameter("leaf_dark", PINE_NEEDLES.darkened(0.45))
		sm.set_shader_parameter("leaf_light", PINE_NEEDLES.lightened(0.08))
		sm.set_shader_parameter("sway_amp", 0.03)
		cache[key] = sm
	return cache[key]


static func _mat(cache: Dictionary[String, Material], key: String, col: Color) -> Material:
	if not cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = 0.92
		cache[key] = m
	return cache[key]
