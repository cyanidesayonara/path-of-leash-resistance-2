class_name SoundSynth
extends RefCounted
## Grey-box sounds made in code (docs/specs/pigeons.md, The first sounds):
## no audio file in git and nothing downloaded. Recorded CC0 effects replace
## them in M3. Each is mono 16-bit PCM, made from a fixed seed so it sounds
## the same every session.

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
const SEED := 20261212


## Wing claps: noise pulses that thin out.
static func flutter() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var n := int(FLUTTER_TIME * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var clap := 0.0
	for i in n:
		var t := float(i) / RATE
		var phase := fmod(t * FLUTTER_RATE * (1.0 - 0.35 * t / FLUTTER_TIME), 1.0)
		clap = exp(-phase * 14.0)
		var fade := 1.0 - t / FLUTTER_TIME
		out[i] = rng.randf_range(-1.0, 1.0) * clap * fade * fade
	return _wav(_lowpass(out, 0.35))


## A low warble that falls.
static func coo() -> AudioStreamWAV:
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
	return _wav(out)


## A short dull thump with a click on top: the leash snapping taut.
static func taut() -> AudioStreamWAV:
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
	return _wav(out)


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
	for v in src:
		most = maxf(most, absf(v))
	var gain := PEAK / most if most > 0.0 else 0.0
	var data := PackedByteArray()
	data.resize(src.size() * 2)
	for i in src.size():
		data.encode_s16(i * 2, int(roundf(clampf(src[i] * gain, -1.0, 1.0) * 32767.0)))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w
