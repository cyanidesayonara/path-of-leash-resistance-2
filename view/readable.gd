class_name Readable
extends RefCounted
## Things meant to be read or seen from a distance (backlog T14): place
## labels and skyline landmarks. Each is marked here with a kind and an id,
## and `measure` says how tall it is on a 1080p screen from a camera, and
## whether it is in frame and not hidden behind a building. A drive's
## `readable` step (DriveReadable) holds them to the floors below, which
## docs/ART_DIRECTION.md (Readable at a distance) states.

const GROUP := &"readable"
const KIND := &"readable_kind"
const ID := &"readable_id"
## On a node in the middle of a line of raised letters, along its x: how wide it
## is and how tall, as a label's line of text is (m).
const LINE := &"readable_line"
const SCREEN := Vector2(1920.0, 1080.0)
## The smallest on-screen height each kind may have, in 1080p pixels: a
## label's line of text, a landmark's height above the ground.
const FLOORS := {"place_label": 18.0, "place_name": 18.0, "landmark": 40.0}
## Heights up each column, as shares, that rays are cast to: a readable is
## seen when one of them is in frame and nothing solid is in the way.
const SAMPLES: Array[float] = [0.1, 0.3, 0.5, 0.7, 0.9]
## Columns sampled across each landmark mesh, and the height under which a
## mesh is ground (the sea), not something to see.
const COLUMNS := 5
const FLAT := 2.0
## Rays stop this short of their target, so the target is never its own hit.
const RAY_SHORT := 0.5


static func mark(node: Node3D, kind: String, id: String) -> void:
	node.add_to_group(GROUP)
	node.set_meta(KIND, kind)
	node.set_meta(ID, id)


## Every marked node in `tree`, in tree order.
static func all(tree: SceneTree) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for n in tree.get_nodes_in_group(GROUP):
		if n is Node3D and n.is_inside_tree():
			out.append(n)
	return out


## {id, kind, px, in_frame, seen, shown}: `px` its tallest column's height on
## screen, clipped to the screen, unrounded; `in_frame` a sample point is
## on screen (for a label, its whole line, end to end), `seen` one is on
## screen and no static collider is in the way. Colliders stand for what
## hides: a building the occlusion fader has faded still counts, and
## dressing without a collider does not.
static func measure(cam: Camera3D, node: Node3D, ground_y: float) -> Dictionary:
	var px := 0.0
	var in_frame := false
	var seen := false
	var see_through := node is Label3D and (node as Label3D).no_depth_test
	for col in _columns(cam, node, ground_y):
		px = maxf(px, _clipped_height(cam, col[0], col[1]))
		if not _whole_line_on_screen(cam, node, col):
			continue
		for share in SAMPLES:
			var p := col[0].lerp(col[1], share)
			if not _on_screen(cam, p):
				continue
			in_frame = true
			if not seen and (see_through or not _blocked(cam, p)):
				seen = true
	return {
		"id": str(node.get_meta(ID, node.name)),
		"kind": str(node.get_meta(KIND, "")),
		"px": px,
		"in_frame": in_frame,
		"seen": seen,
		"shown": node.is_visible_in_tree(),
	}


## "" when `m` meets its kind's floor and is seen, else why not.
static func judge(m: Dictionary) -> String:
	var kind: String = m["kind"]
	var floor_px: float = FLOORS.get(kind, 0.0)
	if not m.get("shown", true):
		return "not shown"
	if not m["in_frame"]:
		return "out of frame"
	if not m["seen"]:
		return "hidden behind something solid"
	var px: float = m["px"]
	if px < floor_px:
		return "%.1f px tall, the floor for a %s is %.0f px" % [px, kind, floor_px]
	return ""


## [bottom, top] pairs standing for what shows: a label's line of text,
## upright in the camera's frame when it is a billboard;
## for a landmark, COLUMNS across each of its meshes, along the mesh's
## own longer side, from the ground (or its foot, if higher) to its top,
## those shorter than FLAT left out.
static func _columns(cam: Camera3D, node: Node3D, ground_y: float) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	if node.has_meta(LINE):
		var line: Vector2 = node.get_meta(LINE)
		var tall := node.global_basis.y * line.y * 0.5
		out.append(PackedVector3Array([node.global_position - tall, node.global_position + tall]))
		return out
	if node is Label3D:
		var lbl := node as Label3D
		var half := lbl.font_size * lbl.pixel_size * lbl.global_basis.get_scale().y * 0.5
		var up := lbl.global_basis.y.normalized()
		if lbl.billboard != BaseMaterial3D.BILLBOARD_DISABLED:
			up = cam.global_basis.y.normalized()
		var at := lbl.global_position
		out.append(PackedVector3Array([at - up * half, at + up * half]))
		return out
	for mi in _meshes(node):
		var lb := mi.mesh.get_aabb()
		var c := lb.get_center()
		var along_x := lb.size.x >= lb.size.z
		for k in COLUMNS:
			var f := (k + 0.5) / COLUMNS - 0.5
			var at := (
				c + (Vector3(lb.size.x * f, 0, 0) if along_x else Vector3(0, 0, lb.size.z * f))
			)
			var bottom := mi.global_transform * Vector3(at.x, lb.position.y, at.z)
			var top := mi.global_transform * Vector3(at.x, lb.end.y, at.z)
			if top.y - maxf(bottom.y, ground_y) < FLAT:
				continue
			if bottom.y < ground_y:
				bottom = bottom.lerp(top, (ground_y - bottom.y) / (top.y - bottom.y))
			out.append(PackedVector3Array([bottom, top]))
	return out


## Each mesh under `node`.
static func _meshes(node: Node3D) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			out.append(n as MeshInstance3D)
	return out


## Whether a label's line is on screen at both ends and top and bottom:
## `col` its upright line at the centre, the width from its own box, along
## the camera's right when it is a billboard.
static func _whole_line_on_screen(cam: Camera3D, node: Node3D, col: PackedVector3Array) -> bool:
	var half_w := 0.0
	var right := node.global_basis.x.normalized()
	if node.has_meta(LINE):
		var line: Vector2 = node.get_meta(LINE)
		half_w = line.x * node.global_basis.get_scale().x * 0.5
	elif node is Label3D:
		var lbl := node as Label3D
		half_w = lbl.get_aabb().size.x * lbl.global_basis.get_scale().x * 0.5
		if lbl.billboard != BaseMaterial3D.BILLBOARD_DISABLED:
			right = cam.global_basis.x.normalized()
	else:
		return true
	var mid := col[0].lerp(col[1], 0.5)
	var ends := PackedVector3Array([col[0], col[1], mid - right * half_w, mid + right * half_w])
	for p in ends:
		if not _on_screen(cam, p):
			return false
	return true


## How tall the segment `a`-`b` stands on screen, clipped to it; 0 when it
## is off screen sideways or either end is behind the camera.
static func _clipped_height(cam: Camera3D, a: Vector3, b: Vector3) -> float:
	var sa := _screen(cam, a)
	var sb := _screen(cam, b)
	if not (is_finite(sa.y) and is_finite(sb.y)):
		return 0.0
	if maxf(sa.x, sb.x) < 0.0 or minf(sa.x, sb.x) > SCREEN.x:
		return 0.0
	var lo := clampf(minf(sa.y, sb.y), 0.0, SCREEN.y)
	var hi := clampf(maxf(sa.y, sb.y), 0.0, SCREEN.y)
	return hi - lo


## Where `p` lands on a SCREEN-sized image from `cam` (vertical field of
## view, as Camera3D keeps by default); far off screen when behind it.
static func _screen(cam: Camera3D, p: Vector3) -> Vector2:
	return screen_point(cam.global_transform, cam.fov, cam.near, p)


## Where `p` lands on a SCREEN-sized image from a camera at `view` with a
## vertical field of view of `fov_deg`; (INF, INF) at or behind `near`.
static func screen_point(view: Transform3D, fov_deg: float, near: float, p: Vector3) -> Vector2:
	var local := view.affine_inverse() * p
	var depth := -local.z
	if depth <= near:
		return Vector2(INF, INF)
	var tan_half := tan(deg_to_rad(fov_deg * 0.5))
	var aspect := SCREEN.x / SCREEN.y
	var ndc := Vector2(local.x / (depth * tan_half * aspect), local.y / (depth * tan_half))
	return Vector2((ndc.x + 1.0) * 0.5 * SCREEN.x, (1.0 - ndc.y) * 0.5 * SCREEN.y)


static func _on_screen(cam: Camera3D, p: Vector3) -> bool:
	var s := _screen(cam, p)
	return s.x >= 0.0 and s.x <= SCREEN.x and s.y >= 0.0 and s.y <= SCREEN.y


## Whether a static body lies between the camera and `p`.
static func _blocked(cam: Camera3D, p: Vector3) -> bool:
	var from := cam.global_position
	var to := p - (p - from).normalized() * RAY_SHORT
	var q := PhysicsRayQueryParameters3D.create(from, to, GreyboxBuilder.LAYER_STATIC)
	return not cam.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
