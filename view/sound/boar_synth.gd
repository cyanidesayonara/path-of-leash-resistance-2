class_name BoarSynth
extends RefCounted
## The boars' voices (docs/specs/collserola.md), made as SoundSynth makes its
## own: grunts as they root, the snort that means it, hooves and a squeal.

const RATE := SoundSynth.RATE


static func grunt() -> AudioStreamWAV:
	return _throat(0.42, 72.0, 58.0, 0.35, 104)


static func snort() -> AudioStreamWAV:
	var rng := _luck(105)
	var out := PackedFloat32Array()
	out.resize(int(1.2 * RATE))
	var low := 0.0
	for i in out.size():
		var t := float(i) / RATE
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.45)
		var v := 0.0
		for at: float in [0.0, 0.42, 0.8]:
			var after := t - at
			if after > 0.0 and after < 0.36:
				var body := pow(0.5 + 0.5 * sin(TAU * 46.0 * after), 2.0)
				v += low * body * 1.5 * smoothstep(0.0, 0.03, after) * exp(-after * 7.0)
		out[i] = v
	return SoundSynth._wav(out)


static func hooves() -> AudioStreamWAV:
	var rng := _luck(106)
	var out := PackedFloat32Array()
	out.resize(int(1.45 * RATE))
	var low := 0.0
	var beats: Array[float] = [0.0, 0.07, 0.17, 0.24]
	for i in out.size():
		var t := float(i) / RATE
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.18)
		var v := 0.0
		for k in beats.size():
			var after := fposmod(t - beats[k], 0.34)
			v += (sin(TAU * (88.0 - 9.0 * k) * after) * 0.7 + low * 1.3) * exp(-after * 38.0)
		out[i] = v * smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(1.25, 1.45, t))
	return SoundSynth._wav(out)


static func squeal() -> AudioStreamWAV:
	return _throat(0.62, 520.0, 940.0, 0.2, 107)


## A voice from `low` to `high` and back, `rough` of it breath.
static func _throat(time: float, low: float, high: float, rough: float, n: int) -> AudioStreamWAV:
	var rng := _luck(n)
	var out := PackedFloat32Array()
	out.resize(int(time * RATE))
	var phase := 0.0
	var air := 0.0
	for i in out.size():
		var f := float(i) / out.size()
		phase += lerpf(low, high, sin(PI * f)) / RATE
		air = lerpf(air, rng.randf_range(-1.0, 1.0), 0.3)
		var saw := fposmod(phase, 1.0) * 2.0 - 1.0
		var throat := saw * 0.35 + sin(TAU * phase) * 0.4 + sin(TAU * phase * 2.0) * 0.25
		out[i] = (throat * (1.0 - rough) + air * rough * 2.0) * pow(sin(PI * f), 0.6) * 0.8
	return SoundSynth._wav(out)


static func _luck(n: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + n
	return rng
