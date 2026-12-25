extends TestCase
## Fixture for tests/tools/test_runner.py: a file of the bouts tier only.

const TIER := "bouts"


func test_bouts_file_runs() -> void:
	check(true, "never fails")
