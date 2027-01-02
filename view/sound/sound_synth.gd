class_name SoundSynth
extends RefCounted
## Procedural audio synthesis (docs/specs/pigeons.md, backlog 39): mono 16-bit
## PCM SFX and seamless looping adaptive Mediterranean music stems, each made
## from a fixed seed so it sounds the same every session.

const ORGAN_BEAT := 0.32  # s
## The waltz, a note a beat, and each bar's root (MIDI numbers).
const ORGAN_TUNE: Array[int] = [
	67, 72, 76, 79, 76, 72, 69, 74, 77, 74, 71, 67, 72, 76, 79, 84, 81, 77, 76, 74, 71, 72, 67, 64
]
const ORGAN_BASS: Array[int] = [48, 48, 50, 43, 48, 53, 43, 48]
const RATE := 22050  # Hz
const PEAK := 0.8  # of full scale, so nothing clips
const FLUTTER_TIME := 0.9  # s
const FLUTTER_RATE := 18.0  # wing claps a second
const COO_TIME := 0.6  # s
const COO_PITCH := 320.0  # Hz, falling to COO_LOW
const COO_LOW := 240.0  # Hz
const COO_WARBLE := 7.0  # Hz
const TAUT_TIME := 0.18  # s
const TAUT_PITCH := 95.0  # Hz
const BONK_TIME := 0.28  # s
const CRACK_TIME := 0.42  # s
const TELEGRAPH_TIME := 0.22  # s
const BUSINESS_TIME := 0.24  # s
const MUNCH_TIME := 0.42  # s
const BARK_TIME := 0.17  # s
const BOULE_TIME := 0.34  # s
const WHOOSH_TIME := 0.32  # s
const GOAL_TIME := 0.45  # s
const MUSIC_BARS := 4
const MUSIC_BEAT := 0.5  # s (120 BPM)
const MUSIC_TIME := 8.0  # s (4 bars x 4 beats x 0.5 s)
const RAIN_TIME := 2.0  # s seamless rain patter loop
const SEED := 20261212

static var _cache: Dictionary[String, AudioStreamWAV] = {}


## Wing claps: noise pulses that thin out.
static func flutter() -> AudioStreamWAV:
	if _cache.has("flutter"):
		return _cache["flutter"]
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var n := int(FLUTTER_TIME * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var phase := fmod(t * FLUTTER_RATE * (1.0 - 0.35 * t / FLUTTER_TIME), 1.0)
		var clap := exp(-phase * 14.0)
		var fade := 1.0 - t / FLUTTER_TIME
		out[i] = rng.randf_range(-1.0, 1.0) * clap * fade * fade
	var w := _wav(_lowpass(out, 0.35))
	_cache["flutter"] = w
	return w


## A low warble that falls.
static func coo() -> AudioStreamWAV:
	if _cache.has("coo"):
		return _cache["coo"]
	var n := int(COO_TIME * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var u := t / COO_TIME
		var pitch := lerpf(COO_PITCH, COO_LOW, u) * (1.0 + 0.04 * sin(TAU * COO_WARBLE * t))
		phase += TAU * pitch / RATE
		var env := sin(PI * u) * (0.75 + 0.25 * sin(TAU * 3.0 * t))
		out[i] = (sin(phase) + 0.3 * sin(2.0 * phase)) * env
	var w := _wav(out)
	_cache["coo"] = w
	return w


## A short dull thump with a click on top: the leash snapping taut.
static func taut() -> AudioStreamWAV:
	if _cache.has("taut"):
		return _cache["taut"]
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + 1
	var n := int(TAUT_TIME * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += TAU * TAUT_PITCH * (1.0 - 0.4 * t / TAUT_TIME) / RATE
		var thump := sin(phase) * exp(-t * 28.0)
		var click := rng.randf_range(-1.0, 1.0) * exp(-t * 400.0) * 0.6
		out[i] = thump + click
	var w := _wav(out)
	_cache["taut"] = w
	return w


## Hollow metallic lamppost bonk with a low thud.
static func bonk() -> AudioStreamWAV:
	if _cache.has("bonk"):
		return _cache["bonk"]
	var n := int(BONK_TIME * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var ring := sin(TAU * 310.0 * t) * 0.6 + sin(TAU * 715.0 * t) * 0.35
		var thud := sin(TAU * 110.0 * t) * exp(-t * 24.0) * 0.7
		out[i] = ring * exp(-t * 14.0) + thud
	var w := _wav(out)
	_cache["bonk"] = w
	return w


## Phone glass snap + descending droop (hard fall).
static func phone_crack() -> AudioStreamWAV:
	if _cache.has("phone_crack"):
		return _cache["phone_crack"]
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + 2
	var n := int(CRACK_TIME * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var snap := rng.randf_range(-1.0, 1.0) * exp(-t * 140.0) * 0.9
		var pitch := lerpf(520.0, 190.0, t / CRACK_TIME)
		phase += TAU * pitch / RATE
		out[i] = snap + sin(phase) * exp(-t * 7.5) * 0.65
	var w := _wav(out)
	_cache["phone_crack"] = w
	return w


## Soft two-note phone notification ping (autopilot telegraph).
static func telegraph() -> AudioStreamWAV:
	if _cache.has("telegraph"):
		return _cache["telegraph"]
	var n := int(TELEGRAPH_TIME * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var f := 660.0 if t < 0.09 else 880.0
		var local_t := t if t < 0.09 else t - 0.09
		out[i] = sin(TAU * f * t) * exp(-local_t * 22.0) * minf(1.0, local_t * 180.0)
	var w := _wav(out)
	_cache["telegraph"] = w
	return w


## Cheerful rising two-note pluck for sniff/mark/dig completion.
static func business_done() -> AudioStreamWAV:
	if _cache.has("business_done"):
		return _cache["business_done"]
	var n := int(BUSINESS_TIME * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var f := 440.0 if t < 0.1 else 587.33
		var lt := t if t < 0.1 else t - 0.1
		var tone := sin(TAU * f * t) + 0.35 * sin(TAU * f * 2.0 * t)
		out[i] = tone * exp(-lt * 18.0) * minf(1.0, lt * 160.0)
	var w := _wav(out)
	_cache["business_done"] = w
	return w


## Two bites and a gulp.
static func munch() -> AudioStreamWAV:
	if _cache.has("munch"):
		return _cache["munch"]
	var n := int(MUNCH_TIME * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + 41
	for i in n:
		var t := float(i) / RATE
		var bite := fmod(t, 0.13)
		if t < 0.26:
			out[i] = rng.randf_range(-1.0, 1.0) * exp(-bite * 42.0) * minf(1.0, bite * 300.0)
		else:
			var g := t - 0.28
			var falling := 210.0 - 380.0 * g
			out[i] = 0.7 * sin(TAU * falling * g) * exp(-g * 26.0) if g > 0.0 else 0.0
	var w := _wav(_lowpass(out, 0.45))
	_cache["munch"] = w
	return w


## Pep's woof, after PoLR 1's: chest, throat and breath, falling.
static func bark() -> AudioStreamWAV:
	if _cache.has("bark"):
		return _cache["bark"]
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + 7
	var n := int(BARK_TIME * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var u := float(i) / n
		phase += TAU * lerpf(520.0, 230.0, u) / RATE
		var env := minf(1.0, u * 14.0) * pow(1.0 - u, 1.4)
		var throat := sin(phase) * 0.55 + sin(phase * 2.15) * 0.28
		var grit := rng.randf_range(-0.2, 0.2) * (1.0 - u)
		out[i] = (throat + sin(phase * 0.5) * 0.35 + grit) * env
	var w := _wav(out)
	_cache["bark"] = w
	return w


## Bright steel-on-steel petanca boule clink.
static func boule_clink() -> AudioStreamWAV:
	if _cache.has("boule_clink"):
		return _cache["boule_clink"]
	var n := int(BOULE_TIME * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var s := sin(TAU * 1180.0 * t) * 0.55 + sin(TAU * 2640.0 * t) * 0.35
		s += sin(TAU * 4120.0 * t) * 0.2 * exp(-t * 28.0)
		out[i] = s * exp(-t * 11.0) * minf(1.0, t * 400.0)
	var w := _wav(out)
	_cache["boule_clink"] = w
	return w


## Airy traffic near-miss whoosh with a bright save sparkle.
static func near_miss() -> AudioStreamWAV:
	if _cache.has("near_miss"):
		return _cache["near_miss"]
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + 3
	var n := int(WHOOSH_TIME * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var u := t / WHOOSH_TIME
		var env := sin(PI * u)
		var air := rng.randf_range(-1.0, 1.0) * env * 0.65
		var spark := sin(TAU * 987.77 * t) * exp(-maxf(0.0, t - 0.12) * 18.0) * 0.45
		out[i] = air + (spark if t > 0.12 else 0.0)
	var w := _wav(_lowpass(out, 0.42))
	_cache["near_miss"] = w
	return w


## Sunny Mediterranean chord chime for mission goals and rosettes.
static func goal_chime() -> AudioStreamWAV:
	if _cache.has("goal_chime"):
		return _cache["goal_chime"]
	var n := int(GOAL_TIME * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var freqs: Array[float] = [523.25, 659.25, 783.99]
	for i in n:
		var t := float(i) / RATE
		var acc := 0.0
		for k in freqs.size():
			var lt := t - float(k) * 0.06
			if lt > 0.0:
				acc += (
					(sin(TAU * freqs[k] * lt) + 0.25 * sin(TAU * freqs[k] * 2.0 * lt))
					* exp(-lt * 8.0)
				)
		out[i] = acc
	var w := _wav(out)
	_cache["goal_chime"] = w
	return w


## Seamless 8-second warm nylon-guitar arpeggio loop (calm strolling layer).
static func music_calm() -> AudioStreamWAV:
	if _cache.has("music_calm"):
		return _cache["music_calm"]
	var n := int(MUSIC_TIME * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	# Dm -> C -> Bb -> A7 Mediterranean progression (1 bar each, 4 plucks per bar)
	var chords: Array[Array] = [
		[146.83, 220.0, 293.66, 349.23],
		[130.81, 196.0, 261.63, 329.63],
		[116.54, 174.61, 233.08, 293.66],
		[110.0, 164.81, 220.0, 277.18],
	]
	var inv_rate := 1.0 / RATE
	var beat_n := int(MUSIC_BEAT * RATE)
	var bar_n := beat_n * 4
	var decay_p := exp(-6.5 * inv_rate)
	var decay_b := exp(-2.5 * inv_rate)
	for beat_idx in 16:
		@warning_ignore("integer_division")
		var bar := beat_idx / 4
		var step := beat_idx % 4
		var f: float = chords[bar][step]
		var root_f: float = chords[bar][0]
		var bass := root_f * 0.5
		var wf := TAU * f * inv_rate
		var wb := TAU * bass * inv_rate
		var start := beat_idx * beat_n
		var stop := mini(start + beat_n, n)
		var bar_start := bar * bar_n
		var ep := 1.0
		var eb := exp(-2.5 * float(start - bar_start) * inv_rate)
		for i in range(start, stop):
			var li := i - start
			var p_ang := wf * li
			var pluck := (sin(p_ang) + 0.32 * sin(2.0 * p_ang)) * ep
			var low := sin(wb * (i - bar_start)) * eb * 0.45
			var ramp := 1.0 if li > 184 else minf(1.0, li * inv_rate * 120.0)
			out[i] = (pluck * 0.65 + low) * ramp
			ep *= decay_p
			eb *= decay_b
	var w := _wav(_lowpass(out, 0.55))
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	_cache["music_calm"] = w
	return w


## Seamless 8-second lively rumba palmas & rhythmic bass layer (tension/action).
static func music_tension() -> AudioStreamWAV:
	if _cache.has("music_tension"):
		return _cache["music_tension"]
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + 9
	var n := int(MUSIC_TIME * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var roots: Array[float] = [146.83, 130.81, 116.54, 110.0]
	var inv_rate := 1.0 / RATE
	var eighth_n := int(MUSIC_BEAT * 0.5 * RATE)
	var decay_c := exp(-45.0 * inv_rate)
	var decay_b := exp(-14.0 * inv_rate)
	for e_idx in 32:
		@warning_ignore("integer_division")
		var bar := e_idx / 8
		var pat := e_idx % 8
		var clap := pat == 0 or pat == 3 or pat == 6
		var has_bass := pat % 2 == 0
		var wb := TAU * roots[bar] * (1.0 if pat == 0 else 1.5) * inv_rate
		var start := e_idx * eighth_n
		var stop := mini(start + eighth_n, n)
		var ec := 0.5
		var eb := 0.7
		for i in range(start, stop):
			var acc := 0.0
			if clap:
				acc += rng.randf_range(-1.0, 1.0) * ec
				ec *= decay_c
			if has_bass:
				acc += sin(wb * (i - start)) * eb
				eb *= decay_b
			out[i] = acc
	var w := _wav(_lowpass(out, 0.48))
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	_cache["music_tension"] = w
	return w


## Seamless 2-second soft Mediterranean rain patter loop.
static func rain_loop() -> AudioStreamWAV:
	if _cache.has("rain_loop"):
		return _cache["rain_loop"]
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + 15
	var n := int(RAIN_TIME * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = rng.randf_range(-1.0, 1.0)
	var w := _wav(_lowpass(out, 0.24))
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	_cache["rain_loop"] = w
	return w


## The carousel's band organ (docs/specs/tibidabo.md): eight bars of a waltz
## of our own, reedy pipes over an oom-pah-pah, that ends where it began.
static func organ_loop() -> AudioStreamWAV:
	if _cache.has("organ_loop"):
		return _cache["organ_loop"]
	var beat := int(ORGAN_BEAT * RATE)
	var n := beat * ORGAN_TUNE.size()
	var out := PackedFloat32Array()
	out.resize(n)
	for b in ORGAN_TUNE.size():
		@warning_ignore("integer_division")
		var root := ORGAN_BASS[b / 3]
		if b % 3 == 0:
			_pipe(out, b * beat, beat, root - 12, 0.5)
		else:
			for third: int in [4, 7]:
				_pipe(out, b * beat, int(beat * 0.5), root + third, 0.2)
		_pipe(out, b * beat, int(beat * 0.92), ORGAN_TUNE[b], 0.5)
		_pipe(out, b * beat, int(beat * 0.92), ORGAN_TUNE[b] + 12, 0.16)
	var w := _wav(_lowpass(out, 0.5))
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	_cache["organ_loop"] = w
	return w


## One stopped pipe: odd harmonics, a chiff as it speaks, a soft end.
static func _pipe(out: PackedFloat32Array, from: int, span: int, note: int, loud: float) -> void:
	var pitch := 440.0 * pow(2.0, (note - 69) / 12.0)
	for i in span:
		var t := float(i) / RATE
		var a := TAU * pitch * t
		var env := minf(t * 60.0, 1.0) * minf((span - i) / (RATE * 0.03), 1.0)
		var tone := sin(a) + 0.34 * sin(3.0 * a) + 0.14 * sin(5.0 * a)
		tone += 0.25 * sin(6.02 * a) * exp(-t * 45.0)
		out[from + i] += tone * env * loud


## One-pole low-pass: `k` near 0 is darker.
static func _lowpass(src: PackedFloat32Array, k: float) -> PackedFloat32Array:
	var y := 0.0
	for i in src.size():
		y += k * (src[i] - y)
		src[i] = y
	return src


## Normalizes to PEAK and packs 16-bit mono PCM.
static func _wav(src: PackedFloat32Array) -> AudioStreamWAV:
	var most := 0.0
	var count := src.size()
	for i in count:
		var a := absf(src[i])
		if a > most:
			most = a
	var scale := (PEAK / most) * 32767.0 if most > 0.0 else 0.0
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		data.encode_s16(i * 2, int(roundf(src[i] * scale)))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w
