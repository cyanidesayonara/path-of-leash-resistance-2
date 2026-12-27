class_name Postcard
extends Button
## A barri's postcard on the metro map (docs/specs/loop.md): the barri from
## above with its name in front of it, photographed in the game itself
## (tools/postcards.py). Small, it picks its station; large, it is the one
## picked. A small one shows the part round the name, so it can be read; a
## locked one is faded.

const PICTURES := "res://ui/postcards/"
const PAPER := Color("#fffaf0")
const EDGE := 0.026  # of its width, the white round the picture
const SHAPE := 9.0 / 16.0
const TAKEN := PICTURES + "taken.json"
const FADED := Color(1.0, 1.0, 1.0, 0.42)
const LEANS := 0.022  # rad, laid on the table by hand

static var _near: Dictionary = {}

var station := ""
var called := ""
var stamped := false
var large := false

var _picture: Texture2D


static func make(p_station: String, p_called: String, wide: float, p_large := false) -> Postcard:
	var card := Postcard.new()
	card.station = p_station
	card.called = p_called
	card.large = p_large
	card.custom_minimum_size = size_for(wide)
	return card


static func size_for(wide: float) -> Vector2:
	var edge := wide * EDGE
	return Vector2(wide, (wide - edge * 2.0) * SHAPE + edge * 2.0)


static func picture_of(p_station: String) -> Texture2D:
	var path := PICTURES + p_station + ".webp"
	return load(path) if ResourceLoader.exists(path) else null


## The part of its picture a small card shows, as shares of it.
static func near_of(p_station: String) -> Rect2:
	if _near.is_empty() and FileAccess.file_exists(TAKEN):
		_near = JSON.parse_string(FileAccess.get_file_as_string(TAKEN))
	var one: Dictionary = _near.get(p_station, {})
	var at: Array = one.get("near", [])
	if at.size() != 4:
		return Rect2(0.0, 0.0, 1.0, 1.0)
	var x: float = at[0]
	var y: float = at[1]
	var w: float = at[2]
	var h: float = at[3]
	return Rect2(x, y, w, h)


func _ready() -> void:
	_picture = picture_of(station)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for look: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(look, StyleBoxEmpty.new())
	tooltip_text = "" if large else called
	if large:
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var lean := LEANS * (0.5 if large else float(absi(station.hash()) % 5 - 2) * 0.5)
	draw_set_transform_matrix(Transform2D(lean, size * 0.5) * Transform2D(0.0, -size * 0.5))
	var all := Rect2(Vector2.ZERO, size)
	draw_rect(Rect2(Vector2(3, 5), size), Color(0, 0, 0, 0.28))
	var lit := not large and (button_pressed or has_focus() or is_hovered()) and not disabled
	if lit:
		draw_rect(all.grow(4.0 if button_pressed else 2.5), UiTheme.SAFFRON)
	draw_rect(all, PAPER)
	var rim := PackedVector2Array(
		[all.position, Vector2(all.end.x, 0), all.end, Vector2(0, all.end.y)]
	)
	rim.append(all.position)
	draw_polyline(rim, PAPER, 1.5, true)  # smooth, leaning as it does
	var edge := size.x * EDGE
	var at := Rect2(edge, edge, size.x - edge * 2.0, (size.x - edge * 2.0) * SHAPE)
	if _picture != null:
		var part := Rect2(0.0, 0.0, 1.0, 1.0) if large else near_of(station)
		var px := _picture.get_size()
		var from := Rect2(part.position * px, part.size * px)
		draw_texture_rect_region(_picture, at, from, FADED if disabled else Color.WHITE)
	else:
		_name_it(at)
	if disabled:
		_padlock(at.get_center())
	if stamped:
		var r := size.x * (0.042 if large else 0.066)
		_postmark(Vector2(at.end.x - r * 1.4, at.position.y + r * 1.4), r)


## Its name, where no picture was taken yet.
func _name_it(at: Rect2) -> void:
	var base := Vector2(at.position.x, at.get_center().y + 5.0)
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	draw_string(UiTheme.display(700), base, called, middle, at.size.x, 14, UiTheme.NAVY)


## The transport company's stamp: red, a star in two rings.
func _postmark(c: Vector2, r: float) -> void:
	draw_circle(c, r, Color(PAPER, 0.82))
	draw_arc(c, r, 0.0, TAU, 32, UiTheme.STAMP_RED, r * 0.16, true)
	UiShapes.draw_star(self, c, r * 0.58, true, UiTheme.STAMP_RED)


func _padlock(c: Vector2) -> void:
	var ink := Color(UiTheme.NAVY, 0.72)
	draw_arc(c + Vector2(0, -3), 6.0, PI, TAU, 16, ink, 2.5, true)
	draw_rect(Rect2(c + Vector2(-9, -3), Vector2(18, 14)), ink)
