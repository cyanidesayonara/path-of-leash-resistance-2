class_name StreetSynth
extends RefCounted
## What the street's surprises (Surprises) and the big-heads (CapgrosView)
## sound like: swifts, a football, a soap bubble, a sheet landing, a cardboard
## head. Made once each, from a fixed seed.

static var _made: Dictionary[String, AudioStreamWAV] = {}


static func of(sound: String) -> AudioStreamWAV:
	if not _made.has(sound):
		var out := PackedFloat32Array()
		match sound:
			"swifts":
				out = _swifts()
			"ball":
				out = _thump(0.16, 210.0, 90.0)
			"pop":
				out = _thump(0.05, 900.0, 1700.0)
			"flump":
				out = _hush(0.35)
			"bonk":
				out = _bonk()
			"rattle":
				out = _rattle()
			"whistle":
				out = _whistle()
		_made[sound] = SoundSynth._wav(out)
	return _made[sound]


## Four of them, each a thin falling trill, one after another.
static func _swifts() -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED
	var out := PackedFloat32Array()
	out.resize(int(2.2 * SoundSynth.RATE))
	for k in 5:
		var from := int((0.1 + k * 0.34 + rng.randf() * 0.1) * SoundSynth.RATE)
		var span := int(rng.randf_range(0.45, 0.6) * SoundSynth.RATE)
		var high := rng.randf_range(4900.0, 5600.0)
		var turn := 0.0
		for i in span:
			var u := i / float(span)
			var trill := 0.5 + 0.5 * sin(u * span / SoundSynth.RATE * TAU * 34.0)
			turn += TAU * (high * (1.0 - 0.22 * u) + 260.0 * trill) / SoundSynth.RATE
			if from + i < out.size():
				out[from + i] += sin(turn) * (0.35 + 0.65 * trill) * sin(PI * u) * (0.5 + 0.1 * k)
	return out


## Two fingers in the mouth: up, and up again.
static func _whistle() -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + 7
	var out := PackedFloat32Array()
	out.resize(int(0.75 * SoundSynth.RATE))
	for k in 2:
		var from := int(0.33 * k * SoundSynth.RATE)
		var span := int((0.24 + 0.12 * k) * SoundSynth.RATE)
		var turn := 0.0
		for i in span:
			var u := i / float(span)
			turn += TAU * (1750.0 + 1150.0 * u * u) / SoundSynth.RATE
			var loud := minf(1.0, u * 14.0) * minf(1.0, (1.0 - u) * 7.0)
			out[from + i] = (sin(turn) + rng.randf_range(-0.1, 0.1)) * loud * 0.6
	return out


## A knuckle on a big hollow cardboard head, and the head coming to rest.
static func _bonk() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(0.7 * SoundSynth.RATE))
	for knock in 4:
		var from := int(0.13 * knock * SoundSynth.RATE)
		var loud := pow(0.5, knock)
		for i in range(from, out.size()):
			var t := (i - from) / float(SoundSynth.RATE)
			var hollow := sin(TAU * 196.0 * t) + 0.55 * sin(TAU * 311.0 * t) * exp(-t * 20.0)
			out[i] += 0.6 * loud * hollow * exp(-t * 17.0)
	return out


## Straw shaken three times.
static func _rattle() -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED
	var out := PackedFloat32Array()
	out.resize(int(0.6 * SoundSynth.RATE))
	for i in out.size():
		var u := fposmod(3.0 * i / float(out.size()), 1.0)
		out[i] = rng.randf_range(-1.0, 1.0) * pow(1.0 - u, 3.0) * 0.7
	return SoundSynth._lowpass(out, 0.45)


static func _thump(time: float, high: float, low: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(time * SoundSynth.RATE))
	var turn := 0.0
	for i in out.size():
		var u := i / float(out.size())
		turn += TAU * lerpf(high, low, u) / SoundSynth.RATE
		out[i] = sin(turn) * pow(1.0 - u, 2.0)
	return out


static func _hush(time: float) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED
	var out := PackedFloat32Array()
	out.resize(int(time * SoundSynth.RATE))
	for i in out.size():
		out[i] = rng.randf_range(-1.0, 1.0) * sin(PI * i / out.size())
	return SoundSynth._lowpass(out, 0.12)
