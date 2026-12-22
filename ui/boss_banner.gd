class_name BossBanner
extends CanvasLayer
## A boss's name, how worn out she is and what to do now, bottom center
## (docs/specs/bosses.md). Reads the sim, never writes it.

const FROM_BOTTOM := 44
const NAME := "LA GAVINA"
const PIP := 13.0
const LEFT := Color("#f5a524")
const GONE := Color(1, 1, 1, 0.22)

var _world: SimWorld
var _panel: PanelContainer
var _hint: Label
var _pips: Array[ColorRect] = []


static func of(world: SimWorld) -> BossBanner:
	var b := BossBanner.new()
	b._world = world
	return b


## What to do, for what she is doing.
static func hint_of(g: GullSim) -> String:
	match g.state:
		GullSim.State.WAKE:
			return "That gull is not to scale."
		GullSim.State.MARK, GullSim.State.DIVE:
			return "Out of the ring. Pull the leash tight across it."
		GullSim.State.WARN, GullSim.State.BEAT:
			return "Wind. Plant."
		GullSim.State.WINDED:
			return "She is out of breath. Boop her."
		GullSim.State.GRAB:
			return "She wants your human. Get ready to plant."
		GullSim.State.LIFT:
			return "Plant. A turn round a post holds twice as well."
		GullSim.State.DOWN:
			return "Down she goes."
		GullSim.State.SPENT:
			return "Now the beak." if g.tied else "Round her leg, twice."
		GullSim.State.SETTLED:
			return "Settled. She has given back a sandwich."
	return ""


func _ready() -> void:
	layer = 9
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.07, 0.11, 0.82)
	style.set_corner_radius_all(14)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 10
	style.content_margin_bottom = 12
	_panel.add_theme_stylebox_override("panel", style)
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_bottom = -FROM_BOTTOM
	_panel.offset_top = -FROM_BOTTOM
	add_child(_panel)
	var col := VBoxContainer.new()
	_panel.add_child(col)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 7)
	col.add_child(row)
	var who := Label.new()
	who.text = NAME
	who.theme_type_variation = "Kicker"
	row.add_child(who)
	for i in GullSim.PARTS[1] + 1:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(PIP, PIP)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(pip)
		_pips.append(pip)
	_hint = Label.new()
	_hint.theme_type_variation = "Subhead"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.custom_minimum_size = Vector2(430, 0)
	col.add_child(_hint)


func _process(_delta: float) -> void:
	var g := _world.gull if _world != null else null
	_panel.visible = g != null
	if g == null:
		return
	var text := hint_of(g)
	# circling: the last word stands until she decides
	if text != "":
		_hint.text = text
	var worn := _pips.size() if g.state == GullSim.State.SETTLED else g.wear
	for i in _pips.size():
		_pips[i].color = GONE if i >= _pips.size() - worn else LEFT
