extends SceneTree
## Headless test runner: one Godot process runs every tests/**/test_*.gd
## (fixtures/ excluded). Run through tools/run_tests.sh, which also fails on
## any SCRIPT ERROR the checks themselves cannot see.
##   godot --headless --path . -s tools/run_tests.gd -- [--filter=rope] [--dir=res://tests]

const DEFAULT_DIR := "res://tests"


func _initialize() -> void:
	var filter := ""
	var dir := DEFAULT_DIR
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--filter="):
			filter = arg.trim_prefix("--filter=")
		elif arg.begins_with("--dir="):
			dir = arg.trim_prefix("--dir=")
	var paths: Array[String] = []
	_collect(dir, paths, dir != DEFAULT_DIR)
	paths.sort()
	var passed := 0
	var failed := 0
	var t0 := Time.get_ticks_msec()
	for path in paths:
		if filter != "" and not path.contains(filter):
			continue
		var script: GDScript = load(path)
		if script == null or not script.can_instantiate():
			print("FAIL  %s (did not load)" % path)
			failed += 1
			continue
		var case: TestCase = script.new()
		for method in script.get_script_method_list():
			var name: String = method["name"]
			if not name.begins_with("test_"):
				continue
			case.current = "%s::%s" % [path.get_file(), name]
			var before := case.failures.size()
			case.call(name)
			if case.failures.size() == before:
				passed += 1
			else:
				failed += 1
				print("FAIL  %s" % case.current)
				for i in range(before, case.failures.size()):
					print("      %s" % case.failures[i])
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
