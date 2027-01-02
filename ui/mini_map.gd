class_name MiniMap
extends CanvasLayer
## The small round map, bottom left (docs/specs/hud-wayfinding.md): the streets round the
## dog, turned the way the camera looks, her human, what there is to do and the way to
## the next of it. Pure ui/ layer: told where everything is, never imports app/.

const SHEET := preload("res://ui/mini_map.gdshader")
const WIDE := 184.0  # pixels across
const INSIDE := 0.9  # of its radius, what is drawn on it stays within
const DOG := Color("#ffb020")
const OTHER := Color("#1fc9b7")
const HUMAN := Color("#fffdf6")
const TO_DO := Color("#e5487a")
const WAY := Color("#e5487a")

var sheet: ColorRect
var marks: Marks
var far: Label
var _mat: ShaderMaterial


## What moves on it.
class Marks:
	extends Control

	var center := Vector2.ZERO
	var ahead := Vector2(0.0, -1.0)
	var span := 60.0
	var dogs: Array[Transform2D] = []  # where each is (x and z), and its x the way it faces
	var humans := PackedVector2Array()
	var others := PackedVector2Array()  # what else there is to do
	var goal := Vector2.INF
	var way := PackedVector2Array()

	## Where `p` (world x and z) is on the map, from its middle.
	func on(p: Vector2) -> Vector2:
		var d := p - center
		return Vector2(d.dot(Vector2(-ahead.y, ahead.x)), -d.dot(ahead)) * size.x / span

	func edge() -> float:
		return size.x * 0.5 * INSIDE

	## The way as it lies on the map, as far as the map goes.
	func line() -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in way.size():
			var p := on(way[i])
			if p.length() <= edge():
				out.append(p)
				continue
			if i > 0 and not out.is_empty():
				var from := out[-1]
				var t := Geometry2D.segment_intersects_circle(from, p, Vector2.ZERO, edge())
				out.append(from.lerp(p, t) if t >= 0.0 else from)
			break
		return out

	func _draw() -> void:
		draw_set_transform(size * 0.5)
		var route := line()
		if route.size() > 1:
			draw_polyline(route, Color(UiTheme.NAVY_DEEP, 0.55), 7.0, true)
			draw_polyline(route, WAY, 4.0, true)
		for p in others:
			_diamond(on(p), 4.5, TO_DO.lightened(0.25))
		if goal.is_finite():
			if on(goal).length() <= edge():
				_diamond(on(goal), 7.5, TO_DO)
			else:
				_arrow(route[-1] if route.size() > 1 else on(goal))
		for h in humans:
			var p := on(h)
			if p.length() <= edge():
				draw_circle(p, 6.0, UiTheme.NAVY_DEEP, true, -1.0, true)
				draw_circle(p, 4.0, HUMAN, true, -1.0, true)
		for i in range(dogs.size() - 1, -1, -1):
			_dog(dogs[i], DOG if i == 0 else OTHER)

	func _diamond(p: Vector2, r: float, color: Color) -> void:
		if p.length() > edge():
			return
		for k: Array in [[r + 2.0, UiTheme.NAVY_DEEP], [r, color]]:
			var by: float = k[0]
			var ink: Color = k[1]
			var at := PackedVector2Array(
				[p + Vector2(0, -by), p + Vector2(by, 0), p + Vector2(0, by), p + Vector2(-by, 0)]
			)
			draw_colored_polygon(at, ink)

	func _arrow(to: Vector2) -> void:
		var out := to.normalized()
		var tip := out * (edge() + 5.0)
		_dart(tip, out, 20.0, UiTheme.NAVY_DEEP)
		_dart(tip - out * 3.4, out, 14.0, TO_DO)

	func _dog(at: Transform2D, color: Color) -> void:
		var p := on(at.origin)
		if p.length() > edge():
			return
		var faces := (on(at.origin + at.x) - p).normalized()
		_dart(p + faces * 12.0, faces, 22.0, UiTheme.NAVY_DEEP)
		_dart(p + faces * 8.4, faces, 15.5, color)

	## A dart with its point at `tip`.
	func _dart(tip: Vector2, faces: Vector2, tall: float, color: Color) -> void:
		var aside := faces.orthogonal() * tall * 0.48
		var foot := tip - faces * tall
		draw_colored_polygon(
			PackedVector2Array([tip, foot + aside, tip - faces * tall * 0.82, foot - aside]), color
		)


func _init() -> void:
	layer = 9
	sheet = ColorRect.new()
	sheet.size = Vector2(WIDE, WIDE)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHEET
	sheet.material = _mat
	sheet.add_to_group(HudSpots.PANELS)
	add_child(sheet)
	marks = Marks.new()
	marks.size = sheet.size
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(marks)
	far = HudKit.label("Small")
	far.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	far.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	far.size = Vector2(WIDE, 18.0)
	far.position = Vector2(0.0, WIDE - 30.0)
	far.add_theme_color_override("font_color", UiTheme.CREAM)
	far.add_theme_color_override("font_outline_color", UiTheme.NAVY_DEEP)
	far.add_theme_constant_override("outline_size", 7)
	sheet.add_child(far)


func _ready() -> void:
	var from: float = HudSpots.MAP["from"]
	sheet.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	sheet.offset_left = HudSpots.MARGIN
	sheet.offset_right = HudSpots.MARGIN + WIDE
	sheet.offset_top = -from - WIDE
	sheet.offset_bottom = -from


## The barri's picture, and where it lies (x and z, m).
func set_plan(picture: Texture2D, room: Rect2, beyond: Color) -> void:
	_mat.set_shader_parameter("plan", picture)
	var box := Vector4(room.position.x, room.position.y, room.size.x, room.size.y)
	_mat.set_shader_parameter("room", box)
	_mat.set_shader_parameter("beyond", beyond)


## Round `center`, with `ahead` up (both x and z), `span` m across.
func turn(center: Vector2, ahead: Vector2, span: float) -> void:
	marks.center = center
	marks.ahead = ahead
	marks.span = span
	_mat.set_shader_parameter("center", center)
	_mat.set_shader_parameter("ahead", ahead)
	_mat.set_shader_parameter("span", span)
	marks.queue_redraw()


## How far it still is, in m; below 0 for nowhere to go.
func set_far(m: float) -> void:
	far.text = "" if m < 0.0 else "%d m" % (roundi(m) if m < 20.0 else roundi(m / 5.0) * 5)
