class_name ComboHud
extends CanvasLayer
## Each pair's combo on screen (docs/specs/combos.md): the open chain's
## tricks, points and multiplier with its window running out, the banked
## score, and a line when a chain banks or is lost. Text only until
## ART_DIRECTION.md's look for it; reads the sim, never writes it. Hidden
## until a pair has done a trick.

## Below the place banner at the top: the business prompt owns the bottom.
const TOP := 64
const FONT_SIZE := 20
const BACKGROUND := Color(0.08, 0.08, 0.1, 0.78)
const BANKED := Color("#ffb020")
const LOST := Color("#e5484d")
## Seconds a banked or lost line stays up.
const FLASH := 1.6
## Characters of the window's bar when it is full.
const BAR := 10

var _world: SimWorld
var _panel: PanelContainer
var _box: VBoxContainer
## One line per pair, each in its own color.
var _labels: Array[Label] = []
var _banks_seen := PackedInt32Array()
var _losses_seen := PackedInt32Array()
var _flash: Array[String] = []
var _flash_left := PackedFloat64Array()


static func of(world: SimWorld) -> ComboHud:
	var h := ComboHud.new()
	h._world = world
	return h


func _ready() -> void:
	layer = 6
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.set_content_margin_all(10)
	style.set_corner_radius_all(6)
	_panel.add_theme_stylebox_override("panel", style)
	_box = VBoxContainer.new()
	_panel.add_child(_box)
	_panel.visible = false
	add_child(_panel)


func _process(delta: float) -> void:
	if _world == null or _world.combos.is_empty():
		_panel.visible = false
		return
	var n := _world.combos.size()
	if _labels.size() != n:
		_setup(n)
	var any := false
	for i in n:
		var c := _world.combos[i]
		if c.banks > _banks_seen[i]:
			_banks_seen[i] = c.banks
			_flash[i] = Words.t("BANKED +%d") % c.last_banked
			_flash_left[i] = FLASH
		if c.losses > _losses_seen[i]:
			_losses_seen[i] = c.losses
			_flash[i] = Words.t("PHONE! LOST %d") % c.last_lost
			_flash_left[i] = FLASH
		_flash_left[i] = maxf(0.0, _flash_left[i] - delta)
		var flashing := _flash_left[i] > 0.0
		var text := describe(c, _flash[i] if flashing else "", n > 1)
		var lbl := _labels[i]
		var color := Color.WHITE
		if flashing and c.multiplier == 0:
			color = BANKED if _flash[i].begins_with("BANKED") else LOST
		lbl.add_theme_color_override("font_color", color)
		lbl.visible = text != ""
		if lbl.text != text:
			lbl.text = text
			_panel.reset_size()
		any = any or text != ""
	_panel.visible = any
	var view := get_viewport().get_visible_rect().size if get_viewport() != null else Vector2.ZERO
	_panel.position = Vector2((view.x - _panel.size.x) * 0.5, TOP)


func _setup(n: int) -> void:
	for lbl in _labels:
		lbl.queue_free()
	_labels.clear()
	_banks_seen.resize(n)
	_losses_seen.resize(n)
	_flash_left.resize(n)
	_flash.resize(n)
	for i in n:
		var lbl := Label.new()
		lbl.add_theme_font_size_override("font_size", FONT_SIZE)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_box.add_child(lbl)
		_labels.append(lbl)
		_banks_seen[i] = _world.combos[i].banks
		_losses_seen[i] = _world.combos[i].losses
		_flash[i] = ""
		_flash_left[i] = 0.0


## One pair's line: "WRAP x2 + WHIRL  400 x3  [#####-----]   Score 700", or
## the flash, or "" before the pair has scored anything. Repeats are
## collapsed in order of first use, so a long chain stays one short line.
static func describe(c: ComboSim, flash: String, name_pair: bool) -> String:
	var parts: Array[String] = []
	if name_pair:
		parts.append("P%d" % (c.pair + 1))
	if c.multiplier > 0:
		var order: Array[int] = []
		var count: Dictionary[int, int] = {}
		for k in c.tricks:
			if not count.has(k):
				order.append(k)
			count[k] = count.get(k, 0) + 1
		var names: Array[String] = []
		for k in order:
			var times: int = count[k]
			names.append(Words.t(ComboSim.NAMES[k]) + (" x%d" % times if times > 1 else ""))
		var full := roundi(clampf(c.window / ComboSim.WINDOW, 0.0, 1.0) * BAR)
		var bar := "#".repeat(full) + "-".repeat(BAR - full)
		parts.append("%s  %d x%d  [%s]" % [" + ".join(names), c.points, c.multiplier, bar])
	elif flash != "":
		parts.append(flash)
	if c.score > 0 or c.multiplier > 0 or flash != "":
		parts.append(Words.t("Score %d") % c.score)
	if parts.size() <= (1 if name_pair else 0):
		return ""
	return "   ".join(parts)
