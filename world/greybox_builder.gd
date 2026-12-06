class_name GreyboxBuilder
extends RefCounted
## Builds untextured geometry and colliders for a Layout: one mesh per
## solid, and a static collider for every solid whose record blocks bodies.
## Each built node carries the solid's id as meta `solid_id`, which the
## audit (LayoutAudit) and debug overlays read. Final art replaces the
## meshes; the colliders stay.

const META := "solid_id"
const POLE_SIDES := 12


static func build(layout: Layout) -> Node3D:
	var root := Node3D.new()
	root.name = "Greybox"
	var materials: Dictionary[String, StandardMaterial3D] = {}
	for s in layout.solids:
		if not materials.has(s.kind.id):
			var m := StandardMaterial3D.new()
			m.albedo_color = s.kind.color
			m.roughness = 0.9
			materials[s.kind.id] = m
		var node := Node3D.new()
		node.name = s.id.validate_node_name()
		node.transform = Transform3D(Basis(Vector3.UP, s.yaw), s.center)
		node.set_meta(META, s.id)
		var mesh := MeshInstance3D.new()
		mesh.mesh = _mesh(s)
		mesh.material_override = materials[s.kind.id]
		mesh.transform = _shape_offset(s)
		mesh.set_meta(META, s.id)
		node.add_child(mesh)
		if s.kind.is_solid():
			var body := StaticBody3D.new()
			body.set_meta(META, s.id)
			var col := CollisionShape3D.new()
			col.shape = _collider(s)
			col.transform = _shape_offset(s)
			body.add_child(col)
			node.add_child(body)
		root.add_child(node)
	return root


## Cylinders are built along +y; a bar lies along local x.
static func _shape_offset(s: Solid) -> Transform3D:
	if s.kind.shape == KindRecord.Shape.BAR:
		return Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO)
	return Transform3D.IDENTITY


static func _mesh(s: Solid) -> Mesh:
	match s.kind.shape:
		KindRecord.Shape.POLE, KindRecord.Shape.BAR:
			var c := CylinderMesh.new()
			c.top_radius = s.radius()
			c.bottom_radius = s.radius()
			c.height = _length(s)
			c.radial_segments = POLE_SIDES
			return c
		_:
			var b := BoxMesh.new()
			b.size = s.half * 2.0
			return b


static func _collider(s: Solid) -> Shape3D:
	match s.kind.shape:
		KindRecord.Shape.POLE, KindRecord.Shape.BAR:
			var c := CylinderShape3D.new()
			c.radius = s.radius()
			c.height = _length(s)
			return c
		_:
			var b := BoxShape3D.new()
			b.size = s.half * 2.0
			return b


## A cylinder's length: a pole's height, a bar's span.
static func _length(s: Solid) -> float:
	if s.kind.shape == KindRecord.Shape.BAR:
		return s.half.x * 2.0
	return s.half.y * 2.0
