class_name CoastSynth
extends RefCounted
## Badalona's sounds (docs/specs/badalona.md), made as SoundSynth makes its
## own: the firecrackers' fuse and bangs, and the train on its bridge.

const RATE := SoundSynth.RATE
const BANGS := 34
const BANG := 0.09  # s
const CLACK_EVERY := 0.85  # s, a car's length at the train's speed
const CLACK_PAIR := 0.16  # s between a bogie's two wheels
const TRAIN_BEATS := 2


## A fuse fizzing, and louder as it gets there.
static func fuse(time: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + 41
	var out := PackedFloat32Array()
	out.resize(int(time * RATE))
	var low := 0.0
	for i in out.size():
		var t := float(i) / out.size()
		var n := rng.randf_range(-1.0, 1.0)
		low += 0.35 * (n - low)
		var spit := 1.0 if rng.randf() < 0.004 else 0.0
		out[i] = (n - low) * (0.25 + 0.5 * t) + spit * 0.8
	return SoundSynth._wav(out)


## A string of bangs over `time`: each a crack and a thump, no two apart by
## the same.
static func bangs(time: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + 42
	var out := PackedFloat32Array()
	out.resize(int((time + 0.3) * RATE))
	for k in BANGS:
		var at := (float(k) + rng.randf_range(-0.35, 0.35)) / BANGS * time
		var loud := rng.randf_range(0.5, 1.0)
		var from := maxi(0, int(at * RATE))
		var pitch := rng.randf_range(90.0, 170.0)
		for i in mini(int(BANG * RATE), out.size() - from):
			var t := float(i) / RATE
			var crack := rng.randf_range(-1.0, 1.0) * exp(-t * 70.0)
			out[from + i] += loud * (crack + 0.6 * sin(TAU * pitch * t) * exp(-t * 34.0))
	return SoundSynth._wav(out)


## Wheels on iron: a rumble with two clacks a bogie, looping.
static func train_loop() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + 43
	var n := int(CLACK_EVERY * TRAIN_BEATS * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = rng.randf_range(-1.0, 1.0)
	out = SoundSynth._lowpass(SoundSynth._lowpass(out, 0.07), 0.12)
	var most := 0.0
	for v in out:
		most = maxf(most, absf(v))
	for i in n:
		out[i] *= 0.6 / most
	for beat in TRAIN_BEATS:
		for pair: float in [0.0, CLACK_PAIR]:
			var from := int((beat * CLACK_EVERY + pair + 0.05) * RATE)
			for i in mini(int(0.12 * RATE), n - from):
				var t := float(i) / RATE
				var ring := sin(TAU * 212.0 * t) + 0.5 * sin(TAU * 531.0 * t)
				out[from + i] += 0.5 * ring * exp(-t * 38.0)
	var w := SoundSynth._wav(out)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	return w


## The Fur-goneta's horn: a klaxon that winds up, "a", and falls off, "wooga".
static func awooga() -> AudioStreamWAV:
	var out := PackedFloat32Array()
	out.resize(int(0.95 * SoundSynth.RATE))
	var phase := 0.0
	var low := 0.0
	for i in out.size():
		var t := float(i) / SoundSynth.RATE
		var rise := smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.3, 0.85, t))
		phase += lerpf(150.0, 420.0, rise) / SoundSynth.RATE
		# a diaphragm slapped by teeth: a buzzy pulse, not a tone
		var buzz := (1.0 if fmod(phase, 1.0) < 0.32 else -0.5) + 0.4 * sin(TAU * phase * 2.0)
		low = lerpf(low, buzz, 0.3)
		var loud := smoothstep(0.0, 0.02, t) * (1.0 - smoothstep(0.7, 0.95, t))
		out[i] = (
			low
			* loud
			* (1.0 - 0.45 * smoothstep(0.17, 0.24, t) * (1.0 - smoothstep(0.24, 0.33, t)))
		)
	return SoundSynth._wav(out)


## The rising bollards' warning: `count` short beeps over `time` seconds.
static func beeps(time: float, count: int) -> AudioStreamWAV:
	var out := PackedFloat32Array()
	out.resize(int(time * RATE))
	for i in out.size():
		var t := float(i) / RATE
		var in_beep := fposmod(t * count / time, 1.0) * time / count
		var gate := smoothstep(0.0, 0.006, in_beep) * (1.0 - smoothstep(0.1, 0.13, in_beep))
		out[i] = (sin(TAU * 1180.0 * t) + 0.3 * sin(TAU * 2360.0 * t)) * 0.4 * gate
	return SoundSynth._wav(out)


## Their motor, and the clunk they end on.
static func motor(time: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + 91
	var out := PackedFloat32Array()
	out.resize(int((time + 0.25) * RATE))
	var low := 0.0
	for i in out.size():
		var t := float(i) / RATE
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.08)
		var hum := sin(TAU * 92.0 * t) * 0.35 + signf(sin(TAU * 46.0 * t)) * 0.12 + low * 0.5
		var on := smoothstep(0.0, 0.03, t) * (1.0 - smoothstep(time - 0.05, time, t))
		var after := t - time
		var clunk := 0.0
		if after > 0.0:
			clunk = (low * 2.4 + sin(TAU * 130.0 * after) * 0.7) * exp(-after * 26.0)
		out[i] = hum * 0.5 * on + clunk
	return SoundSynth._wav(out)
