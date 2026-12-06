extends TestCase
## Runner self-test fixture: one passing and one failing test.


func test_passes() -> void:
	check_eq(1 + 1, 2, "arithmetic")


func test_fails() -> void:
	check_eq(1 + 1, 3, "planted failure")
