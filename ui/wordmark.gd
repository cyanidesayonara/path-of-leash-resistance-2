class_name Wordmark
extends Control
## The series' logo (docs/SERIES.md): PoLR 1's box-art lettering, three
## stacked lines fitted to one measure and tilted up toward the leash's
## pull, cut thick here because this game is the toy version, with a big
## red "2" after RESISTANCE.

const LEASH := Color("#bd4733")
const INK := Color("#452617")
const CREAM := Color("#fff7e0")
const DROP := Color("#734024")
const TILT := -0.05  # rad
## Letter spacing, in proportion to a line's size: PoLR 1's.
const SMALL_TRACK := 0.30
const BIG_TRACK := 0.04
const EMBOLDEN := 1.1
const OUTLINE := 0.2  # of the size a line is set at
const DEPTH := 0.13  # how thick the letters are cut, of the line's size
const PROBE := 100

## The width the three lines are fitted to; the "2" stands past it.
var measure := 400.0
## {text, px, track, at: baseline's left end, fill}
var _lines: Array[Dictionary] = []


func _init(p_measure := 400.0) -> void:
	measure = p_measure
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_lines()


func _set_lines() -> void:
	var small := fit("PATH OF", measure * 0.62, SMALL_TRACK)
	var big := mini(fit("LEASH", measure, BIG_TRACK), roundi(measure * 0.30))
	var last := fit("RESISTANCE", measure, BIG_TRACK)
	var y := small * 0.95
	_line("PATH OF", y, small, SMALL_TRACK, INK)
	y += big * 0.98
	_line("LEASH", y, big, BIG_TRACK, LEASH)
	y += last * 1.12
	_line("RESISTANCE", y, last, BIG_TRACK, INK)
	var two := roundi(measure * 0.42)
	_lines.append(
		{
			"text": "2",
			"px": two,
			"track": 0.0,
			"at": Vector2(measure * 1.05, y + last * 0.06),
			"fill": LEASH
		}
	)
	var wide := measure * 1.05 + width_of("2", two, 0.0) + two * OUTLINE
	custom_minimum_size = Vector2(wide, y + last * 0.5)


## Each line as it is set: text, px, track, at (its baseline's left end) and
## fill, before the tilt.
func lines() -> Array[Dictionary]:
	return _lines


func _line(text: String, y: float, px: int, track: float, fill: Color) -> void:
	var x := (measure - width_of(text, px, track)) * 0.5
	_lines.append({"text": text, "px": px, "track": track, "at": Vector2(x, y), "fill": fill})


## PoLR 1's face: the engine's own, emboldened.
static func face(px: int, track: float) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = UiTheme.engine_face()
	f.variation_embolden = EMBOLDEN
	f.set_spacing(TextServer.SPACING_GLYPH, roundi(px * track))
	return f


## A line's width without the spacing after its last letter.
static func width_of(text: String, px: int, track: float) -> float:
	var w := face(px, track).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return w - px * track


## The size at which `text` is `span` wide.
static func fit(text: String, span: float, track: float) -> int:
	return floori(PROBE * span / width_of(text, PROBE, track))


func _draw() -> void:
	# turned about the middle of the lines, so the tilt keeps the logo's place
	var mid := Vector2(measure * 0.5, custom_minimum_size.y * 0.5)
	draw_set_transform(mid - mid.rotated(TILT), TILT)
	for pass_no in 3:
		for l in _lines:
			_draw_line(l, pass_no)
	draw_set_transform(Vector2.ZERO)


## In three passes, so no line's depth falls over the letters above it: the
## thickness, the cream rim, then the letters with a lit top edge.
func _draw_line(l: Dictionary, pass_no: int) -> void:
	var px: int = l["px"]
	var track: float = l["track"]
	var text: String = l["text"]
	var at: Vector2 = l["at"]
	var fill: Color = l["fill"]
	var f := face(px, track)
	var rim := roundi(px * OUTLINE)
	var left := HORIZONTAL_ALIGNMENT_LEFT
	match pass_no:
		0:
			var steps := maxi(roundi(px * DEPTH), 2)
			for i in range(steps, 0, -1):
				var shade := DROP.darkened(0.25 * i / steps)
				draw_string_outline(f, at + Vector2(0.0, i), text, left, -1, px, rim, shade)
		1:
			draw_string_outline(f, at, text, left, -1, px, rim, CREAM)
		2:
			var edge := maxf(px * 0.018, 1.0)
			draw_string(f, at, text, left, -1, px, fill.lightened(0.28))
			draw_string(f, at + Vector2(0.0, edge), text, left, -1, px, fill)
