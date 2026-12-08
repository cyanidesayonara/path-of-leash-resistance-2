extends SceneTree
## Runs replay cases (tests/lib/replay_case.gd) or, with --golden, golden
## replays (tests/lib/golden.gd), and prints each as one line of JSON: its
## failures today, every pair's leash numbers, where today's sim leaves the
## recording and today's hashes. tools/replay_to_test.py and tools/golden.py
## read the lines and take a missing line or a script error as a case that
## never ran.
##   godot --headless --path . -s tools/replay_case.gd -- [--dir=<dir>] [--case=<name>] [--golden]
## Exit code 1 when a case fails.


func _initialize() -> void:
	var dir := ""
	var only := ""
	var golden := "--golden" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		var kv := arg.trim_prefix("--").split("=", true, 1)
		if kv.size() != 2:
			continue
		match kv[0]:
			"dir":
				dir = kv[1]
			"case":
				only = kv[1]
	if dir == "":
		dir = Golden.DIR if golden else ReplayCase.DIR
	var failed := 0
	var names: Array[String] = [only]
	if only == "":
		names = ReplayCase.names(dir)
	for case_name in names:
		var g := Golden.open(case_name, dir) if golden else null
		var c := g.case if golden else ReplayCase.open(case_name, dir)
		var why: Array[String] = []
		if golden:
			g.run()
			why = g.failures()
		else:
			c.run()
			why = c.failures()
		if not why.is_empty():
			failed += 1
		var line := {
			"case": case_name,
			"failures": why,
			"expect": c.expanded(),
			"pairs": c.summaries,
			"drifts_at": c.drifts_at,
			"final_hash": c.final_hash,
			"hashes": c.hashes,
			"platform": OS.get_name(),
		}
		if golden:
			line["pinned_here"] = g.pinned_here()
			line["file_problems"] = g.problems
			line["case_failures"] = c.failures()
			line["moved_at"] = g.moved_at() if c.ran else -1
		print("CASE " + JSON.stringify(line))
	print("CASES DONE %d" % names.size())
	quit(1 if failed > 0 else 0)
