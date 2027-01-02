class_name BossBanner
extends CanvasLayer
## A boss's name, how worn out she is and what to do now, bottom center
## (docs/specs/bosses.md). Drawn with HudKit; reads the sim, never writes it.

## The hint's width, so the panel holds still as the words change.
const WIDE := 430
const CHASE_SAYS := 4.0  # s

var _world: SimWorld
var _panel: PanelContainer
var _hint: Label
## A chase needs the bottom of the screen for the street ahead: what it says
## stands this long, and then the panel goes.
var _stands := 0.0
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
			return "Plant. A turn around a post holds twice as well."
		GullSim.State.DOWN:
			return "Down she goes."
		GullSim.State.SPENT:
			return "Now the beak." if g.tied else "Around her leg, twice."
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


## The same, for El Gat.
static func gat_hint(g: GatSim) -> String:
	match g.state:
		GatSim.State.WAKE:
			return "He was a statue. He has got up."
		GatSim.State.SWAT:
			return "That paw is for you. Out from under it."
		GatSim.State.SORE:
			return "Bronze on stone. While he looks at his paw, boop him."
		GatSim.State.BACK, GatSim.State.WARN, GatSim.State.SWEEP:
			return "His back is turned. Mind the tail, or catch it with a tight leash."
		GatSim.State.CROUCH, GatSim.State.LEAP:
			return "He is going to pounce. Leave him a tight leash, or a palm."
		GatSim.State.DOWN:
			return "He meant to do that."
		GatSim.State.HOME:
			return "He has had enough. After him."
		GatSim.State.SULK:
			return "He is sulking. Wind the leash around his tail."
		GatSim.State.ROUND:
			return "Now he wants to know who that was."
		GatSim.State.NOSE:
			return "You. The nose."
		GatSim.State.SETTLED:
			return "Settled. He is a statue again."
	return ""


## The same, for El Drac.
static func drac_hint(g: DracSim) -> String:
	match g.state:
		DracSim.State.WAKE:
			return "He was a fountain. He still is."
		DracSim.State.AIM, DracSim.State.SPRAY:
			return "A mouthful of water, for you. Have a column in the way."
		DracSim.State.WET:
			return "All of it, back in his face. Boop him."
		DracSim.State.CROSS:
			return "He is going to lie down in your human's way."
		DracSim.State.LIE:
			return "He is a statue, he says. Boop him, before your human trips."
		DracSim.State.SCENT:
			return "He has your scent. He goes where you have been."
		DracSim.State.CHASE:
			return "Run around a column. He is longer than he thinks."
		DracSim.State.KNOT:
			return "That is a knot."
		DracSim.State.HOME, DracSim.State.CLIMB:
			return "He has had enough. After him."
		DracSim.State.HUG:
			return "Up his column. Wind the leash around it."
		DracSim.State.SLIP:
			return "Down he comes."
		DracSim.State.NOSE:
			return "There is his nose. Yours."
		DracSim.State.SETTLED:
			return "Settled. He is a fountain again."
	return ""


## The same, for La Neteja, and how fast your human is going.
static func sweeper_hint(g: SweeperSim) -> String:
	match g.state:
		SweeperSim.State.START:
			return "It is six in the morning, and it is not stopping. Run."
		SweeperSim.State.JAM:
			return "Stuck on a scooter. Get a head start."
		SweeperSim.State.SWEEP:
			if g.choke > 0.0:
				return "It has swallowed a trash can."
			if g.part() == 1 and g.fed == 0:  # later they know
				return "The street is wet and they slide. Tow them. Swing them past the trash cans."
		SweeperSim.State.DONE:
			return "Home, and very clean."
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
	row.add_child(HudKit.label("Accent", _title(_world.boss)))
	_pips = HudKit.Pips.new(_world.boss.parts()[1] + 1)
	row.add_child(_pips)
	_hint = HudKit.label("Body")
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.custom_minimum_size = Vector2(WIDE, 0)
	col.add_child(_hint)


static func _title(b: BossSim) -> String:
	if b is SweeperSim:
		return "THE STREET SWEEPER"
	if b is GatSim:
		return "EL GAT"
	if b is DracSim:
		return "EL DRAC"
	return "LA GAVINA" if b is GullSim else "EL GEGANT"


func _process(delta: float) -> void:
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
	elif b is GatSim:
		var cat: GatSim = b
		text = gat_hint(cat)
	elif b is DracSim:
		var drac: DracSim = b
		text = drac_hint(drac)
	elif b is SweeperSim:
		var sweeper: SweeperSim = b
		text = sweeper_hint(sweeper)
	# between attacks the last word stands
	if text != "" and text != _hint.text:
		_hint.text = text
		_stands = CHASE_SAYS
	_stands -= delta
	_panel.visible = _stands > 0.0 or not b is SweeperSim
	_pips.show_left(0 if b.settled() else _pips.count - b.wear)
