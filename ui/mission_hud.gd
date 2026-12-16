class_name MissionHud
extends CanvasLayer
## The mission's minimal HUD (docs/specs/missions.md, item 8): its title,
## each goal and whether it is done, each phone's state, and at the end the
## stars or the broken phone. Text only until ART_DIRECTION.md's look for
## it; reads the sim, never writes it.

const FONT_SIZE := 18
const BACKGROUND := Color(0.08, 0.08, 0.1, 0.78)
const PHONES: Array[String] = ["whole", "cracked once", "cracked twice"]

var _world: SimWorld
var _panel: PanelContainer
var _label: Label
var _shown := ""


func bind(world: SimWorld) -> void:
	_world = world


static func of(world: SimWorld) -> MissionHud:
	var h := MissionHud.new()
	h.bind(world)
	return h


func _ready() -> void:
	_panel = PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = BACKGROUND
	box.set_content_margin_all(10)
	box.set_corner_radius_all(6)
	_panel.add_theme_stylebox_override("panel", box)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size = Vector2(HudSpots.width(HudSpots.GOALS) - 20.0, 0)
	_panel.add_child(_label)
	_panel.position = Vector2(HudSpots.MARGIN, HudSpots.MARGIN)
	add_child(_panel)


func _process(_delta: float) -> void:
	if _world == null or _world.mission == null:
		_panel.visible = false
		return
	var text := describe(_world.mission)
	if text != _shown:
		_shown = text
		_label.text = text
		_panel.reset_size()
	_panel.visible = true


## The HUD's text for `m`, one line each.
static func describe(m: MissionSim) -> String:
	var lines: Array[String] = [m.mission.title]
	for g in m.mission.goals.size():
		var mark := "[x]" if m.done[g] == 1 else "[ ]"
		lines.append("%s %s" % [mark, m.mission.goals[g].label])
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
		return "broken"
	if cracks < PHONES.size():
		return PHONES[cracks]
	return "cracked %d times" % cracks
