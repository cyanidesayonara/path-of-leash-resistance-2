class_name ResultsCard
extends CanvasLayer
## End-of-walk results card (backlog 40, "Show it to strangers"): pops up when
## a mission finishes or fails, showing stars that land one by one, goals,
## phone cracks and the combo score as tiles, a dry dog-POV quip, the stamp,
## and one-click/one-key Replay (R) or the metro map (T). Pure ui/ layer.

signal replay_requested
signal menu_requested

## How long the stars take to land, one after another.
const STAR_BEAT := 0.16

var shown := false
var stamp_text := ""
var _root: Control
var _panel: PanelContainer
var _kicker: Label
var _head: Label
var _title: Label
var _star_row: UiShapes.StarRow
var _stats: HBoxContainer
var _goals_val: Label
var _cracks_val: Label
var _score_val: Label
var _score_card: Control
var _quip: Label
var _stamp: PanelContainer
var _stamp_label: Label
var _again: Button
var _style: StyleBoxFlat


func _init() -> void:
	visible = false


func _ready() -> void:
	layer = 18
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiFit.wrap(self, _root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(UiTheme.NAVY_DEEP, 0.45)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(520, 0)
	_style = UiTheme.panel_box()
	_style.set_border_width_all(2)
	_panel.add_theme_stylebox_override("panel", _style)
	center.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_panel.add_child(box)
	_kicker = _label("", "Kicker", true)
	box.add_child(_kicker)
	_head = _label("", "Heading", true)
	_head.add_theme_font_size_override("font_size", 40)
	box.add_child(_head)
	_title = _label("", "Muted", true)
	box.add_child(_title)
	_star_row = UiShapes.StarRow.new(24.0)
	_star_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_star_row)
	_stats = HBoxContainer.new()
	_stats.alignment = BoxContainer.ALIGNMENT_CENTER
	_stats.add_theme_constant_override("separation", 10)
	box.add_child(_stats)
	_goals_val = _tile("GOALS")
	_cracks_val = _tile("PHONE CRACKS")
	_score_val = _tile("COMBO SCORE")
	_score_card = _score_val.get_parent().get_parent() as Control
	_quip = _label("", "Body", true)
	_quip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quip.add_theme_font_override("font", UiTheme.body(500))
	box.add_child(_quip)
	_stamp = PanelContainer.new()
	_stamp.theme_type_variation = "Chip"
	_stamp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_stamp.visible = false
	box.add_child(_stamp)
	_stamp_label = _label("", "Body", true)
	_stamp_label.add_theme_color_override("font_color", UiTheme.NAVY_DEEP)
	_stamp_label.add_theme_font_override("font", UiTheme.body(700))
	_stamp_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stamp_label.custom_minimum_size = Vector2(420, 0)
	_stamp.add_child(_stamp_label)
	box.add_child(HSeparator.new())
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	_again = Button.new()
	_again.text = "Walk again   R"
	_again.custom_minimum_size = Vector2(200, 46)
	_again.pressed.connect(func() -> void: replay_requested.emit())
	row.add_child(_again)
	var walks := Button.new()
	walks.text = "Metro map   T"
	walks.custom_minimum_size = Vector2(200, 46)
	walks.pressed.connect(func() -> void: menu_requested.emit())
	row.add_child(walks)
	UiMotion.lean_buttons(_root)


func _tile(caption: String) -> Label:
	var card := PanelContainer.new()
	card.theme_type_variation = "Card"
	card.custom_minimum_size = Vector2(140, 0)
	_stats.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	card.add_child(col)
	var val := _label("0", "Stat", true)
	val.add_theme_font_size_override("font_size", 30)
	col.add_child(val)
	col.add_child(_label(caption, "Small", true))
	return val


static func _label(text: String, role: String, centred := false) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = role
	if centred:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Shows the card for a finished or failed walk.
func show_mission(m: MissionSim) -> void:
	var c := m.cracks[0] if not m.cracks.is_empty() else 0
	show_result(
		m.state == MissionSim.State.FINISHED,
		m.mission.title,
		m.stars(),
		m.goals_done(),
		m.mission.goals.size(),
		c,
		m.mission.cracks
	)
	if _head != null and m.boss_part > 0 and m.state == MissionSim.State.FINISHED:
		_head.text = "Settled"
	if _again != null:
		_again.text = again_for(m)


## What R does next: after a lost fight, back to the part it was lost in.
static func again_for(m: MissionSim) -> String:
	if m.state == MissionSim.State.FAILED and m.boss_part > 1:
		return ["Back to part two   R", "Back to part three   R"][m.boss_part - 2]
	return "Walk again   R"


func show_result(
	finished: bool, title: String, star_count: int, done: int, total: int, cracks: int, limit: int
) -> void:
	shown = true
	visible = true
	if _head == null:
		return
	var accent := UiTheme.SAFFRON if finished else UiTheme.MAGENTA
	_kicker.text = "HOME AGAIN" if finished else "WALK OVER"
	_kicker.add_theme_color_override("font_color", accent)
	_head.text = "Walk complete" if finished else "Phone broken"
	_style.border_color = Color(accent, 0.8)
	_title.text = title
	_star_row.color = accent
	_star_row.set_lit(0, 3)
	_star_row.visible = finished
	_goals_val.text = "%d/%d" % [done, total]
	_cracks_val.text = "%d/%d" % [cracks, limit]
	_score_card.visible = false
	_quip.text = '"%s"' % Words.t(quip_for(finished, star_count))
	if finished:
		_land_stars(clampi(star_count, 0, 3))
	_again.grab_focus()
	UiMotion.enter(_panel)


## Each star lands a beat after the one before it.
func _land_stars(n: int) -> void:
	if not is_inside_tree():
		_star_row.set_lit(n, 3)
		return
	var tw := create_tween()
	for i in n:
		tw.tween_interval(STAR_BEAT)
		tw.tween_callback(func() -> void: _star_row.set_lit(i + 1, 3))


## The stamp this walk earned and the stations it opened (docs/specs/loop.md).
func show_stamp(text: String) -> void:
	stamp_text = text
	if _stamp != null:
		_stamp_label.text = text
		_stamp.visible = text != ""


## The walk's combo score under the goals line (docs/specs/combos.md), each
## pair's in co-op: a score, never a star (decision 19).
func show_score(scores: PackedInt32Array) -> void:
	if _score_val == null:
		return
	var total := 0
	var each: Array[String] = []
	for i in scores.size():
		total += scores[i]
		each.append("%d" % scores[i])
	if total <= 0:
		return
	_score_val.text = " + ".join(each) if scores.size() > 1 else "%d" % total
	_score_card.visible = true


func hide_card() -> void:
	shown = false
	visible = false


static func format_stars(star_count: int) -> String:
	var n := clampi(star_count, 0, 3)
	var parts: Array[String] = []
	for i in 3:
		parts.append("*" if i < n else "-")
	return " ".join(parts)


static func quip_for(finished: bool, star_count: int) -> String:
	if not finished:
		return "Dropped the phone again. Classic human."
	if star_count >= 3:
		return "Best walk ever. Extra treats owed."
	if star_count == 2:
		return "Solid outing. Barely pulled their arm off."
	return "Home in one piece. Could have sniffed more."
