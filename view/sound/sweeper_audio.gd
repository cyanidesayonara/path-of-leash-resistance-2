class_name SweeperAudio
extends BossAudio
## La Neteja heard (docs/specs/chases.md): the engine and the brushes from
## wherever it is, faster as it goes faster; a grind when it sticks, and what
## becomes of the bins, the sacks and whoever it catches.

const ENGINE_DB := -7.0
const REV := 0.35  # how much higher it sings flat out

var _sim: SweeperSim
var _engine: AudioStreamPlayer3D
var _fates := PackedByteArray()
var _swept := 0
var _choked := false


func bind(world: SimWorld) -> void:
	_world = world
	_sim = world.boss as SweeperSim
	_streams["grind"] = SweeperSynth.grind()
	_streams["clatter"] = SweeperSynth.clatter()
	_streams["burst"] = SweeperSynth.burst()
	_streams["scrub"] = SweeperSynth.scrub()
	_streams["crack"] = SoundSynth.phone_crack()
	for _i in VOICES:
		_voices.append(_player(DB))
	_engine = _player(ENGINE_DB)
	_engine.stream = SweeperSynth.drone()
	_fates = _sim.fates.duplicate()
	_hits = _all_hits()
	_was = _sim.state


func update(_dt: float) -> void:
	if not _engine.playing:
		_start(_engine)
	_engine.position = _sim.pos + Vector3.UP
	var going := _sim.speed / SweeperSim.SPEEDS[-1]
	_engine.pitch_scale = 0.75 + REV * going + 0.25 * _sim.warning()
	if _sim.state != _was:
		_was = _sim.state
		if _sim.state == SweeperSim.State.JAM:
			_say("grind", _sim.pos)
	if (_sim.choke > 0.0) != _choked:
		_choked = _sim.choke > 0.0
		if _choked:
			_say("grind", _sim.pos, 1.3)
	for j in _fates.size():
		if _sim.fates[j] == _fates[j]:
			continue
		_fates[j] = _sim.fates[j]
		var bin := _sim.kinds[j] == SweeperSim.Junk.BIN
		_say("clatter" if bin else "burst", _sim.junk[j], 0.92 + 0.05 * (j % 4))
	if _sim.sweeps > _swept:
		_swept = _sim.sweeps
		_say("scrub", _sim.pos)
	var hits := _all_hits()
	if hits > _hits:
		_say("crack", _world.humans[_sim.prey].position)
	_hits = hits
