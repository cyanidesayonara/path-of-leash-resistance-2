class_name TestCase
extends RefCounted
## Base for every GDScript test. A test file extends this and defines
## `test_*` methods; tools/run_tests.gd finds and runs them. Checks record a
## failure and carry on, so one run reports every broken invariant.

var failures: Array[String] = []
var current := ""


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append("%s: %s" % [current, msg])


func check_eq(actual: Variant, expected: Variant, msg: String) -> void:
	if actual != expected:
		failures.append("%s: %s (got %s, expected %s)" % [current, msg, actual, expected])


func check_near(actual: float, expected: float, tol: float, msg: String) -> void:
	if absf(actual - expected) > tol:
		failures.append(
			"%s: %s (got %.6f, expected %.6f +- %.6f)" % [current, msg, actual, expected, tol]
		)


func check_vec_near(actual: Vector3, expected: Vector3, tol: float, msg: String) -> void:
	if actual.distance_to(expected) > tol:
		failures.append(
			"%s: %s (got %s, expected %s +- %s)" % [current, msg, actual, expected, tol]
		)
