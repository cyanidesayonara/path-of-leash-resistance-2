class_name BarriTrees
extends RefCounted
## Trees other than the plane (docs/specs/barri-style.md, Street furniture):
## which tree a solid is, and the umbrella pine of Montjuic's and Park
## Guell's slopes. The plane tree is StreetFurniture's; the palm is
## BarcelonaDressing's.

const PINE_BARK := Color("#7b5a45")
const PINE_NEEDLES := Color("#3f5a2e")
## An umbrella crown: wide, flat, dark; its blobs squashed to a lid.
const PINE_SQUASH := Vector3(1.0, 0.38, 1.0)
const PINE_RING := 7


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
	var top := s.half.y
	var h := absi(s.id.hash())
	var turn := float(h % 360) * PI / 180.0
	var lean := Vector3(sin(turn), 0.0, cos(turn)) * 0.7 * grow
	var bark := _mat(cache, "_pine_bark", PINE_BARK)
	for i in 2:
		var yaw := turn + (0.7 if i == 0 else -0.9)
		var tilt := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.75)
		var limb := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.05 * grow
		c.bottom_radius = 0.11 * grow
		c.height = 2.2 * grow
		c.radial_segments = 6
		limb.mesh = c
		limb.material_override = bark
		limb.transform = Transform3D(tilt, Vector3(0.0, top - 0.6 * grow, 0.0) + tilt.y * grow)
		node.add_child(limb)
	var needles := _foliage(cache)
	var crown := MeshInstance3D.new()
	var blobs: Array[Array] = [[Vector3.ZERO, 1.7]]
	for i in PINE_RING:
		var yaw := turn + float(i) * TAU / float(PINE_RING) + float((h >> i) % 5) * 0.09
		var reach := 2.3 + float((h >> (i + 2)) % 4) * 0.18
		blobs.append(
			[Vector3(sin(yaw) * reach, -0.15 + float(i % 2) * 0.2, cos(yaw) * reach), 1.15]
		)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in blobs:
		var at: Vector3 = b[0]
		var r: float = b[1]
		var sp := SphereMesh.new()
		sp.radius = r * grow
		sp.height = r * grow * 2.0
		sp.radial_segments = 8
		sp.rings = 4
		st.append_from(sp, 0, Transform3D(Basis().scaled(PINE_SQUASH), at * grow))
	crown.mesh = st.commit()
	crown.material_override = needles
	crown.name = "Crown"
	crown.position = Vector3(0.0, top + 1.0 * grow, 0.0) + lean
	node.add_child(crown)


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
