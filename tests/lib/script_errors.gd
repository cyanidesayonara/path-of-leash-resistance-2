class_name ScriptErrors
extends Logger
## Counts the script errors of a run. One ends its test on the spot, which would
## otherwise pass on the checks it got to (test_cars.gd did, 2027-01-01).

var seen: Array[String] = []
var _lock := Mutex.new()


func _log_error(
	_function: String,
	file: String,
	line: int,
	code: String,
	rationale: String,
	_editor_notify: bool,
	error_type: int,
	_script_backtraces: Array[ScriptBacktrace]
) -> void:
	if error_type != ERROR_TYPE_SCRIPT:
		return
	_lock.lock()
	seen.append("%s (%s:%d)" % [rationale if rationale != "" else code, file, line])
	_lock.unlock()
