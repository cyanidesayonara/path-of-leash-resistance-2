class_name WaveSynth
extends RefCounted
## The big wave's sounds (docs/specs/sitges.md), made as SoundSynth makes its
## own: the roar that heaps up behind the wall, and the crash and the wash.

const RATE := SoundSynth.RATE


## Low water drawing itself up, louder and higher till it breaks.
static func roar(time: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + 81
	var out := PackedFloat32Array()
	out.resize(int(time * RATE))
	var low := 0.0
	var lower := 0.0
	for i in out.size():
		var f := float(i) / out.size()
		low = lerpf(low, rng.randf_range(-1.0, 1.0), lerpf(0.02, 0.12, f))
		lower = lerpf(lower, low, 0.2)
		out[i] = lower * lerpf(0.6, 2.4, f * f) * smoothstep(0.0, 0.12, f)
	return SoundSynth._wav(out)


## One heavy slap on the wall, then foam hissing over stone and away.
static func crash(time: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + 82
	var out := PackedFloat32Array()
	out.resize(int(time * RATE))
	var low := 0.0
	var mid := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var f := float(i) / out.size()
		var n := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, n, 0.05)
		mid = lerpf(mid, n, 0.4)
		var slap := low * 2.6 * exp(-t * 5.0)
		var foam := (n - mid) * 0.3 * smoothstep(0.0, 0.08, f) * pow(1.0 - f, 1.6)
		out[i] = (slap + foam + mid * 0.22 * pow(1.0 - f, 2.0)) * smoothstep(0.0, 0.004, f)
	return SoundSynth._wav(out)
