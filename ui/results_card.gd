class_name ResultsCard
extends CanvasLayer
## End-of-walk results card (backlog 40, "Show it to strangers"): pops up when
## a mission finishes or fails, showing stars, goals, phone cracks, a dry
## dog-POV quip, and one-click/one-key Replay (R) or the metro map (T). Pure ui/ layer.

signal replay_requested
signal menu_requested

var shown := false
var stamp_text := ""
var _head: Label
var _title: Label
var _stars: Label
var _stats: Label
var _quip: Label
var _stamp: Label
var _style: StyleBoxFlat


func _init() -> void:
	visible = false


func _ready() -> void:
	layer = 18
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(390, 0)
	_style = StyleBoxFlat.new()
	_style.bg_color = Color(0.08, 0.13, 0.24, 0.92)
	_style.border_color = Color("#ffb020")
	_style.set_border_width_all(3)
	_style.set_corner_radius_all(6)
	_style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", _style)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	_head = Label.new()
	_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_head.add_theme_font_size_override("font_size", 24)
	box.add_child(_head)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_color_override("font_color", Color("#f5ead6"))
	box.add_child(_title)
	_stars = Label.new()
	_stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stars.add_theme_font_size_override("font_size", 26)
	_stars.add_theme_color_override("font_color", Color("#ffb020"))
	box.add_child(_stars)
	_stats = Label.new()
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats.add_theme_color_override("font_color", Color("#dce4f0"))
	box.add_child(_stats)
	_quip = Label.new()
	_quip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quip.add_theme_color_override("font_color", Color("#b8c8dc"))
	box.add_child(_quip)
	_stamp = Label.new()
	_stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stamp.add_theme_color_override("font_color", Color("#ffb020"))
	_stamp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stamp.visible = false
	box.add_child(_stamp)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var again := Button.new()
	again.text = "[R] Walk again"
	again.pressed.connect(func() -> void: replay_requested.emit())
	row.add_child(again)
	var walks := Button.new()
	walks.text = "[T] Metro map"
	walks.pressed.connect(func() -> void: menu_requested.emit())
	row.add_child(walks)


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


func show_result(
	finished: bool, title: String, star_count: int, done: int, total: int, cracks: int, limit: int
) -> void:
	shown = true
	visible = true
	if _head == null:
		return
	_head.text = "WALK COMPLETE" if finished else "PHONE BROKEN!"
	_head.add_theme_color_override("font_color", Color("#ffb020") if finished else Color("#e5484d"))
	_style.border_color = Color("#ffb020") if finished else Color("#e5484d")
	_title.text = title
	_stars.text = format_stars(star_count)
	_stats.text = "%d / %d goals   |   %d / %d phone cracks" % [done, total, cracks, limit]
	_quip.text = quip_for(finished, star_count)


## The Llista items met on this walk (docs/specs/llista.md).
func show_llista(labels: Array[String]) -> void:
	if _stamp == null or labels.is_empty():
		return
	var line := "Llista: %s" % ", ".join(labels)
	stamp_text = line if stamp_text == "" else "%s\n%s" % [stamp_text, line]
	_stamp.text = stamp_text
	_stamp.visible = true


## The stamp this walk earned and the stations it opened (docs/specs/loop.md).
func show_stamp(text: String) -> void:
	stamp_text = text if stamp_text == "" else "%s\n%s" % [text, stamp_text]
	if _stamp != null:
		_stamp.text = stamp_text
		_stamp.visible = stamp_text != ""


## The walk's combo score under the goals line (docs/specs/combos.md), each
## pair's in co-op: a score, never a star (decision 19).
func show_score(scores: PackedInt32Array) -> void:
	if _stats == null:
		return
	var total := 0
	var each: Array[String] = []
	for i in scores.size():
		total += scores[i]
		each.append("P%d %d" % [i + 1, scores[i]])
	if total <= 0:
		return
	if scores.size() > 1:
		_stats.text += "\nCombo score  %s" % "   ".join(each)
	else:
		_stats.text += "\nCombo score %d" % total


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
