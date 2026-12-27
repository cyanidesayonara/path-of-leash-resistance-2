class_name FestaSynth
extends RefCounted
## What giants dance to (docs/specs/festa-de-gracia.md, The music): two
## gralles, the loud wooden reed pipes of every Catalan festival, a third apart
## over a drum. The tune is ours, eight bars that end where they began.

const EIGHTH := 0.19  # s
const BAR := 6  # eighths
## [MIDI note, eighths]; 0 is a breath.
const TUNE: Array[Vector2i] = [
	Vector2i(74, 2),
	Vector2i(71, 1),
	Vector2i(74, 2),
	Vector2i(79, 1),
	Vector2i(78, 1),
	Vector2i(76, 1),
	Vector2i(74, 1),
	Vector2i(76, 3),
	Vector2i(76, 2),
	Vector2i(72, 1),
	Vector2i(76, 2),
	Vector2i(79, 1),
	Vector2i(78, 1),
	Vector2i(76, 1),
	Vector2i(78, 1),
	Vector2i(74, 3),
	Vector2i(74, 2),
	Vector2i(71, 1),
	Vector2i(74, 2),
	Vector2i(79, 1),
	Vector2i(81, 1),
	Vector2i(79, 1),
	Vector2i(78, 1),
	Vector2i(79, 2),
	Vector2i(76, 1),
	Vector2i(74, 1),
	Vector2i(76, 1),
	Vector2i(74, 1),
	Vector2i(72, 1),
	Vector2i(71, 1),
	Vector2i(69, 1),
	Vector2i(67, 3),
	Vector2i(67, 2),
	Vector2i(0, 1),
]
const REED: Array[float] = [0.55, 0.7, 1.0, 0.9, 0.6, 0.42, 0.3, 0.2, 0.12]  # its harmonics
const TABLE := 512
## How hard the drum falls on each eighth of a bar.
const DRUM: Array[float] = [1.0, 0.0, 0.35, 0.7, 0.0, 0.45]


static func grallers() -> AudioStreamWAV:
	var step := int(EIGHTH * SoundSynth.RATE)
	var total := 0
	for n in TUNE:
		total += n.y
	var out := PackedFloat32Array()
	out.resize(total * step)
	var reed := _reed()
	var at := 0
	for n in TUNE:
		if n.x > 0:
			_blow(out, at * step, n.y * step, n.x, 0.34, reed)
			_blow(out, at * step, n.y * step, third_below(n.x), 0.24, reed)
		at += n.y
	for k in total:
		if DRUM[k % BAR] > 0.0:
			_beat(out, k * step, DRUM[k % BAR])
	var w := SoundSynth._wav(SoundSynth._lowpass(out, 0.62))
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = out.size()
	return w


## Two steps down the scale of G.
static func third_below(note: int) -> int:
	var steps: Array[int] = []
	for k in range(note - 4, note):
		if posmod(k - 7, 12) in [0, 2, 4, 5, 7, 9, 11]:
			steps.append(k)
	return steps[-2]


## One period of the reed, so that a note is a lookup and not nine sines.
static func _reed() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(TABLE)
	for i in TABLE:
		for h in REED.size():
			out[i] += REED[h] * sin(TAU * (h + 1) * i / TABLE + h * 0.7) * 0.3
	return out


static func _blow(
	out: PackedFloat32Array, from: int, span: int, note: int, loud: float, reed: PackedFloat32Array
) -> void:
	var pitch := 440.0 * pow(2.0, (note - 69) / 12.0)
	var phase := 0.0
	for i in span:
		var t := float(i) / SoundSynth.RATE
		# it speaks from a little under the note, and shakes once it is held
		var bend := 1.0 - 0.03 * exp(-t * 55.0) + 0.006 * sin(t * 38.0) * minf(t * 4.0, 1.0)
		phase += pitch * bend * TABLE / SoundSynth.RATE
		var env := minf(t * 90.0, 1.0) * minf((span - i) / (SoundSynth.RATE * 0.022), 1.0)
		out[from + i] += reed[int(phase) % TABLE] * env * loud


static func _beat(out: PackedFloat32Array, from: int, hard: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + from
	for i in mini(int(0.16 * SoundSynth.RATE), out.size() - from):
		var t := float(i) / SoundSynth.RATE
		var skin := sin(TAU * (150.0 * t - 190.0 * t * t)) * exp(-t * 24.0)
		var snare := rng.randf_range(-1.0, 1.0) * exp(-t * 46.0) * 0.4
		out[from + i] += (skin + snare) * hard * 0.75
