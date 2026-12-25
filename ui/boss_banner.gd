class_name BossBanner
extends CanvasLayer
## A boss's name, how worn out she is and what to do now, bottom center
## (docs/specs/bosses.md). Drawn with HudKit; reads the sim, never writes it.

## The hint's width, so the panel holds still as the words change.
const WIDE := 430

var _world: SimWorld
var _panel: PanelContainer
var _hint: Label
var _pips: HudKit.Pips


static func of(world: SimWorld) -> BossBanner:
	var b := BossBanner.new()
	b._world = world
	return b


## What to do, for what La Gavina is doing.
static func gull_hint(g: GullSim) -> String:
	match g.state:
		GullSim.State.WAKE:
			return "That gull is not to scale."
		GullSim.State.MARK, GullSim.State.DIVE:
			return "Out of the ring. Pull the leash tight across it."
		GullSim.State.WARN, GullSim.State.BEAT:
			return "Wind. Plant."
		GullSim.State.WINDED:
			return "She is out of breath. Boop her."
		GullSim.State.GRAB:
			return "She wants your human. Get ready to plant."
		GullSim.State.LIFT:
			return "Plant. A turn round a post holds twice as well."
		GullSim.State.DOWN:
			return "Down she goes."
		GullSim.State.SPENT:
			return "Now the beak." if g.tied else "Round her leg, twice."
		GullSim.State.SETTLED:
			return "Settled. She has given back a sandwich."
	return ""


## The same, for El Gegant.
static func gegant_hint(g: GegantBossSim) -> String:
	match g.state:
		GegantBossSim.State.WAKE:
			return "He was in a parade. He has left it."
		GegantBossSim.State.AIM, GegantBossSim.State.CHARGE:
			return "Off his line. Leave the leash across it, or a lamppost."
		GegantBossSim.State.WARN, GegantBossSim.State.TWIRL:
			return "He is going to twirl. Get your human away."
		GegantBossSim.State.DIZZY:
			return "Dizzy. Boop him."
		GegantBossSim.State.ASK:
			return "He is asking your human to dance."
		GegantBossSim.State.DANCE:
			return "Run round with them, and faster."
		GegantBossSim.State.DOWN:
			return "Timber."
		GegantBossSim.State.SPENT:
			return "Wind him up. Round he goes."
		GegantBossSim.State.BOW:
			return "He bows. The nose."
		GegantBossSim.State.SETTLED:
			return "Settled. The parade can have him back."
	return ""


func _ready() -> void:
	layer = 9
	_panel = HudKit.panel()
	HudSpots.pin(_panel, HudSpots.BOSS)
	add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	_panel.add_child(col)
	var row := HudKit.row(14)
	col.add_child(row)
	row.add_child(HudKit.label("Accent", "LA GAVINA" if _world.boss is GullSim else "EL GEGANT"))
	_pips = HudKit.Pips.new(_world.boss.parts()[1] + 1)
	row.add_child(_pips)
	_hint = HudKit.label("Body")
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.custom_minimum_size = Vector2(WIDE, 0)
	col.add_child(_hint)


func _process(_delta: float) -> void:
	var b := _world.boss if _world != null else null
	_panel.visible = b != null
	if b == null:
		return
	var text := ""
	if b is GullSim:
		var gull: GullSim = b
		text = gull_hint(gull)
	elif b is GegantBossSim:
		var giant: GegantBossSim = b
		text = gegant_hint(giant)
	# between attacks the last word stands
	if text != "":
		_hint.text = text
	_pips.show_left(0 if b.settled() else _pips.count - b.wear)
