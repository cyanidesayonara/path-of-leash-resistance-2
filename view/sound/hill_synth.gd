class_name HillSynth
extends RefCounted
## Santa Coloma's sounds (docs/specs/santa-coloma.md), made as SoundSynth
## makes its own: a tile tapped on the table, faster and faster, and the slam.

const RATE := SoundSynth.RATE
const TAPS := 9
const RATTLE := 16


## Knocks on the table while the winning tile is held up, closing in.
static func taps(time: float) -> AudioStreamWAV:
	var out := PackedFloat32Array()
	out.resize(int(time * RATE))
	for k in TAPS:
		var f := float(k) / TAPS
		_knock(out, sqrt(f) * time, 620.0 + 260.0 * f, 0.25 + 0.4 * f, 60.0)
	return SoundSynth._wav(out)


## The slam: a thump in the wood, then every other tile jumping.
static func slam() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + 51
	var out := PackedFloat32Array()
	out.resize(int(0.75 * RATE))
	_knock(out, 0.0, 118.0, 1.0, 13.0)
	_knock(out, 0.0, 850.0, 0.7, 45.0)
	for k in RATTLE:
		var at := 0.05 + 0.5 * pow(float(k) / RATTLE, 1.3)
		_knock(out, at, rng.randf_range(1300.0, 2600.0), 0.32 * (1.0 - at), 90.0)
	return SoundSynth._wav(out)


static func _knock(
	out: PackedFloat32Array, at: float, pitch: float, loud: float, fade: float
) -> void:
	var from := int(at * RATE)
	for i in mini(int(0.25 * RATE), out.size() - from):
		var t := float(i) / RATE
		var ring := sin(TAU * pitch * t) + 0.4 * sin(TAU * pitch * 2.71 * t)
		out[from + i] += loud * 0.6 * ring * exp(-t * fade)
