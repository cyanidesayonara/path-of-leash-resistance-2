class_name BossAudio
extends Node3D
## A boss heard (docs/specs/bosses.md, What it sounds like): a sound as each
## of its states begins, its steps and wings while it moves, and the tune it
## dances to. Reads the sim, never writes it. BarriAudio updates it, so it
## waits when the walk does.

const DB := -5.0
const TUNE_DB := -8.0
const RANGE := 48.0  # m
const VOICES := 5
const STEP_EVERY := 0.55  # s, El Gegant walking
const RUN_EVERY := 0.17  # s, and charging
const PAD_EVERY := 0.5  # s, El Gat, as his feet go in GatBody
const TAP_EVERY := 0.17  # s, El Drac's feet
const TAP_FAST := 0.085  # s, and after a dog
const FLAP_EVERY := 0.37  # s, La Gavina holding a human up
const CRY_CHANCES := 3  # a cry on every third turn round the sky
const HURRY := 0.35  # how much faster the tune goes at the dance's end

const GULL: Dictionary[GullSim.State, String] = {
	GullSim.State.MARK: "mark",
	GullSim.State.LAND: "thump",
	GullSim.State.DOWN: "squawk",
	GullSim.State.WARN: "inhale",
	GullSim.State.BEAT: "gust",
	GullSim.State.WINDED: "pant",
	GullSim.State.GRAB: "cry",
	GullSim.State.SPENT: "content",
	GullSim.State.SETTLED: "content",
}
const GEGANT: Dictionary[GegantBossSim.State, String] = {
	GegantBossSim.State.AIM: "gralla",
	GegantBossSim.State.DOWN: "crash",
	GegantBossSim.State.WARN: "wind_up",
	GegantBossSim.State.TWIRL: "twirl",
	GegantBossSim.State.DIZZY: "dizzy",
	GegantBossSim.State.ASK: "ask",
	GegantBossSim.State.SPENT: "creak",
	GegantBossSim.State.BOW: "creak",
	GegantBossSim.State.SETTLED: "creak",
}
const GAT: Dictionary[GatSim.State, String] = {
	GatSim.State.WAKE: "yowl",
	GatSim.State.SWAT: "growl",
	GatSim.State.SORE: "clang",
	GatSim.State.WARN: "lash",
	GatSim.State.SWEEP: "sweep",
	GatSim.State.CROUCH: "chatter",
	GatSim.State.DOWN: "bong",
	GatSim.State.HOME: "grumble",
	GatSim.State.SULK: "grumble",
	GatSim.State.NOSE: "mrrp",
	GatSim.State.SETTLED: "purr",
}
const DRAC: Dictionary[DracSim.State, String] = {
	DracSim.State.WAKE: "clatter",
	DracSim.State.AIM: "gurgle",
	DracSim.State.SPRAY: "spout",
	DracSim.State.WET: "splutter",
	DracSim.State.LIE: "whistle",
	DracSim.State.SCENT: "snuffle",
	DracSim.State.CHASE: "rasp",
	DracSim.State.KNOT: "twang",
	DracSim.State.DOWN: "plates",
	DracSim.State.HUG: "hum",
	DracSim.State.SLIP: "slide",
	DracSim.State.NOSE: "bloop",
	DracSim.State.SETTLED: "trickle",
}

## Every sound begun, in order, for the checks.
var played: Array[String] = []
var _world: SimWorld
var _streams: Dictionary[String, AudioStreamWAV] = {}
var _voices: Array[AudioStreamPlayer3D] = []
var _next := 0
var _tune: AudioStreamPlayer3D
var _was := -1
var _hits := 0
var _rounds := 0
var _beat := 0.0
var _dancing := false


## Every sound a boss makes, by name.
static func makers() -> Dictionary[String, Callable]:
	return {
		"mark": BossSynth.mark,
		"thump": BossSynth.thump,
		"squawk": BossSynth.squawk,
		"inhale": BossSynth.inhale,
		"gust": BossSynth.gust,
		"pant": BossSynth.pant,
		"cry": BossSynth.cry,
		"content": BossSynth.content,
		"flap": BossSynth.flap,
		"splash": BossSynth.splash,
		"gralla": BossSynth.gralla,
		"crash": BossSynth.crash,
		"wind_up": BossSynth.wind_up,
		"twirl": BossSynth.twirl,
		"dizzy": BossSynth.dizzy,
		"ask": BossSynth.ask,
		"creak": BossSynth.creak,
		"step": BossSynth.step,
		"tune": BossSynth.tune,
		"yowl": GatSynth.yowl,
		"growl": GatSynth.growl,
		"clang": GatSynth.clang,
		"lash": GatSynth.lash,
		"sweep": GatSynth.sweep,
		"chatter": GatSynth.chatter,
		"bong": GatSynth.bong,
		"land": GatSynth.land,
		"pad": GatSynth.pad,
		"grumble": GatSynth.grumble,
		"mrrp": GatSynth.mrrp,
		"purr": GatSynth.purr,
		"clatter": DracSynth.clatter,
		"gurgle": DracSynth.gurgle,
		"spout": DracSynth.spout,
		"splutter": DracSynth.splutter,
		"whistle": DracSynth.whistle,
		"snuffle": DracSynth.snuffle,
		"rasp": DracSynth.rasp,
		"twang": DracSynth.twang,
		"plates": DracSynth.plates,
		"tap": DracSynth.tap,
		"hum": DracSynth.hum,
		"slide": DracSynth.slide,
		"bloop": DracSynth.bloop,
		"trickle": DracSynth.trickle,
		"crack": SoundSynth.phone_crack,
	}


func bind(world: SimWorld) -> void:
	_world = world
	var wanted: Array[String] = ["crack"]
	if world.boss is GullSim:
		wanted.append_array(["flap", "splash"])
		wanted.append_array(GULL.values())
	elif world.boss is GegantBossSim:
		wanted.append_array(["step", "tune"])
		wanted.append_array(GEGANT.values())
	elif world.boss is GatSim:
		wanted.append_array(["land", "pad"])
		wanted.append_array(GAT.values())
	elif world.boss is DracSim:
		wanted.append("tap")
		wanted.append_array(DRAC.values())
	var make := makers()
	for key in wanted:
		if not _streams.has(key):
			_streams[key] = make[key].call()
	for _i in VOICES:
		_voices.append(_player(DB))
	_tune = _player(TUNE_DB)
	_hits = _all_hits()


func update(dt: float) -> void:
	var b := _world.boss
	if b == null:
		return
	if b is GullSim:
		var gull: GullSim = b
		_gull(gull, dt)
	elif b is GegantBossSim:
		var giant: GegantBossSim = b
		_gegant(giant, dt)
	elif b is GatSim:
		var cat: GatSim = b
		_gat(cat, dt)
	elif b is DracSim:
		var drac: DracSim = b
		_drac(drac, dt)
	var hits := _all_hits()
	if hits > _hits:
		_say("crack", _world.humans[b.prey].position)
	_hits = hits


func _gull(g: GullSim, dt: float) -> void:
	if g.state != _was:
		if g.state == GullSim.State.CIRCLE:
			_rounds += 1
			if _rounds % CRY_CHANCES == 1:
				_say("cry", g.pos)
		elif GULL.has(g.state):
			_say(GULL[g.state], g.ring if g.state == GullSim.State.MARK else g.pos)
		_beat = 0.0
		_was = g.state
	if _all_hits() > _hits and g.splashed():
		_say("splash", _world.humans[g.prey].position)
	if g.state == GullSim.State.LIFT and _due(dt, FLAP_EVERY):
		_say("flap", g.pos, 1.0 + g.tired * 0.12)


func _gegant(g: GegantBossSim, dt: float) -> void:
	if g.state != _was:
		if GEGANT.has(g.state):
			_say(GEGANT[g.state], g.pos)
		_beat = 0.0
		_was = g.state
	if g.state == GegantBossSim.State.CHARGE and _due(dt, RUN_EVERY):
		_say("step", g.pos, 1.15)
	elif g.state == GegantBossSim.State.STALK and _due(dt, STEP_EVERY):
		_say("step", g.pos)
	var dances := g.state == GegantBossSim.State.DANCE
	if dances and not _dancing:
		played.append("tune")
		_tune.stream = _streams["tune"]
		_start(_tune)
	elif _dancing and not dances:
		_tune.stop()
	_dancing = dances
	if dances:
		_tune.position = g.pos + Vector3.UP * 2.0
		_tune.pitch_scale = 1.0 + HURRY * clampf(g.lead / GegantBossSim.LEAD, 0.0, 1.0)


func _gat(g: GatSim, dt: float) -> void:
	if g.state != _was:
		if GAT.has(g.state):
			_say(GAT[g.state], g.mark if g.state == GatSim.State.SORE else g.pos)
		elif _was == GatSim.State.LEAP:
			_say("land", g.pos)
		_beat = 0.0
		_was = g.state
	if g.state in [GatSim.State.PROWL, GatSim.State.BACK, GatSim.State.HOME]:
		if _due(dt, PAD_EVERY):
			_say("pad", g.pos)


func _drac(g: DracSim, dt: float) -> void:
	if g.state != _was:
		if DRAC.has(g.state):
			_say(DRAC[g.state], g.pos)
		_beat = 0.0
		_was = g.state
	var fast := g.state in [DracSim.State.CHASE, DracSim.State.CROSS, DracSim.State.HOME]
	if fast or g.state in [DracSim.State.PROWL, DracSim.State.CLIMB]:
		if _due(dt, TAP_FAST if fast else TAP_EVERY):
			_say("tap", g.pos)


## Whether something that happens every `every` seconds happens now.
func _due(dt: float, every: float) -> bool:
	_beat -= dt
	if _beat > 0.0:
		return false
	_beat += every
	return true


func _all_hits() -> int:
	var n := 0
	for h in _world.boss.hits:
		n += h
	return n


func _say(key: String, at: Vector3, pitch := 1.0) -> void:
	played.append(key)
	var p := _voices[_next % _voices.size()]
	_next += 1
	p.position = at + Vector3.UP
	p.stream = _streams[key]
	p.pitch_scale = pitch
	_start(p)


## Out of the tree, in a check, nothing plays and `played` still tells.
static func _start(p: AudioStreamPlayer3D) -> void:
	if p.is_inside_tree():
		p.play()


func _player(db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.volume_db = db
	p.bus = AudioBuses.EFFECTS
	p.max_distance = RANGE
	add_child(p)
	return p
