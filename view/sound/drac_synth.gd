class_name DracSynth
extends RefCounted
## El Drac heard (docs/specs/bosses.md, What it sounds like): he is a
## fountain made of broken crockery, so he gurgles, and he clinks. Made from
## a fixed seed as BossSynth's are, each warning as long as what it warns of.

const RATE := SoundSynth.RATE
const CLATTER_TIME := 1.5  # s
const SPLUTTER_TIME := 1.6  # s
const WHISTLE_TIME := 1.7  # s
const RASP_TIME := 0.7  # s
const TWANG_TIME := 1.1  # s
const PLATES_TIME := 1.2  # s
const TAP_TIME := 0.09  # s
const HUM_TIME := 1.3  # s
const BLOOP_TIME := 0.5  # s
const TRICKLE_TIME := 2.6  # s
## A glazed tile struck: how high over its note, how loud, how fast gone.
const TILE: Array[Vector3] = [
	Vector3(1.0, 1.0, 38.0), Vector3(2.32, 0.6, 55.0), Vector3(3.87, 0.45, 80.0)
]
## Nobody whistles like this who is not up to something: [note, from, to].
const TUNE: Array[Vector3] = [
	Vector3(1318.0, 0.0, 0.2),
	Vector3(1568.0, 0.24, 0.44),
	Vector3(1318.0, 0.48, 0.62),
	Vector3(1046.0, 0.66, 1.0),
]


## Every tile he has, shaken out straight.
static func clatter() -> AudioStreamWAV:
	return _crockery(
		CLATTER_TIME, 46, 131, func(u: float) -> float: return 0.35 + 0.65 * sin(PI * u)
	)


## His cheeks filling: bubbles, quicker and higher, until he lets go.
static func gurgle() -> AudioStreamWAV:
	var out := _bubbles(DracSim.AIM_TIME, 26, 132, 150.0, 520.0)
	for i in out.size():
		var u := float(i) / out.size()
		out[i] *= 0.4 + 0.6 * u
	return SoundSynth._wav(out)


static func spout() -> AudioStreamWAV:
	return BossSynth._air(
		DracSim.SPRAY_TIME,
		133,
		func(u: float) -> float: return minf(1.0, u * 14.0) * minf(1.0, (1.0 - u) * 5.0)
	)


## All of it straight back in his face.
static func splutter() -> AudioStreamWAV:
	var out := _bubbles(SPLUTTER_TIME, 30, 134, 420.0, 130.0)
	var rng := BossSynth._rng(135)
	var low := 0.0
	for i in out.size():
		var u := float(i) / out.size()
		low += 0.3 * (rng.randf_range(-1.0, 1.0) - low)
		var cough := pow(maxf(0.0, sin(TAU * 3.0 * u)), 3.0)
		out[i] = out[i] * 0.7 + low * 1.6 * cough * (1.0 - u)
	return SoundSynth._wav(out)


## I am a statue, and have been here since 1903.
static func whistle() -> AudioStreamWAV:
	var out := BossSynth._empty(WHISTLE_TIME)
	var rng := BossSynth._rng(136)
	var phase := 0.0
	for i in out.size():
		var u := float(i) / out.size()
		for note in TUNE:
			if u < note.y or u >= note.z:
				continue
			var v := (u - note.y) / (note.z - note.y)
			var bend := 1.0 + 0.012 * sin(TAU * 5.5 * u * WHISTLE_TIME) - 0.06 * exp(-v * 18.0)
			phase += TAU * note.x * bend / RATE
			var loud := minf(1.0, v * 12.0) * minf(1.0, (1.0 - v) * 5.0)
			out[i] = (sin(phase) + rng.randf_range(-0.09, 0.09)) * loud
	return SoundSynth._wav(out)


## Nose down, in and out, closer and closer together.
static func snuffle() -> AudioStreamWAV:
	return BossSynth._air(
		DracSim.SCENT_TIME,
		137,
		func(u: float) -> float:
			return pow(absf(sin(PI * u * (3.0 + 3.0 * u))), 1.5) * (0.4 + 0.6 * u)
	)


static func rasp() -> AudioStreamWAV:
	var out := BossSynth._empty(RASP_TIME)
	var beat := 0.0
	var phase := 0.0
	for i in out.size():
		var u := float(i) / out.size()
		beat = fmod(beat + lerpf(24.0, 58.0, u) / RATE, 1.0)
		phase += TAU * lerpf(190.0, 330.0, u) / RATE
		out[i] = tanh(3.0 * sin(phase)) * exp(-beat * 7.0) * sin(PI * pow(u, 0.6))
	return SoundSynth._wav(out)


## Pulled tight round a column, by himself.
static func twang() -> AudioStreamWAV:
	var out := BossSynth._empty(TWANG_TIME)
	var phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var left := exp(-t * 3.6)
		phase += TAU * (150.0 + 90.0 * left * sin(TAU * 11.0 * t)) / RATE
		out[i] = (sin(phase) + 0.5 * sin(2.0 * phase + 0.4) + 0.3 * sin(5.0 * phase)) * left
		out[i] *= minf(1.0, (TWANG_TIME - t) * 12.0)
	return SoundSynth._wav(out)


## Somebody has dropped the good plates.
static func plates() -> AudioStreamWAV:
	return _crockery(PLATES_TIME, 60, 138, func(u: float) -> float: return exp(-u * 4.0))


## One foot.
static func tap() -> AudioStreamWAV:
	return _crockery(TAP_TIME, 2, 139, func(_u: float) -> float: return 1.0)


## Up his column, and rather pleased about it.
static func hum() -> AudioStreamWAV:
	var out := BossSynth._empty(HUM_TIME)
	var phase := 0.0
	for i in out.size():
		var u := float(i) / out.size()
		var note := 196.0 if u < 0.35 else (247.0 if u < 0.6 else 294.0)
		phase += TAU * note * (1.0 + 0.01 * sin(TAU * 6.0 * u)) / RATE
		var word := sin(PI * fmod(u / 0.35 if u < 0.35 else (u - 0.35) / 0.65 * 1.6, 1.0))
		out[i] = (sin(phase) + 0.35 * sin(3.0 * phase) * word) * sqrt(maxf(0.0, word))
		out[i] *= minf(1.0, (1.0 - u) * 10.0)
	return SoundSynth._wav(out)


## Tile over plaster, all the way down.
static func slide() -> AudioStreamWAV:
	return _crockery(DracSim.SLIP_TIME, 40, 140, func(u: float) -> float: return minf(1.0, 0.3 + u))


## One bubble, with a question mark.
static func bloop() -> AudioStreamWAV:
	var out := BossSynth._empty(BLOOP_TIME)
	var phase := 0.0
	for i in out.size():
		var u := float(i) / out.size()
		phase += TAU * (180.0 + 460.0 * u * u) / RATE
		out[i] = sin(phase) * sin(PI * pow(u, 0.6))
	return SoundSynth._wav(out)


## A fountain, as he has been all along.
static func trickle() -> AudioStreamWAV:
	var out := _bubbles(TRICKLE_TIME, 70, 141, 700.0, 900.0)
	for i in out.size():
		var u := float(i) / out.size()
		out[i] *= minf(1.0, minf(u * 6.0, (1.0 - u) * 4.0))
	return SoundSynth._wav(out)


## `count` tiles knocked together, as loud as `shape` says over the time.
static func _crockery(time: float, count: int, salt: int, shape: Callable) -> AudioStreamWAV:
	var out := BossSynth._empty(time)
	var rng := BossSynth._rng(salt)
	for k in count:
		var u := (k + rng.randf()) / count
		var note := rng.randf_range(1400.0, 3600.0)
		var loud: float = shape.call(u)
		loud *= rng.randf_range(0.3, 1.0)
		var from := int(u * 0.92 * out.size())
		for i in mini(out.size() - from, int(0.12 * RATE)):
			var t := float(i) / RATE
			for part in TILE:
				out[from + i] += sin(TAU * note * part.x * t) * part.y * exp(-t * part.z) * loud
	var fade := int(0.01 * RATE)
	for i in fade:
		out[out.size() - 1 - i] *= float(i) / fade
	return SoundSynth._wav(out)


## `count` bubbles, from about `low` Hz to about `high` as they go on.
static func _bubbles(
	time: float, count: int, salt: int, low: float, high: float
) -> PackedFloat32Array:
	var out := BossSynth._empty(time)
	var rng := BossSynth._rng(salt)
	for k in count:
		var u := (k + rng.randf()) / count
		var note := lerpf(low, high, u) * rng.randf_range(0.7, 1.4)
		var span := rng.randf_range(0.05, 0.11)
		var from := int(u * maxf(0.0, time - span) * RATE)
		var phase := 0.0
		var loud := rng.randf_range(0.4, 1.0)
		for i in mini(int(span * RATE), out.size() - from):
			var v := float(i) / (span * RATE)
			phase += TAU * note * (1.0 + 0.9 * v * v) / RATE
			out[from + i] += sin(phase) * sin(PI * v) * loud
	return out
