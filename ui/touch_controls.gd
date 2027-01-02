class_name TouchControls
extends CanvasLayer
## Multi-touch controls for phones and touchscreens (docs/specs/mobile-web.md):
## a floating virtual thumbstick on the left half, action buttons on the right
## (Plant, Run, Sniff, Mark, Dig), and a top-right Pause button. Feeds
## InputSetup.read_devices for player 1 so replays and sim stay identical.

signal pause_requested

const LAYER := 6
const DEADZONE := 0.14
const SPRINT_PULL := 0.88  # stick drag fraction that also sprints
const NAVY := Color("#14203d")
const CREAM := Color("#fff1d6")
const SAFFRON := Color("#ffb020")
const TURQUOISE := Color("#1fc9b7")

## Shared virtual input for player 1, read by InputSetup.read_devices.
static var active := false
static var move := Vector2.ZERO
static var bits := 0

var forced := false
var showing := false

var _pad: Control
var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _stick_vec := Vector2.ZERO
var _btn_ids: Dictionary[String, int] = {}
var _pause_id := -1
var _buttons: Dictionary[String, Dictionary] = {}


static func reset() -> void:
	active = false
	move = Vector2.ZERO
	bits = 0


func _ready() -> void:
	layer = LAYER
	_pad = Control.new()
	_pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad.draw.connect(_draw_pad)
	add_child(_pad)
	get_viewport().size_changed.connect(_layout)
	_layout()
	set_showing(forced or UiFit.is_phone())


func _exit_tree() -> void:
	clear_held()
	active = false


func set_showing(on: bool) -> void:
	if showing == on:
		return
	showing = on
	visible = on
	active = on
	if not on:
		clear_held()
	if _pad != null:
		_pad.queue_redraw()


func clear_held() -> void:
	_stick_id = -1
	_stick_vec = Vector2.ZERO
	_btn_ids.clear()
	_pause_id = -1
	move = Vector2.ZERO
	bits = 0
	if _pad != null:
		_pad.queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var ev: InputEventScreenTouch = event
		if not showing and ev.pressed:
			set_showing(true)
		if showing:
			var screen := get_viewport().get_visible_rect().size
			if feed_touch(ev.index, ev.position, ev.pressed, screen):
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if showing:
			var drag: InputEventScreenDrag = event
			var screen := get_viewport().get_visible_rect().size
			if feed_drag(drag.index, drag.position, screen):
				get_viewport().set_input_as_handled()
	elif event is InputEventKey and not forced and showing:
		var key_ev: InputEventKey = event
		if key_ev.pressed and not key_ev.echo:
			set_showing(false)


## Processes one touch press or release against `screen`. Returns true if consumed.
func feed_touch(index: int, pos: Vector2, pressed: bool, screen: Vector2) -> bool:
	_compute_buttons(screen)
	if not pressed:
		var used := false
		if index == _stick_id:
			_stick_id = -1
			_stick_vec = Vector2.ZERO
			used = true
		for bid: String in _btn_ids.keys():
			if _btn_ids[bid] == index:
				_btn_ids.erase(bid)
				used = true
		if index == _pause_id:
			_pause_id = -1
			used = true
			if _in_circle(pos, _buttons["pause"]):
				clear_held()
				pause_requested.emit()
		if used:
			_sync_input()
			if _pad != null:
				_pad.queue_redraw()
		return used
	if _in_circle(pos, _buttons["pause"]):
		_pause_id = index
		if _pad != null:
			_pad.queue_redraw()
		return true
	for bid: String in ["plant", "sprint", "sniff", "mark", "dig"]:
		if _in_circle(pos, _buttons[bid]):
			_btn_ids[bid] = index
			_sync_input()
			if _pad != null:
				_pad.queue_redraw()
			return true
	# Left half of screen below top HUD margin starts the floating thumbstick.
	if pos.x < screen.x * 0.52 and pos.y > screen.y * 0.14 and _stick_id == -1:
		var rad := _stick_radius(screen)
		_stick_id = index
		_stick_origin = Vector2(
			clampf(pos.x, rad * 1.1, screen.x * 0.45),
			clampf(pos.y, screen.y * 0.22, screen.y - rad * 1.1)
		)
		_stick_pos = pos
		_update_stick(pos, screen)
		_sync_input()
		if _pad != null:
			_pad.queue_redraw()
		return true
	return false


## Processes a touch drag event for an active thumbstick finger.
func feed_drag(index: int, pos: Vector2, screen: Vector2) -> bool:
	if index != _stick_id:
		return false
	_update_stick(pos, screen)
	_sync_input()
	if _pad != null:
		_pad.queue_redraw()
	return true


func _update_stick(pos: Vector2, screen: Vector2) -> void:
	var rad := _stick_radius(screen)
	var delta := pos - _stick_origin
	var dist := delta.length()
	if dist > rad:
		delta = delta / dist * rad
		dist = rad
	_stick_pos = _stick_origin + delta
	var frac := dist / maxf(rad, 1.0)
	if frac < DEADZONE:
		_stick_vec = Vector2.ZERO
	else:
		var scaled := (frac - DEADZONE) / (1.0 - DEADZONE)
		_stick_vec = delta.normalized() * clampf(scaled, 0.0, 1.0)


func _sync_input() -> void:
	move = _stick_vec
	var mask := 0
	if _btn_ids.has("sprint") or _stick_vec.length() >= SPRINT_PULL:
		mask |= InputFrame.Act.SPRINT
	if _btn_ids.has("plant"):
		mask |= InputFrame.Act.PLANT
	if _btn_ids.has("sniff"):
		mask |= InputFrame.Act.SNIFF
	if _btn_ids.has("mark"):
		mask |= InputFrame.Act.MARK
	if _btn_ids.has("dig"):
		mask |= InputFrame.Act.DIG
	bits = mask


func _layout() -> void:
	if get_viewport() == null:
		return
	_compute_buttons(get_viewport().get_visible_rect().size)
	if _pad != null:
		_pad.queue_redraw()


static func _stick_radius(screen: Vector2) -> float:
	return clampf(minf(screen.x, screen.y) * 0.14, 52.0, 128.0)


func _compute_buttons(screen: Vector2) -> void:
	var unit := clampf(minf(screen.x, screen.y) * 0.095, 34.0, 86.0)
	var pad := unit * 0.55
	var plant_r := unit * 0.92
	var act_r := unit * 0.72
	var small_r := unit * 0.58
	var pause_r := unit * 0.52
	var right := screen.x - pad
	var bottom := screen.y - pad
	var plant_c := Vector2(right - plant_r, bottom - plant_r)
	var sprint_c := Vector2(plant_c.x - plant_r - act_r - unit * 0.35, bottom - act_r)
	var row_y := plant_c.y - plant_r - small_r - unit * 0.42
	_buttons = {
		"plant": {"center": plant_c, "r": plant_r, "label": "Plant", "accent": SAFFRON},
		"sprint": {"center": sprint_c, "r": act_r, "label": "Run", "accent": SAFFRON},
		"sniff":
		{
			"center": Vector2(sprint_c.x - small_r * 0.6, row_y),
			"r": small_r,
			"label": "Sniff",
			"accent": TURQUOISE,
		},
		"mark":
		{
			"center": Vector2((sprint_c.x + plant_c.x) * 0.5, row_y - small_r * 0.4),
			"r": small_r,
			"label": "Mark",
			"accent": TURQUOISE,
		},
		"dig":
		{
			"center": Vector2(right - small_r, row_y),
			"r": small_r,
			"label": "Dig",
			"accent": TURQUOISE,
		},
		"pause":
		{
			"center": Vector2(right - pause_r, pad + pause_r),
			"r": pause_r,
			"label": "||",
			"accent": CREAM,
		},
	}


static func _in_circle(pos: Vector2, btn: Dictionary) -> bool:
	var c: Vector2 = btn["center"]
	var r: float = btn["r"]
	return pos.distance_to(c) <= r * 1.15


func _draw_pad() -> void:
	if not showing or get_viewport() == null:
		return
	var screen := get_viewport().get_visible_rect().size
	_compute_buttons(screen)
	var rad := _stick_radius(screen)
	var rest := Vector2(rad * 1.55, screen.y - rad * 1.55)
	var origin := _stick_origin if _stick_id != -1 else rest
	var knob := _stick_pos if _stick_id != -1 else rest
	var alpha := 0.55 if _stick_id != -1 else 0.3
	_pad.draw_circle(origin, rad, Color(NAVY, alpha * 0.65))
	_pad.draw_arc(origin, rad, 0.0, TAU, 36, Color(CREAM, alpha + 0.15), 2.5, true)
	var knob_col := SAFFRON if _stick_vec.length() >= SPRINT_PULL else CREAM
	_pad.draw_circle(knob, rad * 0.38, Color(knob_col, alpha + 0.25))
	var font := ThemeDB.fallback_font
	for bid: String in _buttons:
		var btn: Dictionary = _buttons[bid]
		var c: Vector2 = btn["center"]
		var r: float = btn["r"]
		var accent: Color = btn["accent"]
		var held := _btn_ids.has(bid) or (bid == "pause" and _pause_id != -1)
		var fill := Color(accent, 0.65) if held else Color(NAVY, 0.52)
		var ring := Color(accent, 0.95) if held else Color(CREAM, 0.55)
		_pad.draw_circle(c, r, fill)
		_pad.draw_arc(c, r, 0.0, TAU, 32, ring, 2.5, true)
		var raw_label: String = btn["label"]
		var text := raw_label if raw_label == "||" else Words.t(raw_label)
		var fsize := clampi(int(r * 0.42), 12, 26)
		var tsize := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
		var text_col := NAVY if held else CREAM
		_pad.draw_string(
			font,
			c + Vector2(-tsize.x * 0.5, tsize.y * 0.3),
			text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			fsize,
			text_col
		)
