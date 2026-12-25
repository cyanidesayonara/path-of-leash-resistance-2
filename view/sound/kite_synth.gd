class_name KiteSynth
extends RefCounted
## The kite's sounds (docs/specs/kite.md), made as SoundSynth makes its own:
## nylon flapping as the breeze drops, and the rush of its dive.

const RATE := SoundSynth.RATE
const FLAPS := 13.0  # Hz


static func flap(time: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + 95
	var out := PackedFloat32Array()
	out.resize(int(time * RATE))
	var low := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var f := float(i) / out.size()
		var n := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, n, 0.3)
		var beat := pow(maxf(sin(TAU * FLAPS * t * lerpf(0.8, 1.3, f)), 0.0), 3.0)
		out[i] = low * 1.3 * beat * smoothstep(0.0, 0.05, f) * (1.0 - smoothstep(0.9, 1.0, f))
	return SoundSynth._wav(out)


## Higher and louder till it lands, and a slap on the sand.
static func rush(time: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + 96
	var out := PackedFloat32Array()
	out.resize(int(time * RATE))
	var down := KiteSim.DIVE_TIME / time
	var low := 0.0
	var band := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var f := float(i) / out.size()
		var n := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, n, lerpf(0.08, 0.35, f))
		band = lerpf(band, low, 0.05)
		var fall := minf(f / down, 1.0)
		var air := (low - band) * fall * fall * (1.0 - smoothstep(down, down + 0.02, f))
		var after := t - KiteSim.DIVE_TIME
		var slap := low * 2.2 * exp(-after * 22.0) if after > 0.0 else 0.0
		out[i] = air * 1.1 + slap
	return SoundSynth._wav(out)
