extends TestCase
## SimMath (docs/specs/determinism.md): the C library's sin, cos, atan2 and
## exp to within a last bit, and the very same bits on every platform. CI's
## Linux run and a Windows run both hold TABLE_SHA256, so
## a platform that differs fails here, not in a drifting replay.

## sha256 of the doubles _table() makes, the same on Linux and in a browser.
const TABLE_SHA256 := "ea54c961ef039bcc6f924bb42ce614873620e2bd18e7a2b616febac288622817"
## fdlibm's constants as IEEE bits, most significant byte first, as fdlibm
## writes them. Godot reads a float literal only to within an ulp, and a
## last-bit slip in a polynomial coefficient almost never changes a rounded
## output, so the output table cannot see one: this can.
const CONSTANT_BITS: Dictionary[String, String] = {
	"PIO2_1": "3ff921fb54400000",
	"PIO2_2": "3dd0b4611a600000",
	"PIO2_2T": "3ba3198a2e037073",
	"INV_PIO2": "3fe45f306dc9c883",
	"PI_LO": "3ca1a62633145c07",
	"S1": "bfc5555555555549",
	"S2": "3f8111111110f8a6",
	"S3": "bf2a01a019c161d5",
	"S4": "3ec71de357b1fe7d",
	"S5": "be5ae5e68a2b9ceb",
	"S6": "3de5d93a5acfd57c",
	"C1": "3fa555555555554c",
	"C2": "bf56c16c16c15177",
	"C3": "3efa01a019cb1590",
	"C4": "be927e4f809c52ad",
	"C5": "3e21ee9ebdb4b1c4",
	"C6": "bda8fae9be8838d4",
	"AT0": "3fd555555555550d",
	"AT1": "bfc999999998ebc4",
	"AT2": "3fc24924920083ff",
	"AT3": "bfbc71c6fe231671",
	"AT4": "3fb745cdc54c206e",
	"AT5": "bfb3b0f2af749a6d",
	"AT6": "3fb10d66a0d03d51",
	"AT7": "bfadde2d52defd9a",
	"AT8": "3fa97b4b24760deb",
	"AT9": "bfa2b4442c6a6c2f",
	"AT10": "3f90ad3ae322da11",
	"LN2_HI": "3fe62e42fee00000",
	"LN2_LO": "3dea39ef35793c76",
	"INV_LN2": "3ff71547652b82fe",
	"P1": "3fc555555555553e",
	"P2": "bf66c16c16bebd93",
	"P3": "3f11566aaf25de2c",
	"P4": "bebbbd41c5d26bf1",
	"P5": "3e66376972bea4d0",
	"ATAN_HI[0]": "3fddac670561bb4f",
	"ATAN_HI[1]": "3fe921fb54442d18",
	"ATAN_HI[2]": "3fef730bd281f69b",
	"ATAN_HI[3]": "3ff921fb54442d18",
	"ATAN_LO[0]": "3c7a2b7f222f65e2",
	"ATAN_LO[1]": "3c81a62633145c07",
	"ATAN_LO[2]": "3c7007887af0cbbd",
	"ATAN_LO[3]": "3c91a62633145c07",
}
## How far SimMath may be from the C library: the last bit or two of a
## double near 1, which is how far the C libraries are from each other.
const ULPS := 1e-15


func test_the_same_bits_everywhere() -> void:
	var table := _table()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(table.to_byte_array())
	var got := ctx.finish().hex_encode()
	check_eq(got, TABLE_SHA256, "SimMath's bits on %s: %s" % [OS.get_name(), table])


func test_the_constants_are_fdlibms() -> void:
	var consts := (load("res://sim/sim_math.gd") as Script).get_script_constant_map()
	for key: String in CONSTANT_BITS:
		var at := key.find("[")
		var v: Variant
		if at < 0:
			v = consts.get(key)
		else:
			var arr: Array = consts.get(key.substr(0, at))
			v = arr[int(key.substr(at + 1, key.length() - at - 2))]
		if typeof(v) != TYPE_FLOAT:
			check(false, "%s is not a float constant" % key)
			continue
		var f: float = v
		var le := PackedFloat64Array([f]).to_byte_array()
		le.reverse()
		check_eq(le.hex_encode(), CONSTANT_BITS[key], key)


func test_close_to_the_c_library() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for _i in 20000:
		var x := rng.randf_range(-200.0, 200.0)
		var y := rng.randf_range(-3.0, 3.0)
		var e := rng.randf_range(-30.0, 30.0)
		_near(SimMath.sin(x), sin(x), "sin(%s)" % x)
		_near(SimMath.cos(x), cos(x), "cos(%s)" % x)
		_near(SimMath.atan2(y, x), atan2(y, x), "atan2(%s, %s)" % [y, x])
		_near(SimMath.exp(e) / exp(e), 1.0, "exp(%s)" % e)


func test_the_special_cases() -> void:
	check_eq(SimMath.sin(0.0), 0.0, "sin 0")
	check_eq(SimMath.cos(0.0), 1.0, "cos 0")
	check_eq(SimMath.exp(0.0), 1.0, "exp 0")
	check_eq(SimMath.atan2(0.0, 0.0), 0.0, "atan2 at the origin")
	check_eq(SimMath.atan2(0.0, 1.0), 0.0, "+x")
	check_eq(SimMath.atan2(0.0, -1.0), PI, "-x")
	# Godot folds a written -0.0, and 0.0 * -1.0, to +0.0: build it from bits.
	var nz := PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0x80]).decode_double(0)
	check_eq(SimMath.atan2(nz, -1.0), -PI, "-x from below, as the C library")
	check_eq(SimMath.atan2(0.0, nz), PI, "+0 over -0, as the C library")
	check_eq(SimMath.atan2(nz, nz), -PI, "-0 over -0, as the C library")
	check_near(
		SimMath.turn(-1.0, 0.0, 1.0, 0.0),
		Vector2(-1, 0).angle_to(Vector2(1, 0)),
		1e-6,
		"antiparallel, the same sign as the engine"
	)
	check_near(SimMath.atan2(1.0, 0.0), PI / 2.0, 1e-16, "+y")
	check_near(SimMath.atan2(-1.0, 0.0), -PI / 2.0, 1e-16, "-y")
	for q: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		_near(SimMath.atan2(q.y, q.x), atan2(q.y, q.x), "quadrant %s" % q)
	check(
		SimMath.exp(-1000.0) >= 0.0 and SimMath.exp(-1000.0) < 1e-300, "exp underflows to about 0"
	)
	check(SimMath.exp(1000.0) > 1e300, "exp clamps instead of overflowing")


func test_the_vector_helpers_match_the_engine() -> void:
	var a := Vector2(0.3, -0.8)
	var b := Vector2(-0.5, 0.2)
	check_near(SimMath.angle(b), b.angle(), 1e-6, "angle")
	check_near(SimMath.angle_to(a, b), a.angle_to(b), 1e-6, "angle_to")
	check(SimMath.rotated(a, 0.7).is_equal_approx(a.rotated(0.7)), "rotated")
	check(SimMath.rotated(a, 0.0) == a, "rotated by nothing")
	check_eq(
		SimMath.turn(a.x, a.y, b.x, b.y), SimMath.angle_to(a, b), "turn is angle_to on components"
	)
	check_near(
		SimMath.turn(a.x, a.y, b.x, b.y),
		wrapf(SimMath.angle(b) - SimMath.angle(a), -PI, PI),
		1e-12,
		"turn is the wrapped difference of the angles"
	)


## A bare `atan2(` in SimMath is the engine's, whatever stands beside it, and
## the browser's last bit is not Linux's (La Gavina's circle, 2026-12-23).
func test_the_vector_helpers_never_ask_the_c_library() -> void:
	var other := 0
	for i in 2000:
		var v := Vector2(SimMath.sin(i * 0.37), SimMath.cos(i * 1.13))
		var turned := SimMath.rotated(v, i * 0.01)
		var c := SimMath.cos(i * 0.01)
		var s := SimMath.sin(i * 0.01)
		check_eq(SimMath.angle(v), SimMath.atan2(v.y, v.x), "angle %d" % i)
		check_eq(turned, Vector2(v.x * c - v.y * s, v.x * s + v.y * c), "rotated %d" % i)
		other += 1 if SimMath.angle(v) != atan2(v.y, v.x) else 0
	check(other > 0, "the sweep meets angles the C library rounds the other way")


func _near(got: float, want: float, what: String) -> void:
	if absf(got - want) > ULPS * maxf(1.0, absf(want)):
		check(false, "%s: %s, the C library says %s" % [what, got, want])


## A fixed table of SimMath's outputs, as tests/unit/test_sim_math.gd's
## TABLE_SHA256 pins them.
func _table() -> PackedFloat64Array:
	var xs: Array[float] = [0.0, 0.5, 1.0, -2.3, 3.14159, 10.0, 123.456, -1000.25]
	var out := PackedFloat64Array()
	for x in xs:
		out.append(SimMath.sin(x))
		out.append(SimMath.cos(x))
		out.append(SimMath.exp(x * 0.01 - 1.0))
		out.append(SimMath.atan2(x, 0.7 - x * 0.3))
		# |y/x| under 7/16, 11/16, 19/16, 39/16 and past: every _atan interval.
		for ratio: float in [0.3, 0.5, 0.9, 1.7, 5.0]:
			out.append(SimMath.atan2(ratio * (x + 0.1), x + 0.1))
	var v := SimMath.rotated(Vector2(0.3, -0.8), 0.123)
	out.append(v.x)
	out.append(v.y)
	out.append(SimMath.angle_to(Vector2(0.3, -0.8), Vector2(-0.5, 0.2)))
	out.append(SimMath.angle(Vector2(-0.5, 0.2)))
	return out


func test_a_solid_turned_after_make_keeps_its_cos_and_sin() -> void:
	var s := Solid.make("box", KindRecord.new(), "", Vector3.ZERO, Vector3.ONE)
	check_eq(s.cos_yaw, 1.0, "unturned")
	s.yaw = 0.7
	check_eq(s.cos_yaw, SimMath.cos(0.7), "cos follows yaw")
	check_eq(s.sin_yaw, SimMath.sin(0.7), "sin follows yaw")
