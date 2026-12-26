class_name StringLights
extends RefCounted
## A string of warm bulbs hung over a terrace or a street (a garland whose
## variant is "bulbs"): a cable that sags between its ends and a bulb every
## arm's length, brighter in the evening (BarcelonaDressing.set_evening).

const VARIANT := "bulbs"
const EVERY := 0.62  # m
const SAG := 0.55  # m
const HANGS := 4.2  # m over the pavement
const BULB := 0.062  # m
const CABLE := 0.012  # m


static func dress(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	for own in node.get_children():
		if own is MeshInstance3D and own.has_meta(GreyboxBuilder.META):
			(own as MeshInstance3D).mesh = _cable(s, cache)
			(own as MeshInstance3D).material_override = null
			(own as MeshInstance3D).transform = Transform3D.IDENTITY
	var ball := SphereMesh.new()
	ball.radius = BULB
	ball.height = BULB * 2.3
	ball.radial_segments = 7
	ball.rings = 4
	var count := maxi(2, roundi(s.half.x * 2.0 / EVERY))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ball
	mm.instance_count = count
	for i in count:
		var at := _hang(s, (i + 0.5) / count) + Vector3.DOWN * (BULB * 1.4)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
	var bulbs := MultiMeshInstance3D.new()
	bulbs.name = "Bulbs"
	bulbs.multimesh = mm
	bulbs.material_override = FairFurniture.bulb_material(cache)
	bulbs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(bulbs)


static func _hang(s: Solid, share: float) -> Vector3:
	var u := share * 2.0 - 1.0
	return Vector3(s.half.x * u, SAG * (u * u - 1.0), 0.0)


static func _cable(s: Solid, cache: Dictionary[String, Material]) -> Mesh:
	var t := ToyMesh.new()
	var line := PackedVector3Array()
	for k in 13:
		line.append(_hang(s, k / 12.0))
	t.tube(ToyMesh.paint(cache, "_cable", Color("#25282c"), 0.8), line, CABLE, 4)
	return t.mesh()
