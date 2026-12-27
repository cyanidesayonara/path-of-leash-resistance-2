class_name BarriSign
extends Node3D
## The barri's name on a plate in front of it in the zoomed-out view, as a
## model town has on its base (docs/specs/skyline.md, The name): one color,
## cream letters raised off it, a thin line round the edge. The plate comes up
## out of the ground as the camera pulls back, on whichever side it looks
## from, and the letters out of the plate one after another. In play there is
## none.

const SHADER := preload("res://view/shaders/barri_sign.gdshader")
const FACE := "res://view/fonts/BarriLetters.ttf"  # its bold, each outline in one piece
const PX := 96  # the size the letters are cut at
const CAP := 0.7  # a capital's height, of the face's size
const WIDE := 0.66  # of the barri's shorter side, the whole name
const TALL := Vector2(6.5, 17.0)  # m, a capital
const RAISED := 0.1  # of a capital, the letters off the plate
const TRACK := 0.13  # of a capital, between letters
const LEAN := 50.0  # deg, back from upright: square to the camera (Overview.PITCH)
const EDGE := Vector2(0.62, 0.52)  # of a capital, plate past the letters
const THICK := 0.3  # of a capital, the plate
const ROUND := 0.3  # of a capital, its corners
const BEVEL := 0.05  # of a capital
const LINE := Vector2(0.17, 0.045)  # of a capital: in from the edge, and wide
const NOON := 0.62  # of its color, the paint: the sun makes up the rest
const STEPS := 6  # to a round corner
const GAP := 3.0  # m from the barri to the plate's top
const HIDES := 0.55  # of the plate's height, the ground hidden behind it
const PLATE_UP := 0.55  # of the zoom, until the plate stands
const EACH := 0.4  # of the zoom, from the first letter up to the last
const OVER := 0.12  # how far over its height a letter jumps
const ROOM := 8.0  # m cleared either side of it
const BEFORE := 26.0  # m cleared toward the camera: a house there would hide it

var letters: Array[MeshInstance3D] = []
var material: ShaderMaterial
var cap := 0.0
var wide := 0.0  # m, the plate
var tall := 0.0  # m, up its face
var _board: Node3D
var _b := Rect2()
var _ground := 0.0
var _share := -1.0
## m past the barri's edge that it stands, down a cliff, and how far down.
var _down := Vector2.ZERO
var _yaw := NAN


func bind(over: Rect2, ground_y: float, around: BarriAround) -> void:
	_b = over
	_ground = ground_y
	visible = false
	if around.text == "":
		return
	if around.harbor:
		_down = Vector2(maxf(around.relief[-1].x - over.end.y, 0.0), -around.relief[-1].y)
	material = ShaderMaterial.new()
	material.shader = SHADER
	var face: Font = load(FACE)
	var at := PackedFloat32Array()
	var x := 0.0
	for ch in around.text:
		at.append(x)
		x += _width(face, ch) + PX * CAP * TRACK
	x -= PX * CAP * TRACK
	cap = clampf(minf(over.size.x, over.size.y) * WIDE / x * PX * CAP, TALL.x, TALL.y)
	var unit := cap / (PX * CAP)
	wide = x * unit + cap * EDGE.x * 2.0
	tall = cap * (1.0 + EDGE.y * 2.0)
	_board = Node3D.new()
	_board.name = "Board"
	_board.rotation.x = -deg_to_rad(LEAN)
	add_child(_board)
	_board.add_child(_plate(around.plate))
	for i in around.text.length():
		if around.text[i] == " ":
			continue
		var letter := _letter(face, around.text[i], unit)
		letter.position = Vector3(at[i] * unit - x * unit * 0.5, cap * EDGE.y, 0.0)
		_board.add_child(letter)
		letters.append(letter)


static func _width(face: Font, ch: String) -> float:
	return face.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x


func _letter(face: Font, ch: String, unit: float) -> MeshInstance3D:
	var cut := TextMesh.new()
	cut.text = ch
	cut.font = face
	cut.font_size = PX
	cut.pixel_size = unit
	cut.depth = cap * RAISED * 2.0  # half of it in the plate
	cut.curve_step = 1.0
	cut.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	cut.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	cut.offset = Vector2(0.0, face.get_ascent(PX))
	var mi := MeshInstance3D.new()
	mi.name = "Letter%d" % letters.size()
	mi.mesh = cut
	mi.material_override = material
	return mi


## The plate, its face at z 0 and its foot at y 0, and the line let into it.
func _plate(color: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var bevel := cap * BEVEL
	_band(st, _outline(0.0, -cap * THICK), _outline(0.0, -bevel))
	_band(st, _outline(0.0, -bevel), _outline(bevel, 0.0))
	var front := _outline(bevel, 0.0)
	for i in front.size():
		_corner(st, front[i], front[(i + 1) % front.size()], Vector3(0.0, tall * 0.5, 0.0))
	st.generate_normals()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color.darkened(1.0 - NOON)
	paint.roughness = 0.9
	paint.metallic_specular = 0.2  # a shine would wash the color out
	var mi := MeshInstance3D.new()
	mi.name = "Plate"
	mi.mesh = st.commit()
	mi.material_override = paint
	st.clear()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var off := cap * 0.012  # m proud of the plate, or the two would flicker
	_band(st, _outline(cap * LINE.x, off), _outline(cap * (LINE.x + LINE.y), off))
	st.generate_normals()
	var line := MeshInstance3D.new()
	line.name = "Line"
	line.mesh = st.commit()
	line.material_override = material
	mi.add_child(line)
	return mi


## Round the plate, `inset` m in from its edge, counterclockwise from the front.
func _outline(inset: float, z: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var r := maxf(cap * ROUND - inset, 0.01)
	var mid := Vector2(wide * 0.5 - inset - r, tall * 0.5 - inset - r)
	for k in 4:
		var quarter := k * PI * 0.5
		var turn := Vector2.RIGHT.rotated(quarter + PI * 0.25).sign()
		for i in STEPS + 1:
			var dir := Vector2.RIGHT.rotated(quarter + PI * 0.5 * i / STEPS)
			var p := turn * mid + dir * r
			out.append(Vector3(p.x, p.y + tall * 0.5, z))
	return out


static func _band(st: SurfaceTool, outer: PackedVector3Array, inner: PackedVector3Array) -> void:
	for i in outer.size():
		var j := (i + 1) % outer.size()
		_corner(st, outer[i], outer[j], inner[j])
		_corner(st, outer[i], inner[j], inner[i])


## One triangle, given counterclockwise as it is seen.
static func _corner(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for v: Vector3 in [a, c, b]:
		st.add_vertex(v)


## How far the plate's foot stands out from the barri (m).
func _stands_out() -> float:
	var lean := deg_to_rad(LEAN)
	return GAP + tall * (sin(lean) + HIDES * cos(lean)) + cap * THICK


## How much ground in front of the barri the name takes (m); 0 without one.
func depth() -> float:
	if letters.is_empty():
		return 0.0
	return _down.x + _down.y / tan(deg_to_rad(Overview.PITCH)) + _stands_out()


## Stands on the side the camera looks from (`yaw`, rad, as Overview.yaw), up
## by `share` of the zoom, with `city` making room for it.
func update(yaw: float, share: float, city: PaleCity) -> void:
	if letters.is_empty() or (is_equal_approx(share, _share) and is_equal_approx(yaw, _yaw)):
		return
	_share = share
	_yaw = yaw
	visible = share > 0.0
	var out := Vector2(sin(yaw), cos(yaw))
	var foot := _b.get_center() + out * (Overview.half_along(_b, out) + _down.x + _stands_out())
	position = Vector3(foot.x, _ground - _down.y, foot.y)
	rotation.y = yaw
	var up := 1.0 - pow(1.0 - clampf(share / PLATE_UP, 0.0, 1.0), 3.0)
	_board.position.y = -tall * 1.1 * (1.0 - up)
	for i in letters.size():
		var sunk := 1.0 - rise(share, i, letters.size())
		letters[i].position.z = -cap * RAISED * 1.2 * sunk
	if city != null:
		var half := Vector2(wide * 0.5 + ROOM, (tall + BEFORE) * 0.5)
		city.clear_for(foot + out * (BEFORE - tall) * 0.5, half, out, minf(share * 2.0, 1.0))


## How far out of the plate letter `i` of `n` is: 0 in it, 1 standing, a
## little more on the way. They wait for the plate.
static func rise(share: float, i: int, n: int) -> float:
	var t := clampf((share - EACH - EACH * i / n) / (1.0 - EACH * 2.0), 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 3.0) + OVER * sin(t * PI) * t


## The corners of its front (world), to be kept in focus.
func corners() -> Array[Vector3]:
	var out: Array[Vector3] = []
	if visible:
		for side: float in [-0.5, 0.5]:
			for up: float in [0.0, tall]:
				out.append(_board.to_global(Vector3(wide * side, up, 0.0)))
	return out
