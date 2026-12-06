class_name DebugOverlay
extends Node3D
## Lines drawn over the world for shots and debugging: every solid's
## footprint at its top, coloured by what it does to bodies, plus anchors,
## the human's route, and every rope point as a cross coloured by what it
## rests on (docs/specs/rope.md, Height). Drawn on top of everything (no
## depth test).

const SOLID := Color("#e5484d")
const LOW := Color("#f5a524")
const WALK_THROUGH := Color("#46a758")
const ANCHOR := Color("#ffe629")
const ROUTE := Color("#3ec1d3")
const CIRCLE_SIDES := 16
const ANCHOR_HEIGHT := 2.0  # m, height of an anchor's marker post
const LIFT := 0.03  # m above a surface, so a line never fights it
const ROPE_FREE := Color("#ffffff")
const ROPE_POLE := Color("#e5484d")
const ROPE_BOX := Color("#f5a524")
const ROPE_BAR := Color("#3ec1d3")
const ROPE_GROUND := Color("#46a758")
const CROSS := 0.04  # m, half the size of a rope point's cross

var _ropes := ImmediateMesh.new()


func build(layout: Layout) -> void:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for s in layout.solids:
		if s.kind.shape == KindRecord.Shape.GROUND:
			continue
		var color := _color(s.kind.body)
		if s.kind.shape == KindRecord.Shape.POLE:
			_circle(im, s.center, s.radius(), s.top() + LIFT, color)
			_line(
				im,
				Vector3(s.center.x, s.bottom(), s.center.z),
				Vector3(s.center.x, s.top(), s.center.z),
				color
			)
		else:
			_footprint(im, s, s.top() + LIFT, color)
	for id in layout.anchors:
		var a := layout.anchors[id]
		_line(im, a, a + Vector3.UP * ANCHOR_HEIGHT, ANCHOR)
		var label := Label3D.new()
		label.text = id
		label.position = a + Vector3.UP * (ANCHOR_HEIGHT + 0.2)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.font_size = 48
		label.pixel_size = 0.012
		label.modulate = ANCHOR
		add_child(label)
	var route := layout.route("route")
	for i in range(1, route.size()):
		_line(im, route[i - 1] + Vector3.UP * LIFT, route[i] + Vector3.UP * LIFT, ROUTE)
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.no_depth_test = true
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var ropes := MeshInstance3D.new()
	ropes.mesh = _ropes
	ropes.material_override = m
	ropes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ropes)


## Every rope point at the last tick (not interpolated: this is for reading
## the sim), white when free, red on a pole, orange on a box, green on the
## ground.
func draw_ropes(world: SimWorld) -> void:
	_ropes.clear_surfaces()
	if world.ropes.is_empty():
		return
	_ropes.surface_begin(Mesh.PRIMITIVE_LINES)
	for rope in world.ropes:
		for i in RopeSim.N:
			var color := ROPE_FREE
			var o := rope.touch[i]
			if o >= 0:
				if world.rope_obstacles.is_pole(o):
					color = ROPE_POLE
				elif world.rope_obstacles.is_bar(o):
					color = ROPE_BAR
				else:
					color = ROPE_BOX
			elif rope.grounded[i] == 1:
				color = ROPE_GROUND
			var p := rope.points[i]
			_line(_ropes, p - Vector3(CROSS, 0.0, 0.0), p + Vector3(CROSS, 0.0, 0.0), color)
			_line(_ropes, p - Vector3(0.0, CROSS, 0.0), p + Vector3(0.0, CROSS, 0.0), color)
			_line(_ropes, p - Vector3(0.0, 0.0, CROSS), p + Vector3(0.0, 0.0, CROSS), color)
	_ropes.surface_end()


static func _color(body: KindRecord.Body) -> Color:
	match body:
		KindRecord.Body.SOLID:
			return SOLID
		KindRecord.Body.LOW:
			return LOW
		_:
			return WALK_THROUGH


static func _line(im: ImmediateMesh, a: Vector3, b: Vector3, color: Color) -> void:
	im.surface_set_color(color)
	im.surface_add_vertex(a)
	im.surface_set_color(color)
	im.surface_add_vertex(b)


static func _circle(im: ImmediateMesh, c: Vector3, r: float, y: float, color: Color) -> void:
	for i in CIRCLE_SIDES:
		var a0 := TAU * i / CIRCLE_SIDES
		var a1 := TAU * (i + 1) / CIRCLE_SIDES
		var p0 := Vector3(c.x + cos(a0) * r, y, c.z + sin(a0) * r)
		var p1 := Vector3(c.x + cos(a1) * r, y, c.z + sin(a1) * r)
		_line(im, p0, p1, color)


## The solid's box footprint, turned by its yaw, at height y.
static func _footprint(im: ImmediateMesh, s: Solid, y: float, color: Color) -> void:
	var turn := Basis(Vector3.UP, s.yaw)
	var corners: Array[Vector3] = []
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var w := s.center + turn * Vector3(c.x * s.half.x, 0.0, c.y * s.half.z)
		corners.append(Vector3(w.x, y, w.z))
	for i in 4:
		_line(im, corners[i], corners[(i + 1) % 4], color)
