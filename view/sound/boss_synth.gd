class_name BossSynth
extends RefCounted
## The bosses' voices (docs/specs/bosses.md, What it sounds like), made from
## a fixed seed as SoundSynth's are. Each attack has a warning of its own, as
## long as the attack's, so a fight can be heard as well as read.

const RATE := SoundSynth.RATE
const CRY_TIME := 1.1  # s
const THUMP_TIME := 0.4  # s
const SQUAWK_TIME := 0.45  # s
const FLAP_TIME := 0.24  # s
const SPLASH_TIME := 0.9  # s
const COO_TIME := 0.7  # s
const PANT_TIME := 1.5  # s
const STEP_TIME := 0.3  # s
const CRASH_TIME := 1.1  # s
const CREAK_TIME := 0.9  # s
const ASK_TIME := 0.9  # s
const ASK_NOTES: Array[float] = [440.0, 554.37, 659.26]
const DIZZY_TIME := 1.2  # s
const TUNE_BEATS := 24  # eight bars of three
## Two turns of the dance, so tune and dancers come round together.
const TUNE_TIME := 2.0 * TAU / GegantBossSim.DANCE_OMEGA
## The dance's melody, a note a beat in semitones from A4; -99 holds.
const TUNE: Array[int] = [
	0, 4, 7, 9, 7, 4, 2, 5, 9, 7, -99, -99, 7, 11, 14, 12, 11, 9, 7, 5, 2, 0, -99, -99
]
const TUNE_BASS: Array[int] = [-24, -19, -24, -17, -17, -19, -17, -24]


## A gull's laugh: six notes that jump up and fall, the last ones tired.
static func cry() -> AudioStreamWAV:
	var out := _empty(CRY_TIME)
	var phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var u := fmod(t / CRY_TIME * 6.0, 1.0)
		var k := floorf(t / CRY_TIME * 6.0)
		var pitch := (1500.0 - 90.0 * k) * (0.62 + 0.38 * sin(PI * minf(1.0, u * 1.25)))
		phase += TAU * pitch / RATE
		var env := sin(PI * u) * (1.0 - 0.1 * k)
		out[i] = tanh(2.4 * (sin(phase) + 0.5 * sin(2.0 * phase + 0.7 * sin(phase)))) * env
	return SoundSynth._wav(out)


## A whistle that falls as the ring fills, and swells: she is coming down.
static func mark() -> AudioStreamWAV:
	var time := GullSim.MARK_TIME + GullSim.DIVE_TIME
	var out := _empty(time)
	var rng := _rng(21)
	var phase := 0.0
	for i in out.size():
		var u := float(i) / out.size()
		phase += TAU * lerpf(1900.0, 620.0, u * u) / RATE
		var air := rng.randf_range(-1.0, 1.0) * u * u * 0.5
		out[i] = (sin(phase) * 0.6 + air) * (0.15 + 0.85 * u) * minf(1.0, (1.0 - u) * 40.0)
	return SoundSynth._wav(out)


## Something heavy on sand.
static func thump() -> AudioStreamWAV:
	return _thud(THUMP_TIME, 78.0, 0.5, 22)


static func squawk() -> AudioStreamWAV:
	var out := _empty(SQUAWK_TIME)
	var rng := _rng(23)
	var phase := 0.0
	for i in out.size():
		var u := float(i) / out.size()
		phase += TAU * lerpf(980.0, 420.0, u) * (1.0 + 0.1 * sin(TAU * 38.0 * u)) / RATE
		var rasp := rng.randf_range(0.4, 1.0)
		out[i] = tanh(3.0 * sin(phase)) * rasp * pow(1.0 - u, 1.3) * minf(1.0, u * 30.0)
	return SoundSynth._wav(out)


## A breath drawn in, rising: the wings go up.
static func inhale() -> AudioStreamWAV:
	return _air(GullSim.WARN_TIME, 24, func(u: float) -> float: return u * u)


## Three beats of big wings, for as long as the wind blows.
static func gust() -> AudioStreamWAV:
	return _air(
		GullSim.BEAT_TIME,
		25,
		func(u: float) -> float:
			var beat := fmod(u * 6.0, 1.0)
			return (0.35 + 0.65 * exp(-beat * 4.0)) * minf(1.0, (1.0 - u) * 6.0)
	)


static func flap() -> AudioStreamWAV:
	return _air(FLAP_TIME, 26, func(u: float) -> float: return exp(-u * 6.0) * minf(1.0, u * 25.0))


## Out of breath, in and out.
static func pant() -> AudioStreamWAV:
	return _air(
		PANT_TIME, 27, func(u: float) -> float: return pow(absf(sin(u * TAU * 2.0)), 3.0) * 0.8
	)


## Your human, in the sea.
static func splash() -> AudioStreamWAV:
	var out := _empty(SPLASH_TIME)
	var rng := _rng(28)
	var low := 0.0
	for i in out.size():
		var u := float(i) / out.size()
		var n := rng.randf_range(-1.0, 1.0)
		low += 0.5 * (1.0 - u * 0.85) * (n - low)
		var drops := rng.randf_range(-1.0, 1.0) if rng.randf() < 0.02 * u else 0.0
		out[i] = low * exp(-u * 4.5) + drops * (1.0 - u) * 0.5
	return SoundSynth._wav(out)


## A low, private sound: she has thought about it.
static func content() -> AudioStreamWAV:
	var out := _empty(COO_TIME)
	var phase := 0.0
	for i in out.size():
		var u := float(i) / out.size()
		phase += TAU * (310.0 + 55.0 * sin(PI * u)) * (1.0 + 0.03 * sin(TAU * 11.0 * u)) / RATE
		out[i] = (sin(phase) + 0.25 * sin(3.0 * phase)) * sin(PI * u)
	return SoundSynth._wav(out)


## A wooden frame coming down on a flagstone.
static func step() -> AudioStreamWAV:
	return _thud(STEP_TIME, 92.0, 0.2, 31, 410.0)


## Papier-mache, four meters of it, face down.
static func crash() -> AudioStreamWAV:
	var out := _empty(CRASH_TIME)
	var rng := _rng(32)
	var low := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var acc := 0.0
		# he lands, his head lands, his crown rolls
		for hit: Vector2 in [Vector2(0.0, 1.0), Vector2(0.16, 0.6), Vector2(0.42, 0.25)]:
			var lt := t - hit.x
			if lt >= 0.0:
				acc += sin(TAU * 74.0 * lt) * exp(-lt * 12.0) * hit.y
				acc += sin(TAU * 263.0 * lt) * exp(-lt * 20.0) * hit.y * 0.5
				acc += rng.randf_range(-1.0, 1.0) * exp(-lt * 16.0) * hit.y * 0.6
		low += 0.45 * (acc - low)
		out[i] = low
	return SoundSynth._wav(out)


## A blast on the gralla, the Festa's shawm, held while the lane fills.
static func gralla() -> AudioStreamWAV:
	var time := GegantBossSim.AIM_TIME
	var out := _empty(time)
	var phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var pitch := 440.0 if t < 0.16 else 659.26
		phase = fmod(phase + pitch * (1.0 + 0.012 * sin(TAU * 6.0 * t)) / RATE, 1.0)
		out[i] = _reed(phase) * minf(1.0, t * 60.0) * minf(1.0, (time - t) * 18.0)
	return SoundSynth._wav(SoundSynth._lowpass(out, 0.5))


## A frame wound up tight, rising to the twirl.
static func wind_up() -> AudioStreamWAV:
	return _ratchet(GegantBossSim.WARN_TIME, 14.0, 46.0, 33)


## The same frame, bending slowly.
static func creak() -> AudioStreamWAV:
	return _ratchet(CREAK_TIME, 38.0, 17.0, 34)


## The robe, round and round.
static func twirl() -> AudioStreamWAV:
	var turns := GegantBossSim.TWIRL_TIME * GegantBossSim.TWIRL_OMEGA / TAU
	return _air(
		GegantBossSim.TWIRL_TIME,
		35,
		func(u: float) -> float:
			var round_him := 0.5 + 0.5 * sin(TAU * turns * u)
			return (0.25 + 0.75 * round_him * round_him) * minf(1.0, (1.0 - u) * 5.0)
	)


## Birds, or stars, whichever he sees.
static func dizzy() -> AudioStreamWAV:
	var out := _empty(DIZZY_TIME)
	var phase := 0.0
	for i in out.size():
		var u := float(i) / out.size()
		phase += TAU * (880.0 - 260.0 * u + 130.0 * sin(TAU * 4.0 * u)) / RATE
		out[i] = sin(phase) * (1.0 - u) * minf(1.0, u * 20.0)
	return SoundSynth._wav(out)


## May I: three polite notes, the last one held.
static func ask() -> AudioStreamWAV:
	var out := _empty(ASK_TIME)
	var phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var k := mini(2, floori(t / 0.2))
		var lt := t - 0.2 * k
		phase = fmod(phase + ASK_NOTES[k] / RATE, 1.0)
		out[i] = _reed(phase) * minf(1.0, lt * 80.0) * exp(-lt * (3.0 if k == 2 else 6.0))
	return SoundSynth._wav(SoundSynth._lowpass(out, 0.4))


## The dance: a waltz on the gralla, a drum on the one, looped to his turns.
static func tune() -> AudioStreamWAV:
	var out := _empty(TUNE_TIME)
	var beat := TUNE_TIME / TUNE_BEATS
	var rng := _rng(36)
	var phase := 0.0
	var low := 0.0
	var held := 0
	for i in out.size():
		var t := float(i) / RATE
		var b := mini(TUNE_BEATS - 1, floori(t / beat))
		var lt := t - b * beat
		held = TUNE[b] if TUNE[b] > -99 else held
		var fresh := TUNE[b] > -99
		phase = fmod(phase + 440.0 * pow(2.0, held / 12.0) / RATE, 1.0)
		var env := minf(1.0, lt * 70.0) * (1.0 - 0.45 * lt / beat) if fresh else 0.5
		# let the last beat go, so the loop has no click
		env *= minf(1.0, (TUNE_TIME - t) * 25.0)
		@warning_ignore("integer_division")
		var root := 440.0 * pow(2.0, TUNE_BASS[b / 3] / 12.0)
		var first := b % 3 == 0
		low = sin(TAU * root * (1.0 if first else 3.0) * lt) * exp(-lt * (9.0 if first else 22.0))
		var drum := rng.randf_range(-1.0, 1.0) * exp(-lt * (30.0 if first else 90.0)) * 0.3
		out[i] = _reed(phase) * env * 0.42 + low * 0.7 + drum
	var w := SoundSynth._wav(SoundSynth._lowpass(out, 0.45))
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = out.size()
	return w


## A double reed's buzz from a phase of 0 to 1.
static func _reed(phase: float) -> float:
	var saw := 2.0 * phase - 1.0
	return tanh(2.2 * (saw + 0.55 * sin(TAU * 3.0 * phase)))


## A thud at `pitch`, falling, with `dirt` over it and a knock at `wood`.
static func _thud(time: float, pitch: float, dirt: float, salt: int, wood := 0.0) -> AudioStreamWAV:
	var out := _empty(time)
	var rng := _rng(salt)
	var phase := 0.0
	var low := 0.0
	for i in out.size():
		var t := float(i) / RATE
		phase += TAU * pitch * (1.0 - 0.45 * t / time) / RATE
		low += 0.2 * (rng.randf_range(-1.0, 1.0) - low)
		out[i] = sin(phase) * exp(-t * 14.0) + low * dirt * 4.0 * exp(-t * 18.0)
		if wood > 0.0:
			out[i] += sin(TAU * wood * t) * exp(-t * 60.0) * 0.6
	return SoundSynth._wav(out)


## Clicks whose rate slides from `from` to `to` a second.
static func _ratchet(time: float, from: float, to: float, salt: int) -> AudioStreamWAV:
	var out := _empty(time)
	var rng := _rng(salt)
	var phase := 0.0
	var tone := 700.0
	for i in out.size():
		var u := float(i) / out.size()
		phase += lerpf(from, to, u) / RATE
		if phase >= 1.0:
			phase -= 1.0
			tone = rng.randf_range(560.0, 860.0)
		var lt := phase / lerpf(from, to, u)
		out[i] = sin(TAU * tone * lt) * exp(-lt * 160.0) * (0.5 + 0.5 * sin(PI * u))
	return SoundSynth._wav(out)


## Moving air, as loud as `shape` says through its time (0 to 1).
static func _air(time: float, salt: int, shape: Callable) -> AudioStreamWAV:
	var out := _empty(time)
	var rng := _rng(salt)
	var low := 0.0
	for i in out.size():
		var env: float = shape.call(float(i) / out.size())
		low += (0.08 + 0.22 * env) * (rng.randf_range(-1.0, 1.0) - low)
		out[i] = low * env
	return SoundSynth._wav(out)


static func _empty(time: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(time * RATE))
	return out


static func _rng(salt: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = SoundSynth.SEED + salt
	return rng
