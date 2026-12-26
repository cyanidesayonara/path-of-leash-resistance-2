class_name BusinessPrompt
extends CanvasLayer
## The dog business prompt (docs/specs/dog-business.md, item 5): near a spot
## with something left to do, which key does what there; while an act
## fills, how far along it is. One line per dog, bottom center. Drawn with
## HudKit; reads the sim, never writes it.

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
var _box: VBoxContainer
var _lines: Array[Line] = []
var _over_boss := false


## `keys[i]` is dog i's key label by DogBusiness.Act (the app reads them
## from its input map).
func bind(world: SimWorld, keys: Array[Dictionary]) -> void:
	_world = world
	_keys = keys
	for line in _lines:
		line.free()
	_lines.clear()
	for i in world.dogs.size():
		var line := Line.new(i, keys[i], world.dogs.size() > 1)
		_box.add_child(line)
		_lines.append(line)
	_pin()


## Over the banner if there is a boss: she comes with the mission, after this
## is bound.
func _pin() -> void:
	_over_boss = _world.boss != null
	HudSpots.pin(_panel, HudSpots.PROMPT_OVER_BOSS if _over_boss else HudSpots.PROMPT)


func _ready() -> void:
	_panel = HudKit.panel()
	_panel.visible = false
	add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 6)
	_panel.add_child(_box)


func _process(_delta: float) -> void:
	if _world == null or _world.business == null:
		return
	if _over_boss != (_world.boss != null):
		_pin()
	var any := false
	for i in _lines.size():
		_lines[i].read(_world.business, _world.dogs[i].position)
		any = any or _lines[i].visible
	_panel.visible = any


## What dog i is doing, or could do at `p`: the line's words, the acts on
## offer (DogBusiness.Act bits) and how full the act is, under 0 if she is
## not at one. Empty words: nothing to say.
static func offer(b: DogBusiness, i: int, p: Vector3) -> Dictionary:
	if b.act[i] != DogBusiness.Act.NONE:
		var doing := "%s %s" % [Words.t(DOING[b.act[i]]), spot_name(b.spots[b.spot[i]])]
		return {"words": doing, "acts": 0, "share": b.share(i)}
	var near := b.offer(i, p)
	if near[0] < 0 or near[1] == 0:
		return {"words": "", "acts": 0, "share": -1.0}
	var called := spot_name(b.spots[near[0]])
	called = called[0].to_upper() + called.substr(1)
	return {"words": called, "acts": near[1], "share": -1.0}


## "the lamppost", "the cafe table".
static func spot_name(s: Solid) -> String:
	return Words.t("the " + s.kind.id.replace("_", " "))


## One dog's line.
class Line:
	extends HBoxContainer

	var words: Label
	var meter: HudKit.Meter
	## Each act's key cap and verb, shown while it is on offer.
	var acts: Dictionary[int, HBoxContainer] = {}
	var _dog := 0

	func _init(dog: int, keys: Dictionary, tagged: bool) -> void:
		_dog = dog
		alignment = BoxContainer.ALIGNMENT_CENTER
		add_theme_constant_override("separation", 16)
		if tagged:
			add_child(HudKit.tag(dog))
		words = HudKit.label("Subhead")
		add_child(words)
		meter = HudKit.Meter.new()
		add_child(meter)
		for act: int in VERBS:
			var pair := HudKit.row(7)
			var key: String = keys.get(act, "?")
			pair.add_child(HudKit.KeyCap.new(key))
			pair.add_child(HudKit.label("Body", VERBS[act]))
			add_child(pair)
			acts[act] = pair

	func read(b: DogBusiness, p: Vector3) -> void:
		var now := BusinessPrompt.offer(b, _dog, p)
		words.text = now["words"]
		visible = words.text != ""
		var on_offer: int = now["acts"]
		for act in acts:
			acts[act].visible = on_offer & act != 0
		var share: float = now["share"]
		meter.visible = share >= 0.0
		meter.show_share(share)
