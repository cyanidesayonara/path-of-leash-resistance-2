class_name FilmSounds
extends Node
## A film's cues, heard (docs/specs/cutscenes.md): each is made the first
## time it is wanted and plays on the film's own bus.

const DB := -6.0
const PAW_TIME := 0.36  # s
const RUSTLE_TIME := 0.3  # s
const TAP_TIME := 0.12  # s
const SIGH_TIME := 0.8  # s
const MUG_TIME := 0.8  # s
const SNORE_TIME := 2.6  # s
const BEEP_TIME := 0.34  # s
const DOOR_TIME := 0.5  # s
const SNIFF_TIME := 0.5  # s
const SWOOP_TIME := 0.7  # s

const BED_DB := -19.0  # a place under a film, not a cue
const SURF_TIME := 5.0  # s, one wave
const DRUM_TIME := 2.4  # s, two bars of a street away
const BEDS: Array[String] = ["surf", "drums"]

var _made: Dictionary[String, AudioStreamWAV] = {}


## Every cue a film may name.
static func makers() -> Dictionary[String, Callable]:
	var out: Dictionary[String, Callable] = {
		"bark": SoundSynth.bark,
		"taut": SoundSynth.taut,
		"chime": SoundSynth.goal_chime,
		"hook": func() -> AudioStreamWAV: return _clicks(TAP_TIME, 2100.0, 1, 41),
		"tap": func() -> AudioStreamWAV: return _clicks(TAP_TIME, 900.0, 1, 42),
		"paws": func() -> AudioStreamWAV: return _clicks(PAW_TIME, 420.0, 4, 43),
		"loop": func() -> AudioStreamWAV: return _breath(RUSTLE_TIME, 1, 44),
		"sigh": func() -> AudioStreamWAV: return _breath(SIGH_TIME, 1, 45),
		"sniff": func() -> AudioStreamWAV: return _breath(SNIFF_TIME, 3, 46),
		"swoop": func() -> AudioStreamWAV: return _breath(SWOOP_TIME, 1, 47),
		"mug": mug,
		"snore": func() -> AudioStreamWAV: return _breath(SNORE_TIME, 2, 49),
		"beep": beep,
		"door": door,
		"surf": surf,
		"drums": drums,
	}
	var boss := BossAudio.makers()
	for key in boss:
		out[key] = boss[key]
	return out


func play(cue: String) -> void:
	if not is_inside_tree():
		return
	if not _made.has(cue):
		var make := makers()
		if not make.has(cue):
			return
		_made[cue] = make[cue].call()
	var p := AudioStreamPlayer.new()
	p.stream = _made[cue]
	p.volume_db = BED_DB if BEDS.has(cue) else DB
	p.bus = AudioBuses.FILM
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


## The validator's two notes: go through.
static func beep() -> AudioStreamWAV:
	var out := BossSynth._empty(BEEP_TIME)
	for i in out.size():
		var t := float(i) / SoundSynth.RATE
		var lt := t if t < 0.13 else t - 0.13
		var f := 1318.5 if t < 0.13 else 1760.0
		out[i] = sin(TAU * f * t) * minf(1.0, lt * 300.0) * exp(-lt * 9.0)
	return SoundSynth._wav(out)


## The sea, in and out, looped.
static func surf() -> AudioStreamWAV:
	return _loop(
		BossSynth._air(
			SURF_TIME, 48, func(u: float) -> float: return 0.12 + 0.88 * pow(sin(PI * u), 3.0)
		)
	)


## The Festa's drums, round a corner or two, looped.
static func drums() -> AudioStreamWAV:
	var out := BossSynth._empty(DRUM_TIME)
	var eighth := DRUM_TIME / 16.0
	var phase := 0.0
	for i in out.size():
		var t := float(i) / SoundSynth.RATE
		var k := mini(15, floori(t / eighth))
		var lt := t - k * eighth
		var hit := 1.0 if k in [0, 3, 6, 8, 11, 14] else (0.3 if k % 2 == 0 else 0.0)
		phase = lt * TAU * (105.0 if k in [0, 8] else 150.0)
		out[i] = sin(phase) * exp(-lt * 22.0) * hit * minf(1.0, lt * 400.0)
	return _loop(SoundSynth._wav(SoundSynth._lowpass(out, 0.08)))


static func _loop(w: AudioStreamWAV) -> AudioStreamWAV:
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = floori(w.data.size() / 2.0)
	return w


## A latch, then the door meets the wall.
static func door() -> AudioStreamWAV:
	var out := BossSynth._empty(DOOR_TIME)
	for i in out.size():
		var t := float(i) / SoundSynth.RATE
		out[i] = sin(TAU * 1300.0 * t) * exp(-t * 90.0) * 0.5
		if t > 0.2:
			var lt := t - 0.2
			out[i] += sin(TAU * 105.0 * lt) * exp(-lt * 16.0)
	return SoundSynth._wav(out)


## A mug that was somebody's favorite meets the tiles.
static func mug() -> AudioStreamWAV:
	var out := BossSynth._empty(MUG_TIME)
	var rng := BossSynth._rng(50)
	for i in out.size():
		var t := float(i) / SoundSynth.RATE
		var hit := rng.randf_range(-1.0, 1.0) * exp(-t * 60.0)
		for k in 6:  # the pieces, each with a note of its own
			var lt := t - k * k * 0.017
			if lt > 0.0:
				hit += sin(TAU * (2300.0 + 570.0 * ((k * 5) % 6)) * lt) * exp(-lt * 34.0) * 0.3
		out[i] = hit * 0.7
	return SoundSynth._wav(out)


## `count` small knocks at `pitch`.
static func _clicks(time: float, pitch: float, count: int, salt: int) -> AudioStreamWAV:
	var out := BossSynth._empty(time)
	var rng := BossSynth._rng(salt)
	for i in out.size():
		var lt := fmod(float(i) / SoundSynth.RATE, time / count)
		var grit := rng.randf_range(-0.4, 0.4) * exp(-lt * 200.0)
		out[i] = sin(TAU * pitch * lt) * exp(-lt * 70.0) + grit
	return SoundSynth._wav(out)


static func _breath(time: float, count: int, salt: int) -> AudioStreamWAV:
	return BossSynth._air(
		time, salt, func(u: float) -> float: return pow(absf(sin(PI * u * count)), 1.5)
	)
