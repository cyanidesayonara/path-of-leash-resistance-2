class_name LlistaPanel
extends CanvasLayer
## The barri's Llista on screen (docs/specs/llista.md): a paper list of
## things to do, find and reach, each ticked when met; core items marked,
## hidden ones a hint until found. L in play, or the pause menu, opens it;
## L or Esc closes it. Fed plain data by the app; pure ui/.

const PAPER := Color("#f6f0e2")
const INK := Color("#14203d")
const INK_SOFT := Color(0.08, 0.13, 0.24, 0.55)
const FOOT_STAMPS := "The core and the first walk stamp the card.  L or Esc to close"
const FOOT_PRIDE := "The first walk stamps the card. The rest is for the nose.  L or Esc to close"
const TICK := Color("#2f9e6a")

var showing := false
var _root: Control
var _panel: PanelContainer
var _title: Label
var _count: Label
var _bar: ProgressBar
var _list: VBoxContainer
## {label, met, core, hidden, hint}, in the list's order.
var _items: Array[Dictionary] = []
var _foot: Label
var _counts := true


func _init() -> void:
	visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_rebuild()


func _ready() -> void:
	build()


## Makes the panel's controls; _ready calls it, tests may call it first.
func build() -> void:
	if _root != null:
		return
	layer = 23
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
	var paper := UiTheme.panel_box(PAPER, Color(INK, 0.2), 6)
	paper.set_content_margin_all(34)
	paper.content_margin_left = 46
	_panel.add_theme_stylebox_override("panel", paper)
	_panel.custom_minimum_size = Vector2(620, 0)
	_panel.rotation_degrees = -0.6
	center.add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	_panel.add_child(col)
	var kick := _label("THINGS TO DO, FIND AND REACH", "Kicker")
	kick.add_theme_color_override("font_color", UiTheme.STAMP_RED)
	col.add_child(kick)
	var top := HBoxContainer.new()
	col.add_child(top)
	_title = _label("", "Heading")
	_title.add_theme_color_override("font_color", INK)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)
	_count = _label("", "Accent")
	_count.add_theme_color_override("font_color", INK)
	_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_count)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 8)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(INK, 0.12)
	bg.set_corner_radius_all(99)
	_bar.add_theme_stylebox_override("background", bg)
	col.add_child(_bar)
	col.add_child(_gap(10))
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	col.add_child(_list)
	col.add_child(_gap(8))
	_foot = _label(FOOT_STAMPS if _counts else FOOT_PRIDE, "Small")
	_foot.add_theme_color_override("font_color", INK_SOFT)
	col.add_child(_foot)
	_rebuild()


## What the core is for: a barri past the tutorial needs its core items to
## be stamped (decision 36); Gràcia stamps on its first walk.
func set_counts_for_stamp(counts: bool) -> void:
	_counts = counts
	if _foot != null:
		_foot.text = FOOT_STAMPS if counts else FOOT_PRIDE


## The list to show: its title and each item as {label, met, core, hidden, hint}.
func set_list(title: String, items: Array[Dictionary]) -> void:
	_items = items
	if _title != null:
		_title.text = title
	_rebuild()


func met_count() -> int:
	var n := 0
	for it in _items:
		if it.get("met", false) == true:
			n += 1
	return n


func open() -> void:
	showing = true
	visible = true
	if _panel != null:
		UiMotion.enter(_panel)


func close() -> void:
	showing = false
	visible = false


func toggle() -> bool:
	if showing:
		close()
	else:
		open()
	return showing


## L toggles it; Esc closes it. While it shows it takes every key.
func handle_key(code: Key) -> bool:
	if code == KEY_L:
		toggle()
		return true
	if not showing:
		return false
	if code == KEY_ESCAPE:
		close()
	return true


## The text a row shows: the label, or for a hidden item not yet met its hint.
static func row_text(item: Dictionary) -> String:
	var met: bool = item.get("met", false) == true
	if item.get("hidden", false) == true and not met:
		return Words.t("Hidden: %s") % Words.t(str(item.get("hint", "")))
	return str(item.get("label", ""))


func _rebuild() -> void:
	if _list == null:
		return
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for it in _items:
		_list.add_child(_row(it))
	var n := met_count()
	_count.text = "%d / %d" % [n, _items.size()]
	_bar.max_value = maxi(1, _items.size())
	_bar.value = n


func _row(it: Dictionary) -> HBoxContainer:
	var met: bool = it.get("met", false) == true
	var hid: bool = it.get("hidden", false) == true and not met
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var tick := _Tick.new()
	tick.on = met
	tick.mystery = hid
	row.add_child(tick)
	var l := _label(row_text(it), "Body")
	l.add_theme_font_override("font", UiTheme.body(400 if hid else 550))
	l.add_theme_color_override("font_color", INK_SOFT if met or hid else INK)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(l)
	if it.get("core", false) == true:
		var chip := PanelContainer.new()
		chip.theme_type_variation = "Chip"
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var c := _label("CORE", "Small")
		c.add_theme_color_override("font_color", INK)
		c.add_theme_font_override("font", UiTheme.body(750))
		chip.add_child(c)
		row.add_child(chip)
	return row


## A hand-drawn box: ticked when met, a question mark when hidden.
class _Tick:
	extends Control

	var on := false
	var mystery := false

	func _init() -> void:
		custom_minimum_size = Vector2(22, 22)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		var r := Rect2(Vector2(2, 2), Vector2(18, 18))
		draw_rect(r, Color(INK, 0.7), false, 2.0, true)
		if on:
			draw_polyline(
				PackedVector2Array([Vector2(4, 10), Vector2(10, 17), Vector2(22, 0)]),
				TICK,
				3.4,
				true
			)
		elif mystery:
			draw_string(
				UiTheme.display(800),
				Vector2(6, 17),
				"?",
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				16,
				Color(INK, 0.5)
			)


static func _label(text: String, role: String) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = role
	return l


static func _gap(px: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, px)
	return c
