class_name SpraySynth
extends RefCounted
## The muralist's sounds (docs/specs/sant-adria.md), made as SoundSynth makes
## its own: the ball rattling in the can, and the hiss of a burst.

const RATE := SoundSynth.RATE
const SHAKES := 6.0  # a second, as her arm goes (SprayView)


## The ball hits both ends of the can at every shake.
static func rattle(time: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + 71
	var out := PackedFloat32Array()
	out.resize(int(time * RATE))
	var hits := int(time * SHAKES * 2.0)
	for k in hits:
		var from := int((k / (SHAKES * 2.0) + rng.randf_range(0.0, 0.012)) * RATE)
		var pitch := rng.randf_range(2300.0, 3100.0)
		var loud := 0.42 if k % 2 == 0 else 0.28
		for i in mini(int(0.05 * RATE), out.size() - from):
			var t := float(i) / RATE
			var ring := sin(TAU * pitch * t) + 0.5 * sin(TAU * pitch * 1.47 * t)
			out[from + i] += loud * ring * exp(-t * 90.0)
	return SoundSynth._wav(out)


## Air and paint: noise with its lows taken out, in at once and dying off.
static func hiss(time: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + 72
	var out := PackedFloat32Array()
	out.resize(int(time * RATE))
	var low := 0.0
	for i in out.size():
		var f := float(i) / out.size()
		var n := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, n, 0.35)
		var swell := 0.75 + 0.25 * sin(f * TAU * 3.0)
		out[i] = (
			(n - low) * 0.34 * swell * smoothstep(0.0, 0.03, f) * (1.0 - smoothstep(0.85, 1.0, f))
		)
	return SoundSynth._wav(out)
