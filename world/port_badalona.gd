class_name PortBadalona
extends RefCounted
## What stands on Badalona's quay and at its pier (docs/specs/badalona.md), after
## the portfolio walk's: the port's name in blue letters, palms in white pots,
## and the bronze monkey on his bench with his bottle. Like CoastFurniture: a
## solid's one mesh stays inside its collider, and what overhangs is above a
## standing human.

const KINDS: Array[String] = ["monkey", "port_letters", "potted_palm"]
const WHITE := Color("#f1efe9")
const BLUE := Color("#2f7fcf")
const BENCH := Color("#b9b2a4")
const SOIL := Color("#4a3a2a")
const SEAT := 0.45  # m, as in tools/sculpt/statues.py
const KNEES := 0.28  # m from his middle to the bench's edge
const BIG := 1.2  # the monkey, over the size he is sculpted at
const HE_SITS := -0.42  # m along the bench from its middle: the rest is free
const PALM := 0.52  # of the street palm's crown
const PALM_TALL := 2.3  # m of trunk over its pot


static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if not s.kind.id in KINDS:
		return null
	var key := "port %s %s %.2f" % [s.kind.id, s.variant, s.half.x]
	if meshes.has(key):
		return meshes[key]
	var foot := Vector3.DOWN * s.half.y
	var t := ToyMesh.new()
	t.frame = Transform3D(Basis.IDENTITY, foot)
	match s.kind.id:
		"monkey":
			var stone := ToyMesh.paint(cache, "_port_bench", BENCH, 0.9)
			var front := KNEES * BIG - s.half.x * 0.25  # his shins hang in front of it
			var size := Vector3(front + s.half.x, SEAT * BIG, s.half.z * 2.0)
			t.box(stone, size, Vector3(front - size.x * 0.5, size.y * 0.5, 0.0))
			meshes[key] = _with_monkey(t.mesh(), foot + Vector3(-s.half.x * 0.25, 0.0, HE_SITS))
			return meshes[key]
		"port_letters":
			var white := ToyMesh.paint(cache, "_port_white", WHITE, 0.6)
			t.box(white, Vector3(s.half.x * 2.0, 0.55, s.half.z * 2.0), Vector3.UP * 0.275)
			meshes[key] = _with_name(t.mesh(), foot, cache)
			return meshes[key]
		"potted_palm":
			_pot(t, s, cache)
	meshes[key] = t.mesh()
	return meshes[key]


static func _with_monkey(out: ArrayMesh, at: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.append_from(Statues.mesh("monkey"), 0, Transform3D(Basis.from_scale(Vector3.ONE * BIG), at))
	st.commit(out)
	out.surface_set_material(out.get_surface_count() - 1, Statues.bronze())
	return out


static func _with_name(
	out: ArrayMesh, foot: Vector3, cache: Dictionary[String, Material]
) -> ArrayMesh:
	var blue := ToyMesh.paint(cache, "_port_blue", BLUE, 0.45)
	var stand := Transform3D(Basis.IDENTITY, foot)
	Lettering.onto(out, "BADALONA", 0.95, 0.34, stand.translated(Vector3.UP * 0.55), blue)
	var over := stand.translated(Vector3(-1.4, 1.62, 0.0))  # coord-ok
	Lettering.onto(out, "PORT", 0.95, 0.34, over, blue)
	return out


## A white pot, soil, and a slim trunk up out of it.
static func _pot(t: ToyMesh, s: Solid, cache: Dictionary[String, Material]) -> void:
	var white := ToyMesh.paint(cache, "_port_white", WHITE, 0.6)
	var r := s.radius()
	var tall := s.half.y * 2.0
	var shape := PackedVector2Array(
		[
			Vector2(0.0, 0.0),
			Vector2(r * 0.8, 0.0),
			Vector2(r, tall * 0.92),
			Vector2(r, tall),
			Vector2(r * 0.88, tall),
			Vector2(r * 0.86, tall * 0.9)
		]
	)
	t.lathe(white, shape, Vector3.ZERO, 18)
	var soil := ToyMesh.paint(cache, "_port_soil", SOIL, 1.0)
	t.cylinder(soil, r * 0.87, r * 0.87, 0.04, Vector3.UP * tall * 0.9, 16)


static func _over(named: String, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = named
	mi.mesh = mesh
	mi.position = at
	mi.visibility_range_end = GreyboxBuilder.RANGE_LARGE
	return mi


## A potted palm's trunk and crown, over its pot.
static func dress(
	node: Node3D, s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> void:
	var t := ToyMesh.new()
	var bark := ToyMesh.paint(cache, "_palm_bark", BarriTrees.PALM_BARK, 0.92)
	var trunk := PackedVector2Array([Vector2(0.15, 0.0)])
	for k in 9:
		var y := PALM_TALL * (k + 1) / 9.0
		trunk.append(Vector2(0.115, y - PALM_TALL / 9.0 + 0.02))
		trunk.append(Vector2(0.135, y))
	t.lathe(bark, trunk, Vector3.UP * s.half.y * 0.8, 9)
	node.add_child(_over("Trunk", t.mesh(), Vector3.ZERO))
	var crown := BarriTrees.palm_top(PALM, 0.12, cache, meshes)
	crown.position = Vector3.UP * (s.half.y * 0.8 + PALM_TALL)
	crown.rotation.y = float(absi(s.id.hash()) % 360) * PI / 180.0
	node.add_child(crown)
