class_name SlidePose
extends RefCounted
## A human on a wet street in smooth soles (docs/specs/chases.md): nothing
## holds still. Feet that run on the spot, a split that nearly gets away, a leg
## that shoots up with an arm going round, a lean through the corners; and in
## between, the phone. One beat after another, sooner the faster they go.
## Drawing only: HumanBody asks it for feet, hips and the phone hand.

enum Beat { SCROLL, SCRAMBLE, SPLIT, KICK }

const ORDER: Array[Beat] = [
	Beat.SCRAMBLE, Beat.SPLIT, Beat.SCROLL, Beat.KICK, Beat.SCRAMBLE, Beat.SPLIT, Beat.KICK
]
const TIMES: Array[float] = [0.8, 0.9, 1.15, 1.0]  # s, by Beat
const SLOW := 1.8  # m/s: under it they only scramble
const FAST := 5.5  # m/s: everything goes at its wildest
const RUN_HZ := 3.3  # steps on the spot
const FEET := 24.0  # 1/s, how fast a foot gets where it is going
const BODY := 11.0  # 1/s
const TURN_FULL := 2.2  # rad/s
const FLOOR := 0.075  # m, an ankle over the ground
const READS := Vector3(-0.06, 1.02, -0.36)  # the phone, being read
const WAVES := Vector3(-0.5, 1.24, -0.1)  # and where the arm goes for balance

var beat := Beat.SCRAMBLE
## Left and right ankle in the body's frame, and how each shoe is pitched.
var feet: Array[Vector3] = [Vector3(-0.12, FLOOR, 0.0), Vector3(0.12, FLOOR, 0.0)]
var toes := PackedFloat32Array([0.0, 0.0])
var lean := 0.1  # rad back
var roll := 0.0
var yaw := 0.0  # the whole body, off the way it is going
var drop := 0.1  # m the hips are down
var fright := 0.0  # 0-1: eyes off the phone, mouth open
var phone := READS
var _t := 0.0
var _at := 0.0
var _count := 0
var _carve := 0.0


func step(dt: float, speed: float, turn: float) -> void:
	var hurry := clampf(speed / FAST, 0.0, 1.0)
	_t += dt
	_at += dt * lerpf(0.85, 1.25, hurry) / TIMES[beat]
	if _at >= 1.0:
		_at = 0.0
		_count += 1
		beat = ORDER[_count % ORDER.size()] if speed > SLOW else Beat.SCRAMBLE
	var k := 1.0 - exp(-BODY * dt)
	_carve = lerpf(_carve, clampf(turn / TURN_FULL, -1.0, 1.0), k)
	var want_lean := 0.12
	var want_drop := 0.1
	var want_fright := 0.0
	var hand := READS
	var side := 1.0 if _count % 2 == 0 else -1.0  # which leg it is this time
	var swell := pow(sin(PI * _at), 0.75)
	var goal: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var tip := PackedFloat32Array([0.0, 0.0])
	match beat:
		Beat.SCROLL:  # knees knocking, one shoe creeping past the other
			want_lean = 0.24
			for i in 2:
				var s := i * 2.0 - 1.0
				var creep := 0.16 * sin(_t * 4.6 + i * PI)
				goal[i] = Vector3(s * (0.13 + 0.05 * sin(_t * 9.0)), FLOOR, -0.2 + creep)
		Beat.SCRAMBLE:  # running, and getting nowhere
			want_lean = -0.16 + 0.1 * sin(_t * 8.0)
			want_drop = 0.09 + 0.03 * sin(_t * TAU * RUN_HZ * 2.0)
			want_fright = 0.75
			hand = READS.lerp(WAVES, 0.4 + 0.3 * sin(_t * 12.0))
			for i in 2:
				var a := _t * TAU * RUN_HZ + i * PI
				goal[i] = Vector3((i * 2.0 - 1.0) * 0.13, 0.0, 0.3 * cos(a))
				goal[i].y = FLOOR + 0.17 * maxf(-sin(a), 0.0)
				tip[i] = -0.5 * maxf(-sin(a), 0.0)
		Beat.SPLIT:  # the shoes part company, and are fetched back
			want_drop = 0.1 + 0.25 * swell
			want_fright = swell
			hand = READS.lerp(WAVES + Vector3.UP * 0.12, swell)
			for i in 2:
				var s := i * 2.0 - 1.0
				var fore := -side * s * 0.36 * swell
				goal[i] = Vector3(s * (0.12 + 0.24 * swell), FLOOR, -0.06 + fore)
				tip[i] = 0.3 * swell * signf(-fore)
		Beat.KICK:  # one leg up in front, the other arm round and round
			want_lean = 0.16 + 0.38 * swell
			want_fright = swell
			var a := _t * 15.0
			hand = READS.lerp(WAVES + Vector3(0.0, sin(a), cos(a)) * 0.25, swell)
			for i in 2:
				var s := i * 2.0 - 1.0
				if s == side:
					goal[i] = Vector3(s * 0.13, FLOOR + 0.42 * swell, -0.12 - 0.42 * swell)
					tip[i] = 0.75 * swell
				else:
					goal[i] = Vector3(s * 0.08 + 0.03 * sin(_t * 21.0), FLOOR, -0.14)
	# through a corner: the outside leg out, the body into it
	var bend := absf(_carve)
	for i in 2:
		var s := i * 2.0 - 1.0
		var outer := maxf(s * signf(_carve), 0.0)
		var brace := Vector3(s * (0.12 + 0.26 * outer), FLOOR, -0.1 - 0.14 * outer)
		goal[i] = goal[i].lerp(brace, bend * 0.75)
		feet[i] = feet[i].lerp(goal[i], 1.0 - exp(-FEET * dt))
		toes[i] = lerpf(toes[i], tip[i], 1.0 - exp(-FEET * dt))
	var shaky := lerpf(0.5, 1.0, hurry)
	var teeter := 0.1 * sin(_t * 6.7) + 0.07 * sin(_t * 10.9 + 1.0)
	roll = lerpf(roll, teeter * shaky + 0.3 * _carve, k)
	yaw = lerpf(yaw, (0.26 * sin(_t * 2.9) + 0.1 * sin(_t * 7.3)) * shaky + 0.35 * _carve, k)
	lean = lerpf(lean, want_lean + 0.05 * sin(_t * 9.3) * shaky, k)
	drop = lerpf(drop, want_drop + 0.06 * bend, k)
	fright = lerpf(fright, maxf(want_fright, bend * 0.8), k)
	phone = phone.lerp(hand, k)
