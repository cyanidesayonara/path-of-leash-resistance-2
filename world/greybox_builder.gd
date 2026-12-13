class_name GreyboxBuilder
extends RefCounted
## Builds untextured geometry and colliders for a Layout: one mesh per
## solid, and a static collider for every solid whose record blocks bodies.
## Each built node carries the solid's id as meta `solid_id`, which the
## audit (LayoutAudit) and debug overlays read. Final art replaces the
## meshes; the colliders stay. Loose props (Layout.loose) become rigid
## bodies with meta `loose_id`, knocked about by the view's PropPushers.

const META := "solid_id"
const LOOSE_META := "loose_id"
const POLE_SIDES := 12
## Physics layers (bits). Static solids are on the default layer; loose
## props collide with them, each other and the pushers; nothing in the sim
## reads any of this.
const LAYER_STATIC := 1
const LAYER_LOOSE := 2
const LAYER_PUSHER := 4
const LOOSE_FRICTION := 0.8
const LOOSE_BOUNCE := 0.15


static func build(layout: Layout) -> Node3D:
	var root := Node3D.new()
	root.name = "Greybox"
	var materials: Dictionary[String, Material] = {}
	for s in layout.solids:
		var mat := BarcelonaDressing.material_for(materials, s)
		var node := Node3D.new()
		node.name = s.id.validate_node_name()
		node.transform = Transform3D(Basis(Vector3.UP, s.yaw), s.center)
		node.set_meta(META, s.id)
		var mesh := MeshInstance3D.new()
		mesh.mesh = _mesh(s)
		mesh.material_override = mat
		mesh.transform = _shape_offset(s)
		mesh.set_meta(META, s.id)
		node.add_child(mesh)
		BarcelonaDressing.dress_solid(node, s, materials)
		if s.kind.is_solid():
			var body := StaticBody3D.new()
			body.set_meta(META, s.id)
			var col := CollisionShape3D.new()
			col.shape = _collider(s)
			col.transform = _shape_offset(s)
			body.add_child(col)
			node.add_child(body)
		root.add_child(node)
	BarcelonaDressing.add_diorama_plinth(root, layout)
	var physics := PhysicsMaterial.new()
	physics.friction = LOOSE_FRICTION
	physics.bounce = LOOSE_BOUNCE
	for s in layout.loose:
		root.add_child(_loose(s, BarcelonaDressing.material_for(materials, s), physics))
	return root


## A loose prop as a rigid body, asleep until something touches it.
static func _loose(s: Solid, mat: Material, physics: PhysicsMaterial) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.name = s.id.validate_node_name()
	body.transform = Transform3D(Basis(Vector3.UP, s.yaw), s.center)
	body.set_meta(LOOSE_META, s.id)
	body.mass = s.kind.mass
	body.physics_material_override = physics
	body.collision_layer = LAYER_LOOSE
	body.collision_mask = LAYER_STATIC | LAYER_LOOSE | LAYER_PUSHER
	body.sleeping = true
	var mesh := MeshInstance3D.new()
	mesh.mesh = _mesh(s)
	mesh.material_override = mat
	mesh.set_meta(LOOSE_META, s.id)
	body.add_child(mesh)
	var col := CollisionShape3D.new()
	col.shape = _collider(s)
	body.add_child(col)
	return body


static func _material(
	materials: Dictionary[String, StandardMaterial3D], s: Solid
) -> StandardMaterial3D:
	if not materials.has(s.kind.id):
		var m := StandardMaterial3D.new()
		m.albedo_color = s.kind.color
		m.roughness = 0.9
		materials[s.kind.id] = m
	return materials[s.kind.id]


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
