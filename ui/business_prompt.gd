class_name BusinessPrompt
extends CanvasLayer
## The dog business prompt (docs/specs/dog-business.md, item 5): near a spot
## with something left to do, which key does what there; while an act
## fills, how far along it is. One line per dog, bottom centre. Text only
## until ART_DIRECTION.md's look for it; reads the sim, never writes it.

const MARGIN := 66  # px, over the controls legend
const OVER_BOSS := 156  # px, over a boss's banner too
const FONT_SIZE := 20
const BACKGROUND := Color(0.08, 0.08, 0.1, 0.72)
const BAR_STEPS := 10
const VERBS: Dictionary[int, String] = {
	DogBusiness.Act.SNIFF: "sniff",
	DogBusiness.Act.MARK: "mark",
	DogBusiness.Act.DIG: "dig",
}
const DOING: Dictionary[int, String] = {
	DogBusiness.Act.SNIFF: "Sniffing",
	DogBusiness.Act.MARK: "Marking",
	DogBusiness.Act.DIG: "Digging at",
}

var _world: SimWorld
## The key labels per dog, by act: [{SNIFF: "E", ...}, ...].
var _keys: Array[Dictionary] = []
var _panel: PanelContainer
var _label: Label
var _shown := ""


## `keys[i]` is dog i's key label by DogBusiness.Act (the app reads them
## from its input map).
func bind(world: SimWorld, keys: Array[Dictionary]) -> void:
	_world = world
	_keys = keys


func _ready() -> void:
	_panel = PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = BACKGROUND
	box.set_content_margin_all(10)
	box.set_corner_radius_all(6)
	_panel.add_theme_stylebox_override("panel", box)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(_label)
	_panel.visible = false
	add_child(_panel)


func _process(_delta: float) -> void:
	if _world == null or _world.business == null:
		return
	var lines: Array[String] = []
	for i in _world.dogs.size():
		var line := describe(_world.business, i, _world.dogs[i].position, _keys[i])
		if line != "":
			lines.append(("P%d: " % (i + 1) if _world.dogs.size() > 1 else "") + line)
	var text := "\n".join(lines)
	if text != _shown:
		_shown = text
		_label.text = text
		_panel.reset_size()
	_panel.visible = text != ""
	if _panel.visible:
		var up := OVER_BOSS if _world.boss != null else MARGIN
		var screen := get_viewport().get_visible_rect().size
		_panel.position = Vector2((screen.x - _panel.size.x) * 0.5, screen.y - _panel.size.y - up)


## Dog i's prompt at `p`: what is filling and how far, else what she could
## do at the nearest spot and with which keys, else "".
static func describe(b: DogBusiness, i: int, p: Vector3, keys: Dictionary) -> String:
	if b.act[i] != DogBusiness.Act.NONE:
		var filled := roundi(b.share(i) * BAR_STEPS)
		var bar := "#".repeat(filled) + ".".repeat(BAR_STEPS - filled)
		return "%s %s  [%s]" % [Words.t(DOING[b.act[i]]), spot_name(b.spots[b.spot[i]]), bar]
	var offer := b.offer(i, p)
	if offer[0] < 0 or offer[1] == 0:
		return ""
	var parts: Array[String] = []
	for act: int in VERBS:
		if offer[1] & act != 0:
			parts.append("%s %s" % [keys.get(act, "?"), Words.t(VERBS[act])])
	var called := spot_name(b.spots[offer[0]])
	return "%s: %s" % [called[0].to_upper() + called.substr(1), ", ".join(parts)]


## "the lamppost", "the cafe table".
static func spot_name(s: Solid) -> String:
	return Words.t("the " + s.kind.id.replace("_", " "))
