class_name OcclusionFader
extends Node
## Fades out anything the registry marks camera_fade while it stands between
## the camera and what it looks at. Placeholder for the camera spec's dither
## step (docs/specs/camera.md): per-instance transparency, eased.

const FADED := 0.85  # 15% visible when in the way (docs/specs/camera.md)
const FADE_IN_TIME := 0.12  # s
const FADE_OUT_TIME := 0.4  # s
const NEAR_CUT := 1.5  # m, facade within this of near plane cuts away fully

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


## Eases each fadeable mesh towards faded while it stands between `camera`
## (and `second`, the other half's camera in a split screen) and any target.
func update(camera: Camera3D, targets: Array[Vector3], dt: float, second: Camera3D = null) -> void:
	var k_in := clampf(dt / FADE_IN_TIME, 0.0, 1.0)
	var k_out := clampf(dt / FADE_OUT_TIME, 0.0, 1.0)
	var eyes: Array[Vector3] = [camera.global_position]
	if second != null:
		eyes.append(second.global_position)
	for m in _meshes:
		var box := m.global_transform * m.get_aabb()
		var blocking := false
		var near := false
		for from in eyes:
			near = near or box.grow(NEAR_CUT).has_point(from)
			for t in targets:
				if not blocking and box.intersects_segment(from, t):
					blocking = true
		var want := 1.0 if near else (FADED if blocking else 0.0)
		m.transparency = lerpf(m.transparency, want, k_in if want > m.transparency else k_out)
