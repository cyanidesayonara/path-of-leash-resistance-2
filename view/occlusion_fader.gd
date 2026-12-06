class_name OcclusionFader
extends Node
## Fades out anything the registry marks camera_fade while it stands between
## the camera and what it looks at. Placeholder for the camera spec's dither
## step (docs/specs/camera.md): per-instance transparency, eased.

const FADED := 0.9  # GeometryInstance3D.transparency when in the way
const EASE := 10.0  # 1/s
const TARGET_LIFT := 0.5  # m, aim at the body, not the feet

var _meshes: Array[MeshInstance3D] = []


## Collects every camera_fade mesh under a GreyboxBuilder root.
func bind(greybox: Node, layout: Layout) -> void:
	var fades: Dictionary[String, bool] = {}
	for s in layout.solids:
		if s.kind.camera_fade:
			fades[s.id] = true
	for n in greybox.find_children("*", "MeshInstance3D", true, false):
		var id := str(n.get_meta(GreyboxBuilder.META, ""))
		if fades.has(id):
			_meshes.append(n as MeshInstance3D)


func update(camera: Camera3D, targets: Array[Vector3], dt: float) -> void:
	var k := 1.0 - exp(-EASE * dt)
	var from := camera.global_position
	for m in _meshes:
		var box := m.global_transform * m.get_aabb()
		var blocking := false
		for t in targets:
			if box.intersects_segment(from, t + Vector3.UP * TARGET_LIFT):
				blocking = true
				break
		m.transparency = lerpf(m.transparency, FADED if blocking else 0.0, k)
