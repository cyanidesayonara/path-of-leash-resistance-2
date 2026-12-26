class_name GatSynth
extends RefCounted
## El Gat's voice (docs/specs/bosses.md, What it sounds like): a cat's, out
## of a ton of bronze, so everything he says rings a little. Made from a fixed
## seed as BossSynth's are, each warning as long as what it warns of.

const RATE := SoundSynth.RATE
const YOWL_TIME := 1.6  # s
const CLANG_TIME := 1.4  # s
const BONG_TIME := 2.2  # s
const LAND_TIME := 0.6  # s
const PAD_TIME := 0.26  # s
const GRUMBLE_TIME := 1.1  # s
const MRRP_TIME := 0.5  # s
const PURR_TIME := 2.6  # s
## A cast bell's partials: how high over its note, how loud, how fast gone.
const BELL: Array[Vector3] = [
	Vector3(0.5, 0.6, 1.6),
	Vector3(1.0, 1.0, 2.2),
	Vector3(1.19, 0.6, 3.0),
	Vector3(1.5, 0.35, 3.6),
	Vector3(2.0, 0.5, 4.5),
	Vector3(2.74, 0.3, 7.0),
	Vector3(4.07, 0.2, 11.0),
]


## He has been asked to stand still since 1987, and now this.
static func yowl() -> AudioStreamWAV:
	var out := BossSynth._empty(YOWL_TIME)
	var phase := 0.0
	for i in out.size():
		var u := float(i) / out.size()
		var up := sin(PI * minf(1.0, u * 1.35))
		phase += TAU * (150.0 + 175.0 * up + 6.0 * sin(TAU * 7.0 * u)) / RATE
		var open := 0.35 + 0.65 * sin(PI * u)
		out[i] = _throat(phase, open) * sin(PI * pow(u, 0.7))
	return SoundSynth._wav(_ring(out, 0.35))


## Low in his chest, and rising while the paw does.
static func growl() -> AudioStreamWAV:
	var out := BossSynth._empty(GatSim.SWAT_TIME)
	var rng := BossSynth._rng(121)
	var phase := 0.0
	var rough := 0.0
	for i in out.size():
		var u := float(i) / out.size()
		rough = lerpf(rough, rng.randf_range(-1.0, 1.0), 0.02)
		phase += TAU * (62.0 + 70.0 * u * u + 90.0 * rough) / RATE
		out[i] = _throat(phase, 0.3 + 0.7 * u) * (0.25 + 0.75 * u) * minf(1.0, (1.0 - u) * 30.0)
	return SoundSynth._wav(out)


## A bronze paw on stone.
static func clang() -> AudioStreamWAV:
	return _bell(CLANG_TIME, 392.0, 0.35, 122)


## All of him, on a palm.
static func bong() -> AudioStreamWAV:
	return _bell(BONG_TIME, 98.0, 0.8, 123)


static func land() -> AudioStreamWAV:
	return BossSynth._thud(LAND_TIME, 58.0, 0.7, 124, 196.0)


static func pad() -> AudioStreamWAV:
	return BossSynth._thud(PAD_TIME, 70.0, 0.15, 125, 294.0)


## The tail, from side to side, and quicker.
static func lash() -> AudioStreamWAV:
	return BossSynth._air(
		GatSim.WARN_TIME,
		126,
		func(u: float) -> float:
			return (0.2 + 0.8 * pow(absf(sin(TAU * 1.5 * u * (0.6 + u))), 2.0)) * (0.35 + 0.65 * u)
	)


static func sweep() -> AudioStreamWAV:
	return BossSynth._air(
		GatSim.SWEEP_TIME, 127, func(u: float) -> float: return sin(PI * pow(u, 0.6))
	)


## What a cat says to a pigeon through a window, until he has landed on it.
static func chatter() -> AudioStreamWAV:
	var time := GatSim.CROUCH_TIME + GatSim.LEAP_TIME
	var out := BossSynth._empty(time)
	var leaps := GatSim.CROUCH_TIME / time
	var beat := 0.0
	var phase := 0.0
	for i in out.size():
		var u := float(i) / out.size()
		if u < leaps:
			var v := u / leaps
			beat = fmod(beat + lerpf(7.0, 17.0, v) / RATE, 1.0)
			phase += TAU * (330.0 + 60.0 * v - 70.0 * beat) / RATE
			out[i] = _throat(phase, 0.8) * exp(-beat * 6.0) * (0.45 + 0.55 * v)
		else:
			var w := (u - leaps) / (1.0 - leaps)
			phase += TAU * lerpf(420.0, 210.0, w) / RATE
			out[i] = _throat(phase, 1.0) * sin(PI * minf(1.0, w + 0.25)) * 0.9
	return SoundSynth._wav(out)


## Nobody appreciates him.
static func grumble() -> AudioStreamWAV:
	var out := BossSynth._empty(GRUMBLE_TIME)
	var phase := 0.0
	for i in out.size():
		var u := float(i) / out.size()
		var word := absf(sin(PI * u * 3.0))
		phase += TAU * (118.0 - 34.0 * u + 22.0 * word) / RATE
		out[i] = _throat(phase, 0.2 + 0.4 * word) * word * minf(1.0, (1.0 - u) * 8.0)
	return SoundSynth._wav(out)


## A question, from a cat who had not meant to ask one.
static func mrrp() -> AudioStreamWAV:
	var out := BossSynth._empty(MRRP_TIME)
	var phase := 0.0
	for i in out.size():
		var u := float(i) / out.size()
		phase += TAU * lerpf(170.0, 390.0, u * u) / RATE
		var roll := 0.55 + 0.45 * sin(TAU * 26.0 * u * MRRP_TIME) if u < 0.6 else 1.0
		out[i] = _throat(phase, 0.3 + 0.5 * u) * roll * sin(PI * pow(u, 0.8))
	return SoundSynth._wav(_ring(out, 0.2))


## In, and out, and not to be mentioned to anybody.
static func purr() -> AudioStreamWAV:
	var out := BossSynth._empty(PURR_TIME)
	var rng := BossSynth._rng(128)
	var low := 0.0
	var beat := 0.0
	for i in out.size():
		var u := float(i) / out.size()
		var breath := 0.55 + 0.45 * sin(TAU * 2.0 * u - PI * 0.5)
		beat = fmod(beat + (23.0 + 3.0 * breath) / RATE, 1.0)
		low += 0.12 * (rng.randf_range(-1.0, 1.0) - low)
		var puff := exp(-beat * 5.0)
		out[i] = (sin(TAU * 2.6 * beat) * 0.7 + low * 2.0) * puff * breath
		out[i] *= minf(1.0, minf(u, 1.0 - u) * 8.0)
	return SoundSynth._wav(_ring(out, 0.12))


## A cat's throat at `phase`, `open` 0 (mouth shut) to 1.
static func _throat(phase: float, open: float) -> float:
	var out := sin(phase + 0.6 * sin(phase)) * 0.8
	out += sin(2.0 * phase) * 0.55 * open + sin(3.0 * phase) * 0.5 * open * open
	return tanh(1.8 * (out + sin(5.0 * phase) * 0.25 * open * open))


static func _bell(time: float, note: float, dirt: float, salt: int) -> AudioStreamWAV:
	var out := BossSynth._empty(time)
	var rng := BossSynth._rng(salt)
	for i in out.size():
		var t := float(i) / RATE
		var acc := rng.randf_range(-1.0, 1.0) * exp(-t * 45.0) * dirt
		for part in BELL:
			acc += sin(TAU * note * part.x * t) * part.y * exp(-t * part.z)
		out[i] = acc * minf(1.0, t * 900.0) * minf(1.0, (time - t) * 12.0)
	return SoundSynth._wav(out)


## `src` heard from inside a bell: `much` of it comes back off the bronze.
static func _ring(src: PackedFloat32Array, much: float) -> PackedFloat32Array:
	var out := src.duplicate()
	for back: float in [0.0071, 0.0113, 0.0173]:
		var late := int(back * RATE)
		for i in range(late, out.size()):
			out[i] += out[i - late] * much
	var fade := int(0.03 * RATE)
	for i in fade:
		out[out.size() - 1 - i] *= float(i) / fade
	return out
