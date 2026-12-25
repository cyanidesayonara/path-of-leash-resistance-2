class_name SweeperSynth
extends RefCounted
## La Neteja's sounds (docs/specs/chases.md), made as SoundSynth makes its
## own: a small diesel with brushes on stone, the same engine stalling on
## something hard, bins going over and a sack going off.

const RATE := SoundSynth.RATE
const LOOP := 2.0  # s
const FIRES := 42.0  # Hz, the engine; a whole number of turns in the loop
const SCRUBS := 6.0  # Hz, the discs going round


static func drone() -> AudioStreamWAV:
	var rng := _luck(110)
	var out := PackedFloat32Array()
	var n := int(LOOP * RATE)
	out.resize(n)
	var low := 0.0
	var high := 0.0
	for i in n:
		var t := float(i) / RATE
		var hiss := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, hiss, 0.35)
		high = hiss - low
		var turn := 0.55 + 0.45 * sin(TAU * SCRUBS * t)
		var fire := fposmod(FIRES * t, 1.0)
		var thump := exp(-fire * 5.0) * sin(TAU * fire * 2.0)
		var whine := sin(TAU * 310.0 * t + 0.6 * sin(TAU * 3.0 * t)) * 0.08
		out[i] = thump * 0.6 + high * 0.24 * turn + low * 0.12 + whine
	# its two ends meet
	var blend := int(0.05 * RATE)
	for i in blend:
		var f := float(i) / blend
		out[n - blend + i] = lerpf(out[n - blend + i], out[i], f)
	var cut := out.slice(blend)
	var w := SoundSynth._wav(cut)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = cut.size()
	return w


## Something hard in the brushes: they stop, and the engine does not agree.
static func grind() -> AudioStreamWAV:
	var rng := _luck(111)
	var out := PackedFloat32Array()
	out.resize(int(1.5 * RATE))
	var low := 0.0
	var phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var f := float(i) / out.size()
		phase += (190.0 - 120.0 * f + 30.0 * sin(TAU * 13.0 * t)) / RATE
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.5)
		var teeth := 1.0 if fposmod(phase, 1.0) < 0.35 else -0.4
		var stutter := 0.5 + 0.5 * signf(sin(TAU * 17.0 * t))
		out[i] = (teeth * 0.45 + low * 0.7) * stutter * exp(-f * 2.4)
	return SoundSynth._wav(out)


## A bin on its side: hollow plastic, twice, and its lid.
static func clatter() -> AudioStreamWAV:
	var rng := _luck(112)
	var out := PackedFloat32Array()
	out.resize(int(0.7 * RATE))
	var low := 0.0
	var falls: Array[float] = [0.0, 0.16, 0.27, 0.36]
	for i in out.size():
		var t := float(i) / RATE
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.4)
		var v := 0.0
		for k in falls.size():
			var after := t - falls[k]
			if after > 0.0:
				var hollow := sin(TAU * (148.0 + 41.0 * k) * after) + 0.5 * sin(TAU * 371.0 * after)
				v += (hollow * 0.5 + low * 0.8) * exp(-after * (18.0 + 8.0 * k)) / (1.0 + k * 0.5)
		out[i] = v
	return SoundSynth._wav(out)


static func burst() -> AudioStreamWAV:
	var rng := _luck(113)
	var out := PackedFloat32Array()
	out.resize(int(0.35 * RATE))
	var low := 0.0
	for i in out.size():
		var t := float(i) / RATE
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.6)
		var pop := sin(TAU * (240.0 - 500.0 * t) * t) * exp(-t * 34.0)
		var rustle := low * 0.5 * exp(-t * 11.0) * (0.6 + 0.4 * sin(TAU * 38.0 * t))
		out[i] = pop + rustle
	return SoundSynth._wav(out)


## Someone goes through the brushes: suds, and round and round.
static func scrub() -> AudioStreamWAV:
	var rng := _luck(114)
	var out := PackedFloat32Array()
	out.resize(int(0.9 * RATE))
	var low := 0.0
	var band := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var f := float(i) / out.size()
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.55)
		band = lerpf(band, low, 0.12)
		var round_and := pow(0.5 + 0.5 * sin(TAU * 9.0 * t), 2.0)
		var squeak := sin(TAU * (700.0 + 500.0 * round_and) * t) * 0.18 * round_and
		out[i] = ((low - band) * round_and + squeak) * (1.0 - f) * smoothstep(0.0, 0.03, f)
	return SoundSynth._wav(out)


static func _luck(n: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + n
	return rng
