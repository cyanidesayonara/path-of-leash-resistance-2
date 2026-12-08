extends SceneTree
## Runs replay cases (tests/lib/replay_case.gd) and prints each as one line
## of JSON: its failures today, every pair's leash numbers, and where today's
## sim leaves the recording. tools/replay_to_test.py reads the lines and
## takes a missing line or a script error as a case that never ran.
##   godot --headless --path . -s tools/replay_case.gd -- [--dir=<dir>] [--case=<name>]
## Exit code 1 when a case fails.


func _initialize() -> void:
	var dir := ReplayCase.DIR
	var only := ""
	for arg in OS.get_cmdline_user_args():
		var kv := arg.trim_prefix("--").split("=", true, 1)
		if kv.size() != 2:
			continue
		match kv[0]:
			"dir":
				dir = kv[1]
			"case":
				only = kv[1]
	var failed := 0
	var names: Array[String] = [only]
	if only == "":
		names = ReplayCase.names(dir)
	for case_name in names:
		var c := ReplayCase.open(case_name, dir)
		c.run()
		var why := c.failures()
		if not why.is_empty():
			failed += 1
		var line := {
			"case": case_name,
			"failures": why,
			"expect": c.expanded(),
			"pairs": c.summaries,
			"drifts_at": c.drifts_at,
			"final_hash": c.final_hash,
		}
		print("CASE " + JSON.stringify(line))
	print("CASES DONE %d" % names.size())
	quit(1 if failed > 0 else 0)
