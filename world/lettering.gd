class_name Lettering
extends RefCounted
## Raised capitals, cut out and set on a front or on a plinth.

const FACE := preload("res://world/fonts/BarriLetters.ttf")
const PX := 96  # the size the letters are cut at
const CAP := 0.7  # of that, a capital's height
const TRACK := 0.09  # of a capital, between letters

static var _face: FontVariation


## The line `said`, its capitals `cap` m high and `deep` m through, its foot's
## middle at the origin and its face to +z.
static func mesh(said: String, cap: float, deep: float) -> TextMesh:
	if _face == null:
		_face = FontVariation.new()
		_face.base_font = FACE
		_face.spacing_glyph = roundi(PX * CAP * TRACK)
	var cut := TextMesh.new()
	cut.text = said
	cut.font = _face
	cut.font_size = PX
	cut.pixel_size = cap / (PX * CAP)
	cut.depth = deep
	cut.curve_step = 2.0
	return cut


## `said` added to `out` as a surface of its own, standing at `at`.
static func onto(
	out: ArrayMesh, said: String, cap: float, deep: float, at: Transform3D, mat: Material
) -> void:
	var cut := mesh(said, cap, deep)
	var plain := mesh("H", cap, deep)
	var middle := cut.get_aabb().get_center().x
	var foot := plain.get_aabb().position.y
	var st := SurfaceTool.new()
	st.append_from(cut, 0, at.translated_local(-Vector3(middle, foot, 0.0)))
	st.commit(out)
	out.surface_set_material(out.get_surface_count() - 1, mat)
