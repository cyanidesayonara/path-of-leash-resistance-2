extends TestCase
## Fixture for tests/tools/test_runner.py: a file of the full tier only.

const TIER := "full"


func test_full_file_runs() -> void:
	check(true, "never fails")
