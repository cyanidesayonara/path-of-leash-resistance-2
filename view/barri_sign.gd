class_name BarriSign
extends Node3D
## The barri's name in raised letters, standing in front of it in the
## zoomed-out view as a city's name stands on a square (docs/specs/skyline.md,
## The name). They come up out of the ground one after another as the camera
## pulls back, on whichever side it looks from, leaning back to be read from
## above. Behind each stands its fatter twin in ink, so the name reads on
## sand, roofs and sea alike. In play there are none.

const SHADER := preload("res://view/shaders/barri_sign.gdshader")
const FACE := "res://view/fonts/BarriLetters.ttf"  # its extra bold, each outline in one piece
const PX := 96  # the size the letters are cut at
const CAP := 0.7  # a capital's height, of the face's size
const WIDE := 0.72  # of the barri's shorter side, the whole name
const TALL := Vector2(7.0, 19.0)  # m, a capital
const THICK := 0.34  # of a capital, the ink
const FACED := 0.2  # and the face, half sunk in it
const BACKING := 0xE000  # where the font keeps the fatter twins
const STANDS_OUT := 0.07  # of a capital, the face before the ink
const FATTER := 0.107  # of a capital, the ink past the face each way
const INK := Color("#14203d")
const LEAN := 26.0  # deg
const GAP := 3.0  # m from the barri to the letters' foot, and this much of a
const SHADE := 0.6  # capital, or its top would hide the first houses
const TRACK := 0.17  # of a capital, between letters
const EACH := 0.45  # of the zoom, from the first letter up to the last
const OVER := 0.12  # how far over its height a letter jumps
const ROOM := 8.0  # m cleared either side of it
const BEFORE := 26.0  # m cleared toward the camera: a house there would hide it

var letters: Array[MeshInstance3D] = []
var material: ShaderMaterial
var cap := 0.0
var wide := 0.0
var _ink: StandardMaterial3D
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
	material.set_shader_parameter("pattern", around.pattern)
	material.set_shader_parameter("a", around.colors[0])
	material.set_shader_parameter("b", around.colors[1])
	material.set_shader_parameter("c", around.colors[2])
	_ink = StandardMaterial3D.new()
	_ink.albedo_color = INK
	_ink.roughness = 0.6
	var face: Font = load(FACE)
	var at := PackedFloat32Array()
	var x := 0.0
	for ch in around.text:
		at.append(x)
		x += _width(face, ch) + PX * CAP * TRACK
	x -= PX * CAP * TRACK
	cap = clampf(minf(over.size.x, over.size.y) * WIDE / x * PX * CAP, TALL.x, TALL.y)
	var unit := cap / (PX * CAP)
	wide = x * unit
	material.set_shader_parameter("cap", cap)
	for i in around.text.length():
		if around.text[i] == " ":
			continue
		var letter := _letter(face, around.text[i], unit)
		letter.position.x = at[i] * unit - wide * 0.5
		letter.rotation.x = -deg_to_rad(LEAN)
		add_child(letter)
		letters.append(letter)


static func _width(face: Font, ch: String) -> float:
	return face.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x


func _letter(face: Font, ch: String, unit: float) -> MeshInstance3D:
	var mi := _cut(face, ch, unit, FACED)
	mi.name = "Letter%d" % letters.size()
	mi.material_override = material
	var back := _cut(face, char(ch.unicode_at(0) + BACKING), unit, THICK)
	back.name = "Back"
	back.material_override = _ink
	back.position.z = cap * (FACED * 0.5 - STANDS_OUT - THICK * 0.5)
	mi.add_child(back)
	return mi


func _cut(face: Font, ch: String, unit: float, thick: float) -> MeshInstance3D:
	var cut := TextMesh.new()
	cut.text = ch
	cut.font = face
	cut.font_size = PX
	cut.pixel_size = unit
	cut.depth = cap * thick
	cut.curve_step = 1.0
	cut.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	cut.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	cut.offset = Vector2(0.0, face.get_ascent(PX))
	var mi := MeshInstance3D.new()
	mi.mesh = cut
	return mi


## How much ground in front of the barri the name takes (m); 0 without one.
func depth() -> float:
	var below := _down.x + _down.y / tan(deg_to_rad(Overview.PITCH))
	return (
		0.0 if letters.is_empty() else below + GAP + cap * (SHADE + sin(deg_to_rad(LEAN)) + THICK)
	)


## Stands on the side the camera looks from (`yaw`, rad, as Overview.yaw), up
## by `share` of the zoom, with `city` making room for it.
func update(yaw: float, share: float, city: PaleCity) -> void:
	if letters.is_empty() or (is_equal_approx(share, _share) and is_equal_approx(yaw, _yaw)):
		return
	_share = share
	_yaw = yaw
	visible = share > 0.0
	var out := Vector2(sin(yaw), cos(yaw))
	var foot := (
		_b.get_center()
		+ out * (Overview.half_along(_b, out) + _down.x + GAP + cap * (THICK + SHADE))
	)
	position = Vector3(foot.x, _ground - _down.y, foot.y)
	rotation.y = yaw
	for i in letters.size():
		var sunk := 1.3 * (1.0 - rise(share, i, letters.size()))
		letters[i].position.y = cap * (FATTER - sunk)
	if city != null:
		var half := Vector2(wide * 0.5 + ROOM, (cap + BEFORE) * 0.5)
		city.clear_for(foot + out * (BEFORE - cap) * 0.5, half, out, minf(share * 2.0, 1.0))


## How far up letter `i` of `n` is: 0 under the ground, 1 standing, a little
## more on the way.
static func rise(share: float, i: int, n: int) -> float:
	var t := clampf((share - EACH * i / n) / (1.0 - EACH), 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 3.0) + OVER * sin(t * PI) * t


## The corners of its front (world), to be kept in focus.
func corners() -> Array[Vector3]:
	var out: Array[Vector3] = []
	if visible:
		for side: float in [-0.5, 0.5]:
			for up: float in [0.0, cap]:
				out.append(to_global(Vector3(wide * side, up, 0.0)))
	return out
