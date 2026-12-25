class_name SkateSynth
extends RefCounted
## The skater's sounds (docs/specs/raval.md), made as SoundSynth makes its own:
## hard wheels over stone joints, the pop of a tail, a board let go of.

const RATE := SoundSynth.RATE
const JOINT := 0.13  # s between two joints at full speed


## Wheels, to loop: a low rumble with a click at every joint.
static func roll() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + 81
	var out := PackedFloat32Array()
	out.resize(int(JOINT * 8.0 * RATE))
	var low := 0.0
	for i in out.size():
		var t := float(i) / RATE
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.16)
		var since := fposmod(t, JOINT)
		var pair := fposmod(t - 0.035, JOINT)
		var click := exp(-since * 160.0) + 0.7 * exp(-pair * 160.0)
		out[i] = low * 0.5 + click * 0.22 * sin(TAU * 420.0 * t)
	var wav := SoundSynth._wav(out)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = out.size()
	return wav


## A tail snapped on the stone.
static func pop() -> AudioStreamWAV:
	return _knock(0.16, 760.0, 60.0, 82)


## The board let go of: four knocks, each less than the last.
static func clatter() -> AudioStreamWAV:
	var out := PackedFloat32Array()
	out.resize(int(0.75 * RATE))
	var at := 0.0
	for k in 5:
		var pitch := 540.0 + 90.0 * (k % 3)
		for i in mini(int(0.12 * RATE), out.size() - int(at * RATE)):
			var t := float(i) / RATE
			out[int(at * RATE) + i] += (
				(0.5 / (1.0 + k * 0.6)) * sin(TAU * pitch * t) * exp(-t * 48.0)
			)
		at += 0.16 - 0.02 * k
	return SoundSynth._wav(out)


static func _knock(time: float, pitch: float, fade: float, salt: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + salt
	var out := PackedFloat32Array()
	out.resize(int(time * RATE))
	for i in out.size():
		var t := float(i) / RATE
		var body := sin(TAU * pitch * t) + 0.6 * sin(TAU * pitch * 1.52 * t)
		out[i] = (body * 0.36 + rng.randf_range(-0.3, 0.3) * exp(-t * 220.0)) * exp(-t * fade)
	return SoundSynth._wav(out)
