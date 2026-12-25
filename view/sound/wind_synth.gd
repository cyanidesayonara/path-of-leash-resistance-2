class_name WindSynth
extends RefCounted
## The wind's sound (docs/specs/weather.md), made as SoundSynth makes its own:
## a low roar with a whistle moving about in it, to loop.

const RATE := SoundSynth.RATE
const TIME := 3.2  # s


static func loop() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + 85
	var n := int(TIME * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var low := 0.0
	var mid := 0.0
	for i in n:
		var f := float(i) / n
		var white := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, white, 0.03)
		mid = lerpf(mid, white, 0.14 + 0.06 * sin(TAU * f * 2.0))
		# whole numbers of turns, so the end meets the start
		var pitch := roundf(520.0 * TIME) * f + 3.0 * sin(TAU * f)
		var whistle := sin(TAU * pitch) * (0.5 + 0.5 * sin(TAU * f * 3.0))
		out[i] = low * 1.7 + (mid - low) * 0.5 + whistle * 0.035
	var wav := SoundSynth._wav(out)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = n
	return wav
