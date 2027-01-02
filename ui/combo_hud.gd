class_name ComboHud
extends CanvasLayer
## Each pair's combo on screen (docs/specs/combos.md): the open chain's
## multiplier, tricks and points over its window running out, the banked
## score, and a line when a chain banks or is lost. Drawn with HudKit; reads
## the sim, never writes it. Hidden until a pair has done a trick.

## Seconds a banked or lost line stays up.
const FLASH := 1.6
## Kinds of trick a line names: the newest, or it would not fit its spot.
const KINDS := 2
## Under this share of its window a chain's meter turns magenta.
const HURRY := 0.3

var _world: SimWorld
var _box: VBoxContainer
## One per pair.
var _lines: Array[Line] = []


static func of(world: SimWorld) -> ComboHud:
	var h := ComboHud.new()
	h._world = world
	return h


func _ready() -> void:
	layer = 6
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 6)
	add_child(_box)


func _process(delta: float) -> void:
	if _world == null:
		return
	var n := _world.combos.size()
	if _lines.size() != n:
		for line in _lines:
			line.free()
		_lines.clear()
		HudSpots.pin(_box, HudSpots.COMBOS_OF_TWO if n > 1 else HudSpots.COMBOS)
		for c in _world.combos:
			var line := Line.new(c, n > 1)
			if n > 1:
				line.size_flags_horizontal = Control.SIZE_SHRINK_END
			_box.add_child(line)
			_lines.append(line)
	for i in n:
		_lines[i].read(_world.combos[i], delta)


## The open chain's tricks: "WRAP x2 + WHIRL". Repeats are collapsed, the
## newest kind last, and only the last few are named.
static func tricks(c: ComboSim) -> String:
	var order: Array[int] = []
	var count: Dictionary[int, int] = {}
	for k in c.tricks:
		order.erase(k)
		order.append(k)
		count[k] = count.get(k, 0) + 1
	var names: Array[String] = []
	if order.size() > KINDS:
		names.append("...")
		order = order.slice(-KINDS)
	for k in order:
		var times: int = count[k]
		names.append(Words.t(ComboSim.NAMES[k]) + (" x%d" % times if times > 1 else ""))
	return " + ".join(names)


## One pair's line.
class Line:
	extends PanelContainer

	var chain: HBoxContainer
	var times: Label
	var chip: PanelContainer
	var names: Label
	var meter: HudKit.Meter
	var points: Label
	var flash: Label
	var score: Label
	var _banks := 0
	var _losses := 0
	var _multiplier := 0
	var _flash_left := 0.0

	func _init(c: ComboSim, tagged: bool) -> void:
		_banks = c.banks
		_losses = c.losses
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var kit := HudKit.panel()
		add_theme_stylebox_override("panel", kit.get_theme_stylebox("panel"))
		kit.free()
		var row := HudKit.row(14)
		add_child(row)
		if tagged:
			row.add_child(HudKit.tag(c.pair))
		chain = HudKit.row(12)
		row.add_child(chain)
		chip = PanelContainer.new()
		chip.theme_type_variation = "Chip"
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		times = HudKit.label("Accent")
		times.add_theme_color_override("font_color", UiTheme.NAVY_DEEP)
		chip.add_child(times)
		chain.add_child(chip)
		var middle := VBoxContainer.new()
		middle.add_theme_constant_override("separation", 5)
		middle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chain.add_child(middle)
		names = HudKit.label("Kicker")
		names.add_theme_color_override("font_color", UiTheme.CREAM)
		middle.add_child(names)
		meter = HudKit.Meter.new()
		middle.add_child(meter)
		points = HudKit.label("Subhead")
		chain.add_child(points)
		flash = HudKit.label("Accent")
		row.add_child(flash)
		score = HudKit.label("Muted")
		row.add_child(score)
		visible = false

	func read(c: ComboSim, delta: float) -> void:
		if c.banks > _banks:
			_say(Words.t("BANKED +%d") % c.last_banked, "Accent")
		elif c.losses > _losses:
			_say(Words.t("PHONE! LOST %d") % c.last_lost, "Danger")
		_banks = c.banks
		_losses = c.losses
		_flash_left = maxf(0.0, _flash_left - delta)
		var open := c.multiplier > 0
		chain.visible = open
		flash.visible = not open and _flash_left > 0.0
		score.text = Words.t("Score %d") % c.score
		score.visible = c.score > 0 and not open
		visible = open or flash.visible or score.visible
		if open:
			var left := c.window / ComboSim.WINDOW
			times.text = "x%d" % c.multiplier
			names.text = ComboHud.tricks(c)
			points.text = str(c.points)
			meter.show_share(left, UiTheme.MAGENTA if left < HURRY else UiTheme.SAFFRON)
			if c.multiplier > _multiplier:
				HudKit.pop(chip)
		_multiplier = c.multiplier

	func _say(text: String, role: String) -> void:
		flash.text = text
		flash.theme_type_variation = role
		_flash_left = FLASH
		HudKit.pop(flash, 1.2)
