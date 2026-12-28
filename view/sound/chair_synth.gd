class_name ChairSynth
extends RefCounted
## The chair tower's sounds (docs/specs/poblenou.md), made as SoundSynth makes
## its own: old wood taking the strain, and eight chairs landing.

const RATE := SoundSynth.RATE


## Wood under load, to loop: two slow groans, each a run of small slips.
static func creak() -> AudioStreamWAV:
	var out := PackedFloat32Array()
	out.resize(int(1.6 * RATE))
	var phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var groan := fposmod(t, 0.8) / 0.8
		var swell := sin(PI * clampf(groan / 0.7, 0.0, 1.0))
		phase += (34.0 + 26.0 * groan + (9.0 if t > 0.8 else 0.0)) / RATE
		var slip := exp(-fposmod(phase, 1.0) * 9.0)
		out[i] = (
			0.42 * swell * slip * sin(TAU * 610.0 * t) + 0.2 * swell * slip * sin(TAU * 233.0 * t)
		)
	var wav := SoundSynth._wav(out)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = out.size()
	return wav


## Down they come: a dozen knocks close together, and one that thinks about it.
static func crash() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + 91
	var out := PackedFloat32Array()
	out.resize(int(1.5 * RATE))
	for k in 13:
		var at := 1.05 if k == 12 else k * 0.036 + rng.randf() * 0.03
		var pitch := rng.randf_range(240.0, 620.0)
		var loud := 0.42 if k < 12 else 0.25
		var from := int(at * RATE)
		for i in mini(int(0.16 * RATE), out.size() - from):
			var t := float(i) / RATE
			var body := sin(TAU * pitch * t) + 0.5 * sin(TAU * pitch * 1.62 * t)
			var snap := rng.randf_range(-0.5, 0.5) * exp(-t * 180.0)
			out[from + i] += loud * (body * 0.5 + snap) * exp(-t * 38.0)
	return SoundSynth._wav(out)
