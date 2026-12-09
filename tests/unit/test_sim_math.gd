extends TestCase
## SimMath (docs/specs/determinism.md): the C library's sin, cos, atan2 and
## exp to within a last bit, and the very same bits on every platform. CI's
## Linux run and a Windows run both hold TABLE_SHA256, which was made on
## Windows; a platform that differs fails here, not in a drifting replay.

## sha256 of the doubles _table() makes, as made on Windows.
const TABLE_SHA256 := "2b254bef36ed291a36015db83a47a90db728fa34d9db666b57c2bab1000470ef"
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
	var v := SimMath.rotated(Vector2(0.3, -0.8), 0.123)
	out.append(v.x)
	out.append(v.y)
	out.append(SimMath.angle_to(Vector2(0.3, -0.8), Vector2(-0.5, 0.2)))
	out.append(SimMath.angle(Vector2(-0.5, 0.2)))
	return out
