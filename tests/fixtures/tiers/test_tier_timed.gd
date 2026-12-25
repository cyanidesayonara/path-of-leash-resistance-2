extends TestCase
## Runs with --tier=timed only.

const TIER := "timed"


func test_timed_file_runs() -> void:
	check(true, "never fails")
