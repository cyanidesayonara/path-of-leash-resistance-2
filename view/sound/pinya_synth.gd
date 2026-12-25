class_name PinyaSynth
extends RefCounted
## The colla's sounds (docs/specs/tarragona.md), made as SoundSynth makes its
## own: a gralla and a drum, the pinya running in and the tower going up, and
## the square when the child's hand is raised. The tune is this game's own.

const RATE := SoundSynth.RATE
## The call, notes as MIDI numbers: short, short, long, and up.
const CALL_TUNE: Array[int] = [74, 74, 79, 78, 79, 81, 83, 86]
const CLIMB_TUNE: Array[int] = [79, 81, 83, 81, 79, 83, 86, 83, 84, 86, 88, 86, 84, 88, 91, 91]


## The warning: the gralla's call over a roll that swells.
static func call_in(time: float) -> AudioStreamWAV:
	var out := _tune(CALL_TUNE, time, 0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + 91
	var low := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var beat := fmod(t * 14.0, 1.0)
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.18)
		var skin := sin(TAU * 118.0 * beat / 14.0) * 0.5 + low * 1.3
		out[i] += skin * exp(-beat * 5.0) * lerpf(0.25, 0.8, t / time)
	return SoundSynth._wav(out)


## Feet on stone for the first beat, then the tune the tower climbs to with
## the drum on every step.
static func climb(time: float) -> AudioStreamWAV:
	var out := _tune(CLIMB_TUNE, time, 0.42)
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + 92
	var low := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var beat := fmod(t * 3.2, 1.0) / 3.2
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.25)
		var drum := sin(TAU * 92.0 * beat * (1.0 - beat)) * exp(-beat * 16.0) * 0.8
		var feet := low * 1.4 * exp(-fmod(t * 11.0, 1.0) * 6.0) * clampf(1.6 - t, 0.0, 1.0)
		out[i] += drum + feet
	return SoundSynth._wav(out)


## A square full of people: many voices on an open vowel, and hands clapping.
static func cheer(time: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + 93
	var out := PackedFloat32Array()
	out.resize(int(time * RATE))
	var pitch := PackedFloat32Array()
	var phase := PackedFloat32Array()
	for k in 14:
		pitch.append(rng.randf_range(170.0, 460.0))
		phase.append(rng.randf())
	var low := 0.0
	for i in out.size():
		var f := float(i) / out.size()
		var swell := smoothstep(0.0, 0.12, f) * pow(1.0 - f, 1.2)
		var n := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, n, 0.35)
		var voices := 0.0
		for k in pitch.size():
			phase[k] = fmod(phase[k] + pitch[k] * (1.0 + 0.25 * sin(PI * f)) / RATE, 1.0)
			voices += pow(1.0 - phase[k], 3.0) - 0.25
		var claps := (n - low) * (0.5 if rng.randf() < 0.02 else 0.12)
		out[i] = (voices * 0.16 + low * 0.35 + claps) * swell
	return SoundSynth._wav(out)


## A double reed: a bright buzz with a little scoop into every note.
static func _tune(notes: Array[int], time: float, loud: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(time * RATE))
	var each := time / notes.size()
	var phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var k := mini(int(t / each), notes.size() - 1)
		var u := t / each - k
		var hz := 440.0 * pow(2.0, (notes[k] - 69) / 12.0)
		hz *= 1.0 - 0.05 * exp(-u * 18.0) + 0.006 * sin(TAU * 6.0 * t)
		phase = fmod(phase + hz / RATE, 1.0)
		var reed := 0.0
		for h in 6:
			reed += sin(TAU * phase * (h + 1)) * (0.5 if h == 0 else 1.0 / (h + 0.6))
		out[i] = reed * loud * 0.5 * smoothstep(0.0, 0.06, u) * (1.0 - smoothstep(0.86, 1.0, u))
	return out
