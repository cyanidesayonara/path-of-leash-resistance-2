class_name BarriAudio
extends Node3D
## Spatial gameplay SFX and adaptive Mediterranean music (backlog 39).
## Pure view-layer observer: reads SimWorld counters/states and plays 3D sounds
## plus a two-layer adaptive music bed (calm guitar + tension rumba layer).

const SFX_DB := -7.0
const SFX_RANGE := 36.0  # m
const MUSIC_CALM_DB := -17.0
const MUSIC_TENSION_DB := -14.0
const MUTE_DB := -80.0
const EXCITE_RATE := 2.4  # 1/s blend speed

## Whether the game was muted when the music began; a saved mute must hold
## from the first frame of a level.
var music_started_muted := false
var _world: SimWorld
var _excitement := 0.0
var _streams: Dictionary[String, AudioStreamWAV] = {}
var _pool: Array[AudioStreamPlayer3D] = []
var _pool_next := 0
var _calm_player: AudioStreamPlayer
var _tension_player: AudioStreamPlayer
var _bumps_was: PackedInt32Array = []
var _falls_was: PackedInt32Array = []
var _tele_was: PackedByteArray = []
var _scolds_was: PackedInt32Array = []
var _goods_was: PackedInt32Array = []
var _heroes_was: PackedInt32Array = []
var _juggles_was: PackedInt32Array = []
var _acts_was := 0
var _woofs_was := 0
var _boops_was := 0
var _near_was := 0
var _goals_was := 0
var _rosettes_was := 0
var _gegant_warn_was := false
var _boss: BossAudio
var _band: FestaAudio
var _hush := 0.0


func bind(world: SimWorld, play_music := true) -> void:
	_world = world
	_streams = {
		"bonk": SoundSynth.bonk(),
		"crack": SoundSynth.phone_crack(),
		"telegraph": SoundSynth.telegraph(),
		"business": SoundSynth.business_done(),
		"boule": SoundSynth.boule_clink(),
		"near_miss": SoundSynth.near_miss(),
		"goal": SoundSynth.goal_chime(),
		"bark": SoundSynth.bark(),
	}
	for _i in 6:
		var p := AudioStreamPlayer3D.new()
		p.volume_db = SFX_DB
		p.bus = AudioBuses.EFFECTS
		p.max_distance = SFX_RANGE
		add_child(p)
		_pool.append(p)
	var n := world.autopilots.size()
	_bumps_was.resize(n)
	_falls_was.resize(n)
	_tele_was.resize(n)
	_scolds_was.resize(n)
	_goods_was.resize(n)
	_heroes_was.resize(n)
	_juggles_was.resize(n)
	for i in n:
		var ap := world.autopilots[i]
		_bumps_was[i] = ap.bumps
		_falls_was[i] = ap.falls
		_tele_was[i] = 1 if ap.is_telegraphing() else 0
		_scolds_was[i] = ap.mood.scolds
		_goods_was[i] = ap.mood.good_dogs
		_heroes_was[i] = ap.mood.hero_saves
		_juggles_was[i] = ap.mood.juggles
	_acts_was = _business_total()
	_woofs_was = _woofs()
	_boops_was = world.petanca.boops if world.petanca != null else 0
	_near_was = world.hazards.near_misses if world.hazards != null else 0
	_goals_was = world.mission.done.count(1) if world.mission != null else 0
	_rosettes_was = world.gegant.rosettes if world.gegant != null else 0
	_gegant_warn_was = world.gegant != null and world.gegant.state == GegantSim.State.WARN
	if world.boss != null:
		_boss = SweeperAudio.new() if world.boss is SweeperSim else BossAudio.new()
		add_child(_boss)
		_boss.bind(world)
	if play_music:
		_band = FestaAudio.open(world)
		if _band != null:
			add_child(_band)
		music_started_muted = AudioMute.is_muted()
		_calm_player = AudioStreamPlayer.new()
		_calm_player.stream = SoundSynth.music_calm()
		_calm_player.volume_db = MUSIC_CALM_DB
		_calm_player.bus = AudioBuses.MUSIC
		add_child(_calm_player)
		_calm_player.play()


func update(dt: float) -> void:
	if _world == null:
		return
	if _band != null and _world.gegant != null and not _world.dogs.is_empty():
		_hush = _band.follow(_world.gegant, _world.dogs[0].position, dt)
	for i in _world.autopilots.size():
		var ap := _world.autopilots[i]
		var pos := _world.humans[i].position + Vector3.UP * 1.4
		if ap.bumps > _bumps_was[i]:
			_play("bonk", pos)
			_bumps_was[i] = ap.bumps
		if ap.falls > _falls_was[i]:
			_play("crack", pos)
			_falls_was[i] = ap.falls
		var tele := 1 if ap.is_telegraphing() else 0
		if tele == 1 and _tele_was[i] == 0:
			_play("telegraph", pos)
		_tele_was[i] = tele
		if ap.mood.scolds > _scolds_was[i]:
			_play("telegraph", pos)
			_scolds_was[i] = ap.mood.scolds
		if ap.mood.good_dogs > _goods_was[i]:
			_play("goal", pos)
			_goods_was[i] = ap.mood.good_dogs
		if ap.mood.hero_saves > _heroes_was[i]:
			_play("goal", pos)
			_heroes_was[i] = ap.mood.hero_saves
		if ap.mood.juggles > _juggles_was[i]:
			_play("near_miss", pos)
			_juggles_was[i] = ap.mood.juggles
	var acts := _business_total()
	if acts > _acts_was and not _world.dogs.is_empty():
		_play("business", _world.dogs[0].position)
		_acts_was = acts
	if _woofs() != _woofs_was:
		_woofs_was = _woofs()
		_play("bark", _barker())
	if _world.petanca != null and _world.petanca.boops > _boops_was:
		_play("boule", _world.petanca.boule)
		_boops_was = _world.petanca.boops
	if (
		_world.hazards != null
		and _world.hazards.near_misses > _near_was
		and not _world.dogs.is_empty()
	):
		_play("near_miss", _world.dogs[0].position)
		_near_was = _world.hazards.near_misses
	if (
		_world.mission != null
		and _world.mission.done.count(1) > _goals_was
		and not _world.dogs.is_empty()
	):
		_play("goal", _world.dogs[0].position)
		_goals_was = _world.mission.done.count(1)
	if _world.gegant != null:
		var g_warn := _world.gegant.state == GegantSim.State.WARN
		if g_warn and not _gegant_warn_was:
			_play("telegraph", _world.gegant.pos + Vector3.UP * 2.0)
		_gegant_warn_was = g_warn
		if _world.gegant.rosettes > _rosettes_was:
			_play("goal", _world.gegant.pos)
			_rosettes_was = _world.gegant.rosettes
	if _boss != null:
		_boss.update(dt)
	var target := excitement_of(_world)
	_excitement = move_toward(_excitement, target, dt * EXCITE_RATE)
	_apply_music_volumes()


## Pure excitement level [0..1] driving the adaptive music layer.
static func excitement_of(world: SimWorld) -> float:
	var e := 0.0
	for t in world.tugs:
		e = maxf(e, clampf(t.tension / maxf(TugSim.PATIENCE_HARD, 1.0), 0.0, 1.0))
	for w in world.whirls:
		if w.is_active():
			e = 1.0
	if world.gegant != null and world.gegant.state != GegantSim.State.WALK:
		e = maxf(e, 0.85)
	var b := world.boss
	if b != null and not b.settled():
		e = maxf(e, 0.3 if b.filmed() else 0.65)
		if b.warning() > 0.0 or b.holds(b.prey):
			e = 1.0
	return clampf(e, 0.0, 1.0)


func _business_total() -> int:
	if _world == null or _world.business == null:
		return 0
	return _world.business.sniffs + _world.business.marks + _world.business.digs


func _woofs() -> int:
	var n := 0
	for d in _world.dogs:
		n += d.woofs
	return n


## Where whoever has just barked is.
func _barker() -> Vector3:
	var at := _world.dogs[0]
	for d in _world.dogs:
		if d.breath > at.breath:
			at = d
	return at.position


func _play(key: String, at: Vector3) -> void:
	if _pool.is_empty() or not _streams.has(key):
		return
	var p := _pool[_pool_next % _pool.size()]
	_pool_next += 1
	p.position = at
	p.stream = _streams[key]
	p.play()


func _apply_music_volumes() -> void:
	if _calm_player == null:
		return
	var loud := maxf(1.0 - _hush, 0.0001)
	_calm_player.volume_db = MUSIC_CALM_DB + linear_to_db(loud)
	var up := _excitement * loud
	if _tension_player == null:
		if up < 0.02:
			return
		_tension_player = AudioStreamPlayer.new()
		_tension_player.stream = SoundSynth.music_tension()
		_tension_player.volume_db = MUTE_DB
		_tension_player.bus = AudioBuses.MUSIC
		add_child(_tension_player)
		_tension_player.play(_calm_player.get_playback_position())
	_tension_player.volume_db = MUTE_DB if up < 0.02 else lerpf(-34.0, MUSIC_TENSION_DB, up)
