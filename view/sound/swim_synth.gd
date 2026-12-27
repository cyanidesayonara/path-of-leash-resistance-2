class_name SwimSynth
extends RefCounted
## Going into the sea (docs/specs/swimming.md), made as SoundSynth makes its own.

const RATE := SoundSynth.RATE
const LONG := 0.75  # s


## A slap on the water, a gulp of air under it and drops falling back.
static func splash() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + 91
	var out := PackedFloat32Array()
	out.resize(int(LONG * RATE))
	var low := 0.0
	var mid := 0.0
	var phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, n, 0.09)
		mid = lerpf(mid, n, 0.45)
		phase += TAU * (260.0 - 170.0 * minf(t * 4.0, 1.0)) / RATE
		var slap := low * 1.7 * exp(-t * 11.0)
		var gulp := sin(phase) * 0.28 * smoothstep(0.02, 0.07, t) * exp(-t * 13.0)
		var drops := (n - mid) * 0.35 * smoothstep(0.05, 0.16, t) * exp(-t * 6.0)
		drops *= 0.55 + 0.45 * sin(t * 90.0 + 3.0 * sin(t * 31.0))
		out[i] = (slap + gulp + drops) * smoothstep(0.0, 0.004, t)
	return SoundSynth._wav(out)
