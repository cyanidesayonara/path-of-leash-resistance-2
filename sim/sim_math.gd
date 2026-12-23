class_name SimMath
extends RefCounted
## Trigonometry and exp that give the same bits on every platform
## (docs/specs/determinism.md). The C library's sin, cos, atan2 and exp
## round differently on Windows and Linux in the last bit, so a replay drifts
## apart; these use only + - * / and floor, which IEEE 754 makes exact
## everywhere. The polynomials and constants are fdlibm's, in double
## precision. Everything under sim/ calls these, never the built-ins
## (tools/check.py determinism). In here too a call names the class: GDScript
## takes a bare `atan2(` for its own built-in, the C library's, even beside a
## function of that name.

## 2^-28 and 2^66, from integers: exact. A float literal is not always:
## Godot reads one to within an ulp, so the constants below are written as
## an integer over a power of two, which it folds exactly, each with its
## decimal beside it.
const TWO_M28 := 1.0 / 268435456.0
const TWO_66 := 4294967296.0 * 4294967296.0 * 4.0
## exp() clamps its argument here: past it the result over- or underflows.
const EXP_LIMIT := 700.0

## pi/2 in three parts (Cody-Waite): the first two have 33 bits, so n times
## either is exact for any n under 2^20.
const PIO2_1 := 1686629713 / float(1 << 30)  # 1.57079632673412561417e+00
const PIO2_2 := 2242054355 / float(1 << 62) / float(1 << 3)  # 6.07710050630396597660e-11
const PIO2_2T := 5376105825661043 / float(1 << 62) / float(1 << 59)  # 2.02226624879595063154e-21
const INV_PIO2 := 5734161139222659 / float(1 << 53)  # 2/pi, 6.36619772367581382433e-01
## pi - PI, 1.2246467991473531772e-16
const PI_LO := 4967757600021511 / float(1 << 62) / float(1 << 43)

const S1 := -6004799503160649 / float(1 << 55)  # -1.66666666666666324348e-01
const S2 := 2401919801261139 / float(1 << 58)  # 8.33333333332248946124e-03
const S3 := -7320136532976085 / float(1 << 62) / float(1 << 3)  # -1.98412698298579493134e-04
const S4 := 6506786730409597 / float(1 << 62) / float(1 << 9)  # 2.75573137070700676789e-06
const S5 := -7571127717829867 / float(1 << 62) / float(1 << 16)  # -2.50507602534068634195e-08
const S6 := 1537454791456095 / float(1 << 62) / float(1 << 21)  # 1.58969099521155010221e-10

const C1 := 1501199875790163 / float(1 << 55)  # 4.16666666666666019037e-02
const C2 := -6405119470031223 / float(1 << 62)  # -1.38888888888741095749e-03
const C3 := 457508533350745 / float(1 << 62) / float(1 << 2)  # 2.48015872894767294178e-05
const C4 := -5205429506036397 / float(1 << 62) / float(1 << 12)  # -2.75573143513906633035e-07
const C5 := 1261860039765105 / float(1 << 62) / float(1 << 17)  # 2.08757232129817482790e-09
const C6 := -1757820317994549 / float(1 << 62) / float(1 << 25)  # -1.13596475577881948265e-11

const ATAN_HI: Array[float] = [
	8352332796509007 / float(1 << 54),  # 4.63647609000806093515e-01
	884279719003555 / float(1 << 50),  # 7.85398163397448278999e-01
	8852218891597467 / float(1 << 53),  # 9.82793723247329054082e-01
	884279719003555 / float(1 << 49),  # 1.57079632679489655800e+00
]
const ATAN_LO: Array[float] = [
	3683087214424817 / float(1 << 62) / float(1 << 45),  # 2.26987774529616870924e-17
	4967757600021511 / float(1 << 62) / float(1 << 45),  # 3.06161699786838301793e-17
	4511882386918333 / float(1 << 62) / float(1 << 46),  # 1.39033110312309984516e-17
	4967757600021511 / float(1 << 62) / float(1 << 44),  # 6.12323399573676603587e-17
]
const AT0 := 6004799503160589 / float(1 << 54)  # 3.33333333333329318027e-01
const AT1 := -1801439850937073 / float(1 << 53)  # -1.99999999998764832476e-01
const AT2 := 5146970997949439 / float(1 << 55)  # 1.42857142725034663711e-01
const AT3 := -8006398829074033 / float(1 << 56)  # -1.11111104054623557880e-01
const AT4 := 3275337272528951 / float(1 << 55)  # 9.09088713343650656196e-02
const AT5 := -5542580929731181 / float(1 << 56)  # -7.69187620504482999495e-02
const AT6 := 4799809039908177 / float(1 << 56)  # 6.66107313738753120669e-02
const AT7 := -4203530284924621 / float(1 << 56)  # -5.83357013379057348645e-02
const AT8 := 7172437082246635 / float(1 << 57)  # 4.97687799461593236017e-02
const AT9 := -5264754476739631 / float(1 << 57)  # -3.65315727442169155270e-02
const AT10 := 4694068057790993 / float(1 << 58)  # 1.62858201153657823623e-02

const LN2_HI := 2977044471 / float(1 << 32)  # 6.93147180369123816490e-01
const LN2_LO := 3691024475790907 / float(1 << 62) / float(1 << 22)  # 1.90821492927058770002e-10
const INV_LN2 := 3248660424278399 / float(1 << 51)  # 1.44269504088896338700e+00
const P1 := 3002399751580319 / float(1 << 54)  # 1.66666666666666019037e-01
const P2 := -6405119469862291 / float(1 << 61)  # -2.77777777770155933842e-03
const P3 := 1220022702274443 / float(1 << 62) / float(1 << 2)  # 6.61375632143793436117e-05
const P4 := -7807914560613361 / float(1 << 62) / float(1 << 10)  # -1.65339022054652515390e-06
const P5 := 390835970239053 / float(1 << 62) / float(1 << 11)  # 4.13813679705723846039e-08


static func sin(x: float) -> float:
	var n := floorf(x * INV_PIO2 + 0.5)
	var r := _reduce(x, n)
	match posmod(int(n), 4):
		0:
			return _ksin(r)
		1:
			return _kcos(r)
		2:
			return -_ksin(r)
	return -_kcos(r)


static func cos(x: float) -> float:
	var n := floorf(x * INV_PIO2 + 0.5)
	var r := _reduce(x, n)
	match posmod(int(n), 4):
		0:
			return _kcos(r)
		1:
			return -_ksin(r)
		2:
			return -_kcos(r)
	return _ksin(r)


## atan2(y, x) in [-PI, PI], as the C library, signed zeros included: y of
## -0 with x negative or -0 is -PI, and the result has the sign of y.
static func atan2(y: float, x: float) -> float:
	if y == 0.0:
		var x_neg := x < 0.0 or (x == 0.0 and 1.0 / x < 0.0)
		if not x_neg:
			return y
		return -PI if 1.0 / y < 0.0 else PI
	if x == 0.0:
		return ATAN_HI[3] + ATAN_LO[3] if y > 0.0 else -(ATAN_HI[3] + ATAN_LO[3])
	var z := _atan(absf(y / x))
	if x > 0.0:
		return z if y > 0.0 else -z
	if y > 0.0:
		return PI - (z - PI_LO)
	return (z - PI_LO) - PI


static func exp(x: float) -> float:
	var v := clampf(x, -EXP_LIMIT, EXP_LIMIT)
	if absf(v) < TWO_M28:  # 1 + x is exact enough
		return 1.0 + v
	var k := floorf(v * INV_LN2 + 0.5)
	var hi := v - k * LN2_HI
	var lo := k * LN2_LO
	var r := hi - lo
	var t := r * r
	var c := r - t * (P1 + t * (P2 + t * (P3 + t * (P4 + t * P5))))
	var y := 1.0 - ((lo - (r * c) / (2.0 - c)) - hi)
	return y * _pow2(int(k))


## The angle of v from +x, as Vector2.angle().
static func angle(v: Vector2) -> float:
	return SimMath.atan2(v.y, v.x)


## The signed angle from a to b, as Vector2.angle_to().
static func angle_to(a: Vector2, b: Vector2) -> float:
	return turn(a.x, a.y, b.x, b.y)


## The signed angle from (ax, ay) to (bx, by), in (-PI, PI], in double
## precision: one atan2 of their cross and dot products, where the angle of
## each and their wrapped difference would take two.
static func turn(ax: float, ay: float, bx: float, by: float) -> float:
	return SimMath.atan2(ax * by - ay * bx, ax * bx + ay * by)


## v turned by `a` radians, as Vector2.rotated().
static func rotated(v: Vector2, a: float) -> Vector2:
	var s := SimMath.sin(a)
	var c := SimMath.cos(a)
	var x: float = v.x
	var y: float = v.y
	return Vector2(x * c - y * s, x * s + y * c)


## x - n * pi/2, for |x| up to about 1e6.
static func _reduce(x: float, n: float) -> float:
	return ((x - n * PIO2_1) - n * PIO2_2) - n * PIO2_2T


## sin on [-pi/4, pi/4].
static func _ksin(x: float) -> float:
	var z := x * x
	var v := z * x
	var r := S2 + z * (S3 + z * (S4 + z * (S5 + z * S6)))
	return x + v * (S1 + z * r)


## cos on [-pi/4, pi/4].
static func _kcos(x: float) -> float:
	var z := x * x
	var r := z * (C1 + z * (C2 + z * (C3 + z * (C4 + z * (C5 + z * C6)))))
	var hz := 0.5 * z
	var w := 1.0 - hz
	return w + (((1.0 - w) - hz) + z * r)


## atan of a non-negative x.
static func _atan(x: float) -> float:
	if x >= TWO_66:  # atan is pi/2 to the last bit
		return ATAN_HI[3] + ATAN_LO[3]
	var id := -1
	var t := x
	if x < 0.4375:
		if x < TWO_M28:
			return x
	elif x < 1.1875:
		if x < 0.6875:
			id = 0
			t = (2.0 * x - 1.0) / (2.0 + x)
		else:
			id = 1
			t = (x - 1.0) / (x + 1.0)
	elif x < 2.4375:
		id = 2
		t = (x - 1.5) / (1.0 + 1.5 * x)
	else:
		id = 3
		t = -1.0 / x
	var z := t * t
	var w := z * z
	var odd := z * (AT0 + w * (AT2 + w * (AT4 + w * (AT6 + w * (AT8 + w * AT10)))))
	var even := w * (AT1 + w * (AT3 + w * (AT5 + w * (AT7 + w * AT9))))
	if id < 0:
		return t - t * (odd + even)
	return ATAN_HI[id] - ((t * (odd + even) - ATAN_LO[id]) - t)


## 2^k exactly, by doubling or halving.
static func _pow2(k: int) -> float:
	var out := 1.0
	var step := 2.0 if k > 0 else 0.5
	for _i in absi(k):
		out *= step
	return out
