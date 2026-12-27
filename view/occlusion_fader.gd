class_name OcclusionFader
extends Node
## Fades out anything the registry marks camera_fade while it stands between
## the camera and what it looks at. Placeholder for the camera spec's dither
## step (docs/specs/camera.md): per-instance transparency, eased.

const FADED := 0.85  # 15% visible when in the way (docs/specs/camera.md)
const FADE_IN_TIME := 0.12  # s
const FADE_OUT_TIME := 0.4  # s
const NEAR_CUT := 1.5  # m, facade within this of near plane cuts away fully
const STEP := 0.4  # m, along a look past a block that bends
## The web's renderer cannot draw a mesh half see-through (`transparency` does
## nothing there), so past this much fade it leaves the mesh out, shadow kept.
const GONE := 0.5

## True under the web's renderer; a test sets it.
static var compatibility := RenderingServer.get_current_rendering_method() == "gl_compatibility"

var _meshes: Array[MeshInstance3D] = []
## Per mesh: the dressing under the same solid (cornices, canopies, balconies),
## which fades with it.
var _followers: Array[Array] = []
## Per mesh: the world box of it and its dressing together, built on the
## first update (the layout never moves): a tree's crown blocks the view,
## not its thin trunk, so the zoomed-out camera saw only leaves.
## Per fadeable mesh: its own box, then one per piece of its dressing (a
## crown, a balcony), kept apart so a balcony does not widen the facade's
## box down to the pavement.
var _boxes: Array[Array] = []
## Per mesh: the bend its street makes, or null. The boxes of a bent block are
## where it would stand if the street were straight, and what is looked along is
## carried there: a box round it as it is would lie over half the street.
var _bends: Array[Bend] = []
## What the web has left out, and the shadow setting each goes back to.
var _gone: Dictionary[GeometryInstance3D, GeometryInstance3D.ShadowCastingSetting] = {}


## Collects every camera_fade mesh under a GreyboxBuilder root.
func bind(greybox: Node, layout: Layout) -> void:
	var fades: Dictionary[String, Bend] = {}
	for s in layout.drawn():
		if s.kind.camera_fade:
			fades[s.id] = s.bend
	for n in greybox.find_children("*", "MeshInstance3D", true, false):
		var id := str(n.get_meta(GreyboxBuilder.META, ""))
		if fades.has(id):
			_meshes.append(n as MeshInstance3D)
			_bends.append(fades[id])
			var follow: Array[GeometryInstance3D] = []
			for g in n.get_parent().find_children("*", "GeometryInstance3D", true, false):
				if g != n:
					follow.append(g as GeometryInstance3D)
			_followers.append(follow)


## `parts`, drawn by a view on the solid `id`, fade with it from now on. Once
## a session, before the first update.
func fade_with(id: String, parts: Array[GeometryInstance3D]) -> void:
	for i in _meshes.size():
		if str(_meshes[i].get_meta(GreyboxBuilder.META, "")) == id:
			_followers[i].append_array(parts)
			return


## The dressing that fades with `m`; empty for a mesh that never fades.
func dressing_of(m: MeshInstance3D) -> Array[GeometryInstance3D]:
	var i := _meshes.find(m)
	var out: Array[GeometryInstance3D] = []
	if i >= 0:
		out.assign(_followers[i])
	return out


## The world boxes of the `i`th fadeable mesh and of each piece of dressing
## that fades with it, the mesh's first.
func boxes_of(i: int) -> Array[AABB]:
	var m := _meshes[i]
	var out: Array[AABB] = [placed(m) * m.get_aabb()]
	for g: GeometryInstance3D in _followers[i]:
		out.append(placed(g) * g.get_aabb())
	if _bends[i] != null:
		for k in out.size():
			out[k] = _straightened(out[k], _bends[i])
	return out


## The box of what has the box `b` where the street bends, if it did not.
static func _straightened(b: AABB, bend: Bend) -> AABB:
	var low := Vector2(
		_ends(bend.west, b.position.z, b.end.z).x, _ends(bend.north, b.position.x, b.end.x).x
	)
	var high := Vector2(
		_ends(bend.east, b.position.z, b.end.z).y, _ends(bend.south, b.position.x, b.end.x).y
	)
	var from := b.position - Vector3(low.x, 0.0, low.y)
	var to := b.end - Vector3(high.x, 0.0, high.y)
	return AABB(from, (to - from).max(Vector3.ZERO))


## The least and the most a side goes off between `from` and `to`.
static func _ends(line: PackedVector2Array, from: float, to: float) -> Vector2:
	var out := Vector2(INF, -INF)
	for t in Bend.breaks(line, PackedVector2Array(), from, to):
		out = Vector2(minf(out.x, Bend.at(line, t)), maxf(out.y, Bend.at(line, t)))
	return out


## Whether `box` stands between `from` and `to`; looked for step by step where
## it stands along a bend, once a box round all of it says it may.
static func _between(box: AABB, from: Vector3, to: Vector3, bend: Bend) -> bool:
	if bend == null:
		return box.intersects_segment(from, to) != null
	var most := bend.most()
	var wide := AABB(box.position, box.size)
	wide.position -= Vector3(most.x, 0.0, most.y)
	wide.size += Vector3(most.x, 0.0, most.y) * 2.0
	if not wide.intersects_segment(from, to):
		return false
	var steps := ceili(from.distance_to(to) / STEP)
	for k in steps + 1:
		if box.has_point(_unbent(from.lerp(to, k / float(maxi(steps, 1))), bend)):
			return true
	return false


## Where `p` would be if the street were straight.
static func _unbent(p: Vector3, bend: Bend) -> Vector3:
	var by := bend.off(p.x, p.z)
	return Vector3(p.x - by.x, p.y, p.z - by.y)


## `n`'s transform through its chain of 3D parents: its global transform in
## play, and still known before the nodes enter a tree (the tests).
static func placed(n: Node3D) -> Transform3D:
	var out := n.transform
	var up := n.get_parent() as Node3D
	while up != null:
		out = up.transform * out
		up = up.get_parent() as Node3D
	return out


## Eases each fadeable mesh towards faded while it stands between `camera`
## (and `second`, the other half's camera in a split screen) and any target.
func update(camera: Camera3D, targets: Array[Vector3], dt: float, second: Camera3D = null) -> void:
	var eyes: Array[Vector3] = [camera.global_position]
	if second != null:
		eyes.append(second.global_position)
	update_from(eyes, targets, dt)


## As `update`, from the cameras' positions `eyes`.
func update_from(eyes: Array[Vector3], targets: Array[Vector3], dt: float) -> void:
	var k_in := clampf(dt / FADE_IN_TIME, 0.0, 1.0)
	var k_out := clampf(dt / FADE_OUT_TIME, 0.0, 1.0)
	if _boxes.size() != _meshes.size():
		_boxes.clear()
		for i in _meshes.size():
			_boxes.append(boxes_of(i))
	for i in _meshes.size():
		var m := _meshes[i]
		var bend := _bends[i]
		var boxes: Array = _boxes[i]
		var own: AABB = boxes[0]
		var blocking := false
		var near := false
		for from in eyes:
			var eye := from if bend == null else _unbent(from, bend)
			near = near or own.grow(NEAR_CUT).has_point(eye)
			for t in targets:
				for box: AABB in boxes:
					if not blocking and _between(box, from, t, bend):
						blocking = true
		var want := 1.0 if near else (FADED if blocking else 0.0)
		m.transparency = lerpf(m.transparency, want, k_in if want > m.transparency else k_out)
		for g: GeometryInstance3D in _followers[i]:
			g.transparency = m.transparency
		if compatibility:
			_leave_out(m, m.transparency > GONE)
			for g: GeometryInstance3D in _followers[i]:
				_leave_out(g, m.transparency > GONE)


## Leaves `g` out of the picture but not out of the sun, or puts it back.
## What casts no shadow anyway is hidden; what is drawn only as a shadow stays.
func _leave_out(g: GeometryInstance3D, out: bool) -> void:
	if out == _gone.has(g):
		return
	if not out:
		g.cast_shadow = _gone[g]
		g.visible = true
		_gone.erase(g)
	elif g.visible:
		_gone[g] = g.cast_shadow
		if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			g.visible = false
		else:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
