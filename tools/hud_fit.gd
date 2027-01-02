extends SceneTree
## Does all the play HUD can say fit its spot (HudSpots) in every language?
## Sizes are only true in a running tree, so this is a script of its own and
## not a unit test. Prints each thing that does not fit, then "hud fit: N
## read, M too big"; tests/tools/test_words.py runs it.
## Usage: godot --headless --path . -s tools/hud_fit.gd

const PLAZA := "res://data/layouts/placa_del_sol.json"
const BOSSES: Array[String] = [
	"bosses/la_gavina", "bosses/el_gegant", "bosses/el_gat", "bosses/el_drac", "chases/la_neteja"
]
## No walk scores this much, nor has a longer key.
const MOST := 88888
const LONG_KEY := "Num 7"

var _read := 0
var _too_big := 0


func _initialize() -> void:
	UiTheme.install()
	await process_frame
	var plaza := LayoutFiles.load_layout(PLAZA, DataReader.new())
	for lang: String in ["en", "ca", "es"]:
		Words.use(lang)
		_combos(SimWorld.new(1, 1, plaza).combos[0], lang)
		_prompts(SimWorld.new(1, 1, plaza).business, lang)
		for id in BOSSES:
			_boss(id, lang)
	print("hud fit: %d read, %d too big" % [_read, _too_big])
	quit(1 if _too_big > 0 or _read == 0 else 0)


func _combos(c: ComboSim, lang: String) -> void:
	var line := ComboHud.Line.new(c, true)
	root.add_child(line)
	c.score = MOST
	for last: ComboSim.Trick in ComboSim.Trick.values():
		for other: ComboSim.Trick in ComboSim.Trick.values():
			for k: ComboSim.Trick in ComboSim.Trick.values():
				c.add(k)
			for _more in 11:
				c.add(other)
				c.add(last)
			line.read(c, 0.0)
			_fits(line, HudSpots.COMBOS_OF_TWO, 2, "%s: %s" % [lang, line.names.text])
			c.lose()
	c.last_lost = MOST
	line.read(c, 0.0)
	_fits(line, HudSpots.COMBOS_OF_TWO, 2, "%s: %s" % [lang, line.flash.text])
	line.free()


func _prompts(b: DogBusiness, lang: String) -> void:
	var keys := {}
	for act: int in BusinessPrompt.VERBS:
		keys[act] = LONG_KEY
	var panel := HudKit.panel()
	var line := BusinessPrompt.Line.new(0, keys, true)
	panel.add_child(line)
	root.add_child(panel)
	for i in b.spots.size():
		b.act[0] = DogBusiness.Act.DIG
		b.spot[0] = i
		line.read(b, Vector3.ZERO)
		_fits(panel, HudSpots.PROMPT, 1, "%s: %s" % [lang, line.words.text])
		b.act[0] = DogBusiness.Act.NONE
		line.read(b, b.spots[i].center)
		for act in line.acts:
			line.acts[act].visible = true
		_fits(panel, HudSpots.PROMPT, 1, "%s: %s" % [lang, line.words.text])
	panel.free()


func _boss(id: String, lang: String) -> void:
	var read := MissionFiles.load_mission("res://data/%s.json" % id, DataReader.new())
	var mission: Mission = read[0]
	var layout: Layout = read[1]
	var w := SimWorld.new(1, 1, layout)
	w.start_mission(mission, 1)
	var banner := BossBanner.of(w)
	root.add_child(banner)
	var states := GullSim.State.size() if w.boss is GullSim else GegantBossSim.State.size()
	if w.boss is GatSim:
		states = GatSim.State.size()
	if w.boss is DracSim:
		states = DracSim.State.size()
	if w.boss is SweeperSim:
		states = SweeperSim.State.size()
	for state in states:
		w.boss.set("state", state)
		banner._process(0.0)
		_fits(banner._panel, HudSpots.BOSS, 1, "%s: %s" % [lang, Words.t(banner._hint.text)])
	banner.free()


## `panel`, `most` of them one over the other, in `spot`.
func _fits(panel: Control, spot: Dictionary, most: int, what: String) -> void:
	_read += 1
	var room: Vector2 = spot["room"]
	var took := panel.get_combined_minimum_size()
	if took.x > room.x or took.y * most > room.y:
		_too_big += 1
		print("  %s takes %s, of %s for %d" % [what, took, room, most])
