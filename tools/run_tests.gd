extends SceneTree
## Headless test runner: one Godot process runs every tests/**/test_*.gd
## (fixtures/ excluded). A test with a script error in it fails (ScriptErrors). Run
## through tools/run_tests.sh, which also fails on any outside a test.
##   godot --headless --path . -s tools/run_tests.gd -- [--filter=rope] [--dir=res://tests]
##     [--tier=fast|slow|bouts|timed] [--part=1/3]
## A file that declares `const TIER := "full"` runs only in the full tier:
## --tier=fast skips it, --tier=slow runs only such files, no --tier runs all.
## `const TIER := "bouts"` is the same for a file of whole boss fights: long,
## but not timed, so --tier=bouts plays them beside each other.
## `const TIER := "timed"` is for a file that measures how long the game takes:
## --tier=timed runs it, with the machine to itself. --part=K/N runs every Nth
## of the files left, from the Kth, so N processes share a tier.
## The fast tier names any file of its that takes longer than SLOW_FILE_MS.

const DEFAULT_DIR := "res://tests"
const FULL := "full"
const BOUTS := "bouts"
const TIMED := "timed"
const SLOW_FILE_MS := 3000


func _initialize() -> void:
	var filter := ""
	var dir := DEFAULT_DIR
	var tier := ""
	var part := PackedStringArray(["1", "1"])
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--filter="):
			filter = arg.trim_prefix("--filter=")
		elif arg.begins_with("--dir="):
			dir = arg.trim_prefix("--dir=")
		elif arg.begins_with("--tier="):
			tier = arg.trim_prefix("--tier=")
		elif arg.begins_with("--part="):
			part = arg.trim_prefix("--part=").split("/")
	if tier not in ["", "fast", "slow", BOUTS, TIMED]:
		print("FAIL  unknown --tier=%s (fast, slow, bouts or timed)" % tier)
		quit(1)
		return
	var parts := part[1].to_int() if part.size() == 2 else 0
	var mine := part[0].to_int() - 1
	if mine < 0 or mine >= parts:
		print("FAIL  --part=%s is not K/N" % "/".join(part))
		quit(1)
		return
	var dealt := 0
	var paths: Array[String] = []
	_collect(dir, paths, dir != DEFAULT_DIR)
	paths.sort()
	var errors := ScriptErrors.new()
	OS.add_logger(errors)
	var passed := 0
	var failed := 0
	var t0 := Time.get_ticks_msec()
	for path in paths:
		if filter != "" and not path.contains(filter):
			continue
		var t_file := Time.get_ticks_msec()
		var script: GDScript = load(path)
		if script == null or not script.can_instantiate():
			print("FAIL  %s (did not load)" % path)
			failed += 1
			continue
		var marked: Variant = script.get_script_constant_map().get("TIER", "")
		var mark: String = marked if typeof(marked) == TYPE_STRING else ""
		var runs_in: String = {FULL: "slow", BOUTS: BOUTS, TIMED: TIMED}.get(mark, "fast")
		if tier != "" and tier != runs_in:
			continue
		dealt += 1
		if (dealt - 1) % parts != mine:
			continue
		var case: TestCase = script.new()
		for method in script.get_script_method_list():
			var name: String = method["name"]
			if not name.begins_with("test_"):
				continue
			case.current = "%s::%s" % [path.get_file(), name]
			var before := case.failures.size()
			errors.seen.clear()
			case.call(name)
			for e in errors.seen:
				case.failures.append("%s: script error: %s" % [case.current, e])
			if case.failures.size() == before:
				passed += 1
			else:
				failed += 1
				print("FAIL  %s" % case.current)
				for i in range(before, case.failures.size()):
					print("      %s" % case.failures[i])
		var took := Time.get_ticks_msec() - t_file
		if tier == "fast" and took > SLOW_FILE_MS:
			print("slow  %s took %d ms: speed it up or give it TIER full" % [path, took])
	OS.remove_logger(errors)
	print("%d passed, %d failed (%d ms)" % [passed, failed, Time.get_ticks_msec() - t0])
	quit(1 if failed > 0 else 0)


func _collect(dir: String, out: Array[String], include_fixtures: bool) -> void:
	for sub in DirAccess.get_directories_at(dir):
		if sub == "fixtures" and not include_fixtures:
			continue
		_collect(dir.path_join(sub), out, include_fixtures)
	for file in DirAccess.get_files_at(dir):
		if file.begins_with("test_") and file.ends_with(".gd"):
			out.append(dir.path_join(file))
