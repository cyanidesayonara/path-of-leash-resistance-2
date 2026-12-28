class_name PaleRails
extends RefCounted
## The coast line past the barri (docs/specs/badalona.md): it runs on through the
## pale city at both ends until the haze has it, as the river and the sand do,
## and the train comes out of that haze and goes into it (CoastLife). No tunnel
## and no building stands across it.

const SHADER := preload("res://view/shaders/haze_over.gdshader")
const BED := "bank_"  # the solids it runs on from
const GONE := 0.82  # of the pale city's reach: nothing to see of a train there
const CLEAR := 3.0  # m from it to the last street
const GRAY := 0.12  # what pale_city.gdshader draws as plain stone
const STONE := 0.94
const BALLAST := 0.8
const TIE := 0.62
const STEEL := 0.5
const TIE_STEP := 1.6  # m
const TIES_TO := 90.0  # m out, past it they are all one gray
const RAIL := 0.12  # m wide

static var _haze: ShaderMaterial


## What the train wears over its paint. One for all of it; the pale city keeps
## its color with its own.
static func haze() -> ShaderMaterial:
	if _haze == null:
		_haze = ShaderMaterial.new()
		_haze.shader = SHADER
	return _haze


## Where the line lies on the ground, end to end, or no area without one.
static func bed(layout: Layout) -> Rect2:
	var out := Rect2()
	for s in layout.solids:
		if s.id.begins_with(BED):
			var at := GreyboxBuilder.footprint(s)
			out = at if not out.has_area() else out.merge(at)
	return out


## Runs it on under `city`, as far as there is `land` both ways.
static func lay(city: Node3D, layout: Layout, land: Rect2, mat: ShaderMaterial) -> void:
	var line := bed(layout)
	var foot := layout.ground_y - PaleCity.UNDER
	var top := layout.solid(BED + "0/0").top() - foot
	var rail := layout.anchor(CoastTrain.WEST).y - foot
	mat.set_shader_parameter("reliefs", 0)
	for name: String in ["inside", "reach"]:
		haze().set_shader_parameter(name, mat.get_shader_parameter(name))
	for way: float in [-1.0, 1.0]:
		var from := line.position.x if way < 0.0 else line.end.x
		var long := absf((land.position.x if way < 0.0 else land.end.x) - from)
		var mi := MeshInstance3D.new()
		mi.name = "RailsWest" if way < 0.0 else "RailsEast"
		mi.mesh = mesh(long, line.size.y, rail, top)
		mi.material_override = mat
		mi.position = Vector3(from, foot, line.get_center().y)
		mi.rotation.y = PI if way < 0.0 else 0.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		city.add_child(mi)


## One end of it: `long` m of bank from the node's x 0 along +x, its foot at y 0,
## its rails `rail` and its walls `top` over that.
static func mesh(long: float, wide: float, rail: float, top: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall := CoastFurniture.LINE_WALL
	for side: float in [-1.0, 1.0]:
		var z := side * (wide - wall) * 0.5
		_box(st, STONE, Vector3(long, top, wall), Vector3(long * 0.5, top * 0.5, z))
	var stones := rail - 0.12
	_box(st, BALLAST, Vector3(long, stones, wide - wall), Vector3(long * 0.5, stones * 0.5, 0.0))
	for z in CoastFurniture.TRACKS:
		for k in int(minf(long, TIES_TO) / TIE_STEP):
			var at := Vector3((k + 0.5) * TIE_STEP, rail - 0.1, z)
			_box(st, TIE, Vector3(0.3, 0.12, CoastFurniture.GAUGE * 2.7), at)
		for side: float in [-1.0, 1.0]:
			var at := Vector3(long * 0.5, rail - 0.05, z + side * CoastFurniture.GAUGE)
			_box(st, STEEL, Vector3(long, 0.12, RAIL), at)
	return st.commit()


static func _box(st: SurfaceTool, tone: float, size: Vector3, at: Vector3) -> void:
	st.set_color(Color(tone, GRAY, 0.0))
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			if axis == 1 and side < 0.0:
				continue
			var n := Vector3.ZERO
			n[axis] = side
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = side
			var v := n.cross(u)
			var half := size * 0.5
			st.set_normal(n)
			for c: Vector2 in [
				Vector2(-1, -1),
				Vector2(1, 1),
				Vector2(1, -1),
				Vector2(-1, -1),
				Vector2(-1, 1),
				Vector2(1, 1)
			]:
				st.add_vertex(at + (n + u * c.x + v * c.y) * half)
