class_name MissionHud
extends CanvasLayer
## The mission's HUD (docs/specs/missions.md, item 8), diegetic as
## ART_DIRECTION.md (UI) asks: the goals are a to-do list on the human's
## phone, top left, and each crack the phone takes is drawn across its
## screen. A goal met ticks with a pop. Reads the sim, never writes it.

const PHONES: Array[String] = ["whole", "cracked once", "cracked twice"]
const BODY := Color("#0d111c")
const SCREEN := Color("#1b2540")
const DONE := Color("#7ee0b0")

## A lesson is being shown (SessionLessons): watch, do not try yet.
var watching := false
var _world: SimWorld
var _root: PanelContainer
var _app: Label
var _title: Label
var _rows: VBoxContainer
var _foot: Label
var _cracks: _CrackLayer
var _shown := ""
var _done_was := PackedByteArray()


## Cracks across the phone's screen, the same lines every run.
class _CrackLayer:
	extends Control

	var cracks := 0

	func _draw() -> void:
		if cracks <= 0:
			return
		var rng := RandomNumberGenerator.new()
		rng.seed = 4242
		for k in cracks:
			var start := Vector2(
				rng.randf_range(0.15, 0.85) * size.x, rng.randf_range(0.2, 0.8) * size.y
			)
			for _arm in 5:
				var p := start
				var dir := Vector2.from_angle(rng.randf() * TAU)
				for _seg in 6:
					var nxt := (
						p + dir.rotated(rng.randf_range(-0.6, 0.6)) * rng.randf_range(10.0, 26.0)
					)
					draw_line(p, nxt, Color(1, 1, 1, 0.55), 1.4, true)
					draw_line(
						p + Vector2(1, 1), nxt + Vector2(1, 1), Color(0, 0, 0, 0.35), 1.0, true
					)
					p = nxt
			draw_circle(start, 3.0 + k, Color(1, 1, 1, 0.35))


func bind(world: SimWorld) -> void:
	_world = world


static func of(world: SimWorld) -> MissionHud:
	var h := MissionHud.new()
	h.bind(world)
	return h


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_shown = ""


## Says it again: the player has other keys now.
func refresh() -> void:
	_shown = ""


func _ready() -> void:
	layer = 10
	_root = PanelContainer.new()
	var body := StyleBoxFlat.new()
	body.bg_color = BODY
	body.set_corner_radius_all(26)
	body.set_content_margin_all(9)
	body.shadow_color = Color(0, 0, 0, 0.35)
	body.shadow_size = 14
	body.shadow_offset = Vector2(0, 6)
	body.anti_aliasing = true
	_root.add_theme_stylebox_override("panel", body)
	_root.position = Vector2(HudSpots.MARGIN, HudSpots.MARGIN)
	_root.custom_minimum_size = Vector2(370, 0)
	_root.add_to_group(HudSpots.PANELS)
	add_child(_root)
	var screen := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = SCREEN
	sb.set_corner_radius_all(19)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 14
	screen.add_theme_stylebox_override("panel", sb)
	_root.add_child(screen)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	screen.add_child(col)
	var bar := HBoxContainer.new()
	col.add_child(bar)
	_app = _label("TO DO", "Kicker")
	_app.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(_app)
	var notch := ColorRect.new()
	notch.custom_minimum_size = Vector2(46, 5)
	notch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	notch.color = Color(1, 1, 1, 0.12)
	bar.add_child(notch)
	_title = _label("", "Subhead")
	col.add_child(_title)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 3)
	col.add_child(_rows)
	_foot = _label("", "Small")
	col.add_child(_foot)
	_cracks = _CrackLayer.new()
	_cracks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cracks.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(_cracks)


func _process(_delta: float) -> void:
	if _world == null or _world.mission == null:
		_root.visible = false
		return
	_root.visible = true
	var m := _world.mission
	var text := describe(m) + ("\nwatch" if watching else "")
	if text == _shown:
		return
	_shown = text
	_app.text = Words.t("TO DO")
	_title.text = m.mission.title
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	var at := m.lesson() if m.mission.lessons else -1
	if at >= 0:
		_teach(m, at)
	for g in m.mission.goals.size():
		if at >= 0:
			break
		var met := m.done[g] == 1
		if g == m.mission.core_goals():
			_rows.add_child(_label("BONUS FOR TWO DOGS", "Kicker"))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var tick := _Tick.new()
		tick.on = met
		row.add_child(tick)
		var l := _label(KeyNames.fill(m.mission.goals[g].label), "Body" if not met else "Muted")
		l.add_theme_font_size_override("font_size", 15)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(290, 0)
		row.add_child(l)
		_rows.add_child(row)
		if met and (g >= _done_was.size() or _done_was[g] == 0):
			_pop(tick)
	_done_was = m.done.duplicate()
	_foot.text = _footer(m)
	var worst := 0
	for c in m.cracks:
		worst = maxi(worst, c)
	_cracks.cracks = worst
	_cracks.queue_redraw()
	_root.reset_size()


## One lesson, and how it is done, in place of the list.
func _teach(m: MissionSim, at: int) -> void:
	var g := m.mission.goals[at]
	_app.text = Words.t("LESSON %d OF %d") % [at + 1, m.mission.goals.size()]
	if watching:
		_app.text = Words.t("WATCH")
	_title.text = KeyNames.fill(g.label)
	var how := _label(KeyNames.fill(g.hint), "Body")
	how.add_theme_font_size_override("font_size", 16)
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	how.custom_minimum_size = Vector2(300, 0)
	_rows.add_child(how)


static func _footer(m: MissionSim) -> String:
	var phones: Array[String] = []
	for c in m.cracks:
		phones.append(phone(c, m.mission.cracks))
	var line := Words.t("Phone %s") % ", ".join(phones)
	match m.state:
		MissionSim.State.FINISHED:
			line = Words.t("Home. R to walk it again.")
		MissionSim.State.FAILED:
			line = Words.t("The phone broke. R to try again.")
	return line


func _pop(c: Control) -> void:
	c.pivot_offset = Vector2(9, 9)
	c.scale = Vector2.ONE * 1.8
	var tw := c.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE, 0.35)


## A round check: a ring, filled and ticked when the goal is met.
class _Tick:
	extends Control

	var on := false

	func _init() -> void:
		custom_minimum_size = Vector2(18, 18)
		size_flags_vertical = Control.SIZE_SHRINK_BEGIN

	func _draw() -> void:
		var c := Vector2(9, 11)
		if on:
			draw_circle(c, 8.0, DONE)
			draw_polyline(
				PackedVector2Array([c + Vector2(-4, 0), c + Vector2(-1, 3), c + Vector2(4, -3)]),
				BODY,
				2.2,
				true
			)
		else:
			draw_arc(c, 7.0, 0.0, TAU, 24, Color(1, 1, 1, 0.45), 1.6, true)


static func _label(text: String, role: String) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = role
	return l


## The HUD's text for `m`, one line each.
static func describe(m: MissionSim) -> String:
	var lines: Array[String] = [m.mission.title]
	for g in m.mission.goals.size():
		var mark := "[x]" if m.done[g] == 1 else "[ ]"
		if g == m.mission.core_goals():
			lines.append(Words.t("BONUS FOR TWO DOGS"))
		lines.append("%s %s" % [mark, KeyNames.fill(m.mission.goals[g].label)])
	var phones: Array[String] = []
	for c in m.cracks:
		phones.append(phone(c, m.mission.cracks))
	lines.append("Phone: %s" % ", ".join(phones))
	match m.state:
		MissionSim.State.FINISHED:
			var stars := m.stars()
			lines.append(
				"Home. %d %s of 3. R to walk it again." % [stars, "star" if stars == 1 else "stars"]
			)
		MissionSim.State.FAILED:
			lines.append("The phone broke. R to try again.")
	return "\n".join(lines)


## A phone with `cracks` of the `most` it takes, in words.
static func phone(cracks: int, most: int) -> String:
	if cracks >= most:
		return Words.t("broken")
	if cracks < PHONES.size():
		return Words.t(PHONES[cracks])
	return Words.t("cracked %d times") % cracks
